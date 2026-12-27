import 'dart:async';

import 'package:coach_domain/coach_domain.dart';
import 'package:coach_presentation/src/coach_session_controller.dart';
import 'package:coach_presentation/src/coach_session_state.dart';
import 'package:coach_presentation/src/coach_weekly_cards.dart';
import 'package:coach_presentation/src/coach_widgets.dart';
import 'package:coach_presentation/src/providers.dart';
import 'package:failures/failures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// A live coach session on the iPhone ([CoachSessionController]): the
/// transcript, the coach's reply streaming in, the message box with its
/// send / stop button, and "End", which writes the summary.
///
/// - **Streaming:** the proxy sends cumulative snapshots; the reply bubble
///   shows the latest one. Before the first, three teal dots.
/// - **Stop:** while the coach replies, the send button becomes a stop
///   button. What it had said stays in the transcript.
/// - **Ending:** "End" asks for the summary and shows it, with "Done".
///   Closing (the back button) ends the session too, in the background, and
///   leaves at once; a session where the person said nothing records nothing.
/// - **Unavailable:** the typed failure (the coach turned off or not yet
///   agreed to, the proxy off, this iPhone can't be verified), through
///   [CoachUnavailableCard], with "Check again" where that could help, and
///   for no consent **Turn on your AI coach** ([onConsentRequested]); once the
///   person allows it, the session starts by itself. When the proxy finds no
///   subscription (#182), **See plans** ([onSubscriptionRequested]); once
///   subscribed, the session tries again by itself.
/// - **Safety:** `CoachCopy.notMedicalAdvice` at the top, and
///   `CoachCopy.helpLine` when the model refuses a reply (#82); the refused
///   reply's partial text is never shown.
/// - **Accessibility:** every target at least 44pt; screen readers hear
///   each finished coach reply once (never a partial snapshot); Reduce
///   Motion keeps the dots still and jumps instead of scrolling.
///
/// Knows nothing about routing (CLAUDE.md §5): [onClosed],
/// [onConsentRequested] and [onSubscriptionRequested] are the app layer's.
/// Built from `shadcn_flutter` and `ui_kit` only.
class CoachSessionModule extends ConsumerStatefulWidget {
  /// Creates the screen for a new session of [kind].
  const CoachSessionModule({
    required this.onClosed,
    required this.onConsentRequested,
    this.onSubscriptionRequested,
    this.kind = CoachSessionKind.chat,
    super.key,
  });

  /// The kind of session.
  final CoachSessionKind kind;

  /// Called when the person closes the screen or taps "Done".
  final void Function() onClosed;

  /// Called by "Turn on your AI coach" while the coach is off: open the
  /// consent screen.
  final void Function() onConsentRequested;

  /// Called by "See plans" when the proxy found no subscription: open the
  /// paywall, completing with `true` once subscribed. Null hides the
  /// button.
  final Future<bool> Function()? onSubscriptionRequested;

  @override
  ConsumerState<CoachSessionModule> createState() => _CoachSessionModuleState();
}

class _CoachSessionModuleState extends ConsumerState<CoachSessionModule> {
  late final String _sessionId = ref.read(coachIdGeneratorProvider)();
  final _input = TextEditingController();
  final _scroll = ScrollController();

  CoachSessionControllerProvider get _provider =>
      coachSessionControllerProvider(widget.kind, _sessionId);

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    unawaited(ref.read(_provider.notifier).sendCoachMessage(text));
  }

  void _close() {
    unawaited(ref.read(_provider.notifier).endCoachSession());
    widget.onClosed();
  }

  /// "See plans", where the app gives a way to the paywall: once
  /// subscribed, try again, sending the last turn if there was one.
  VoidCallback? _subscribe(CoachSessionController controller) {
    final request = widget.onSubscriptionRequested;
    if (request == null) return null;
    return () => unawaited(() async {
      if (await request() && mounted) await controller.retryCoachStart();
    }());
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final end = _scroll.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(end);
      } else {
        _scroll.animateTo(
          end,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Announces a finished coach reply once, only while a screen reader is
  /// on. Snapshots are never announced.
  void _announce(CoachSessionState? previous, CoachSessionState next) {
    if (!MediaQuery.accessibleNavigationOf(context)) return;
    final before = previous?.session.messages.length ?? 0;
    final messages = next.session.messages;
    if (messages.length <= before) return;
    final last = messages.last;
    if (last.role != CoachMessageRole.coach) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        'Charles: ${last.text}',
        Directionality.of(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(_provider, (previous, next) {
      _announce(previous, next);
      if (previous?.session.messages.length != next.session.messages.length ||
          previous?.reply != next.reply ||
          previous?.phase != next.phase) {
        _scrollToEnd();
      }
    });
    final session = ref.watch(_provider);
    final controller = ref.read(_provider.notifier);
    final canEnd =
        session.hasUserMessages &&
        (session.phase == CoachSessionPhase.ready ||
            session.phase == CoachSessionPhase.replying ||
            session.phase == CoachSessionPhase.unavailable ||
            session.phase == CoachSessionPhase.failedToStart);

    return Scaffold(
      headers: [
        AppBar(
          leading: [
            Semantics(
              label: 'Back',
              button: true,
              child: IconButton.ghost(
                key: const Key('coachSessionClose'),
                icon: const Icon(LucideIcons.chevronLeft),
                onPressed: _close,
              ),
            ),
          ],
          title: const Text('Charles'),
          subtitle: Text(
            session.weekFirst == null
                ? 'AI coach'
                : 'AI coach · ${_weekLabel(session)}',
          ),
          trailing: [
            if (canEnd)
              SizedBox(
                height: 44,
                child: GhostButton(
                  key: const Key('coachSessionEnd'),
                  onPressed: () => unawaited(controller.endCoachSession()),
                  child: Text(
                    'End',
                    style: TextStyle(color: context.steadyColors.accentTeal),
                  ),
                ),
              ),
          ],
        ),
      ],
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: switch (session.phase) {
              // The conversation's skeleton under the bar while the coach
              // gets ready (docs/ux_practices.md, "Loading").
              CoachSessionPhase.starting => Padding(
                key: const Key('coachStarting'),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SteadyLoading(
                    loading: true,
                    label: 'Getting Charles ready',
                    skeleton: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 16),
                          child: Text(
                            'Getting Charles ready…',
                            textAlign: TextAlign.center,
                            style: context.steadyType.body,
                          ),
                        ),
                        const CoachConversationSkeleton(),
                      ],
                    ),
                  ),
                ),
              ),
              // Lost mid-conversation: keep what was said on screen, with
              // the way back under it.
              CoachSessionPhase.unavailable || CoachSessionPhase.failedToStart
                  when session.hasUserMessages =>
                _Conversation(
                  state: session,
                  scroll: _scroll,
                  input: _input,
                  onSend: _send,
                  onStop: () => unawaited(controller.stopCoachReply()),
                  onRetrySave: () => unawaited(controller.retryCoachSave()),
                  onRetryStart: () => unawaited(controller.retryCoachStart()),
                  onKeepGoing: () => unawaited(controller.keepGoing()),
                  onNextTopic: () =>
                      unawaited(controller.moveToNextWeeklyTopic()),
                  onDone: widget.onClosed,
                  onTurnOn: widget.onConsentRequested,
                  onSubscribe: _subscribe(controller),
                ),
              CoachSessionPhase.unavailable => _Centered(
                child: CoachUnavailableCard(
                  failure: session.failure ?? const CoachServerFailure(),
                  onRetry: () => unawaited(controller.retryCoachStart()),
                  onTurnOn: widget.onConsentRequested,
                  onSubscribe: _subscribe(controller),
                ),
              ),
              CoachSessionPhase.failedToStart => _Centered(
                child: _NoteCard(
                  key: const Key('coachFailedToStart'),
                  title: "Couldn't start the conversation",
                  body: 'Try again in a moment.',
                  action: _TryAgainButton(
                    onPressed: () => unawaited(controller.retryCoachStart()),
                  ),
                ),
              ),
              CoachSessionPhase.notEnoughCheckIns => _Centered(
                child: _NoteCard(
                  key: const Key('coachNotEnoughCheckIns'),
                  title: 'Not enough of the week to look back on',
                  body:
                      'The weekly check-in needs at least four days with a '
                      'check-in, so there’s enough to talk about. '
                      '${_weekLabel(session)} had fewer. A chat works any '
                      'time.',
                ),
              ),
              CoachSessionPhase.awaitingStart => _WeeklyIntro(
                state: session,
                onBegin: () => unawaited(controller.startWeeklySession()),
              ),
              _ => _Conversation(
                state: session,
                scroll: _scroll,
                input: _input,
                onSend: _send,
                onStop: () => unawaited(controller.stopCoachReply()),
                onRetrySave: () => unawaited(controller.retryCoachSave()),
                onRetryStart: () => unawaited(controller.retryCoachStart()),
                onKeepGoing: () => unawaited(controller.keepGoing()),
                onNextTopic: () =>
                    unawaited(controller.moveToNextWeeklyTopic()),
                onDone: widget.onClosed,
                onTurnOn: widget.onConsentRequested,
                onSubscribe: _subscribe(controller),
              ),
            },
          ),
        ),
      ),
    );
  }
}

/// The weekly session's week, e.g. "Oct 16 – 22".
String _weekLabel(CoachSessionState state) =>
    coachWeekLabel(state.weekFirst!, state.weekLast!);

/// A short title and line in a coach card, with an optional [action].
class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.title,
    required this.body,
    this.action,
    super.key,
  });

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => GlassCard(
    tint: GlassCardTint.coach,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: context.steadyType.cardTitle),
        ),
        Text(body, style: context.steadyType.body),
        if (action case final action?) ...[const SizedBox(height: 8), action],
      ],
    ),
  );
}

/// "Try again" after the coach couldn't start (`retryCoachStart`).
class _TryAgainButton extends StatelessWidget {
  const _TryAgainButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: OutlineButton(
      key: const Key('coachRetryStart'),
      onPressed: onPressed,
      child: const Text('Try again'),
    ),
  );
}

/// What the weekly session covers, before it begins: its week, its topics
/// in order, and **Begin** (`startWeeklySession`).
class _WeeklyIntro extends StatelessWidget {
  const _WeeklyIntro({required this.state, required this.onBegin});

  final CoachSessionState state;
  final VoidCallback onBegin;

  @override
  Widget build(BuildContext context) {
    final topics = [
      for (final topic in state.topics) weeklyTopicLabel(topic).toLowerCase(),
    ];
    final list = topics.length < 2
        ? topics.join()
        : '${topics.sublist(0, topics.length - 1).join(', ')} and '
              '${topics.last}';
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const CoachMedicalNote(),
        const SizedBox(height: 16),
        GlassCard(
          key: const Key('coachWeeklyIntro'),
          tint: GlassCardTint.coach,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Look back on ${_weekLabel(state)}',
                  style: context.steadyType.cardTitle,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'About 5 minutes, one topic at a time: $list. You can '
                'end whenever you like.',
                style: context.steadyType.body,
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: PrimaryButton(
                  key: const Key('coachWeeklyBegin'),
                  onPressed: onBegin,
                  child: const Center(child: Text('Begin')),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A weekly topic's name on screen. The first is the check-ins, not logging:
/// in a week with a promise they answer that instead (#407).
String weeklyTopicLabel(WeeklyTopic topic) => switch (topic) {
  WeeklyTopic.logging => 'Check-ins',
  WeeklyTopic.steps => 'Steps',
  WeeklyTopic.cravings => 'Cravings',
  WeeklyTopic.nextWeek => 'Next week',
};

/// Where the weekly session is: one chip per topic, the current one in the
/// teal tint. Position only, never a checkmark or a grade.
class _TopicRow extends StatelessWidget {
  const _TopicRow({required this.state});

  final CoachSessionState state;

  @override
  Widget build(BuildContext context) {
    final current = state.topic;
    return Semantics(
      container: true,
      label: current == null
          ? null
          : 'Topic ${state.topicIndex + 1} of ${state.topics.length}: '
                '${weeklyTopicLabel(current)}',
      excludeSemantics: true,
      child: Padding(
        key: const Key('coachTopicRow'),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final topic in state.topics)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: topic == current
                      ? context.steadyColors.accentTealTint(0.16)
                      : StatusOptionTile.unselectedFill(context),
                  borderRadius: BorderRadius.circular(SteadyRadii.pill),
                  border: Border.all(
                    color: topic == current
                        ? context.steadyColors.accentTealTint(0.65)
                        : context.steadyColors.glassBorder,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Text(
                    weeklyTopicLabel(topic),
                    style: context.steadyType.body.copyWith(
                      fontSize: 13,
                      color: topic == current
                          ? context.steadyColors.accentTealHover
                          : context.steadyColors.textTertiary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Center(child: child),
  );
}

class _Conversation extends StatelessWidget {
  const _Conversation({
    required this.state,
    required this.scroll,
    required this.input,
    required this.onSend,
    required this.onStop,
    required this.onRetrySave,
    required this.onRetryStart,
    required this.onKeepGoing,
    required this.onNextTopic,
    required this.onDone,
    required this.onTurnOn,
    required this.onSubscribe,
  });

  final CoachSessionState state;
  final ScrollController scroll;
  final TextEditingController input;
  final VoidCallback onSend;
  final VoidCallback onStop;
  final VoidCallback onRetrySave;
  final VoidCallback onRetryStart;
  final VoidCallback onKeepGoing;
  final VoidCallback onNextTopic;
  final VoidCallback onDone;
  final VoidCallback onTurnOn;
  final VoidCallback? onSubscribe;

  @override
  Widget build(BuildContext context) {
    final phase = state.phase;
    final replying = phase == CoachSessionPhase.replying;
    final over =
        phase == CoachSessionPhase.ending || phase == CoachSessionPhase.ended;
    final failure = state.failure;
    final messages = state.session.messages;

    final weekly = state.topics.isNotEmpty;
    final next = state.hasNextTopic ? state.topics[state.topicIndex + 1] : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (weekly && state.topicIndex >= 0) _TopicRow(state: state),
        Expanded(
          // Waiting for the coach's first words: the typing indicator
          // stays, and the bar runs across the top of the conversation.
          child: SteadyLoading(
            loading: replying && (state.reply?.trim().isEmpty ?? true),
            label: "Waiting for Charles's reply",
            child: ListView(
              key: const Key('coachTranscript'),
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              children: [
                const CoachMedicalNote(),
                const SizedBox(height: 16),
                if (!weekly && messages.isEmpty && !replying)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      'Ask about your last seven days: check-ins, steps, '
                      'food, or anything on your mind about tracking.',
                      key: const Key('coachSessionHint'),
                      textAlign: TextAlign.center,
                      style: context.steadyType.body,
                    ),
                  ),
                for (final (i, message) in messages.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: CoachMessageBubble(
                      key: Key('coachMessage_$i'),
                      role: message.role,
                      text: message.text,
                    ),
                  ),
                if (replying)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: switch (state.reply) {
                      final reply? when reply.trim().isNotEmpty =>
                        CoachMessageBubble(
                          key: const Key('coachReply'),
                          role: CoachMessageRole.coach,
                          text: reply,
                          // Partial: never read out snapshot by snapshot.
                          semanticLabel: 'Charles is replying',
                        ),
                      _ => const CoachTypingIndicator(),
                    },
                  ),
                if (failure != null && phase == CoachSessionPhase.ready) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      _replyFailureLine(failure),
                      key: const Key('coachReplyFailure'),
                      style: context.steadyType.body.copyWith(
                        color: context.steadyColors.textTertiary,
                      ),
                    ),
                  ),
                  if (state.replyRefused)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 14),
                      child: CoachHelpCard(),
                    ),
                ],
                if (phase == CoachSessionPhase.unavailable)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: CoachUnavailableCard(
                      failure: failure ?? const CoachServerFailure(),
                      onRetry: onRetryStart,
                      onTurnOn: onTurnOn,
                      onSubscribe: onSubscribe,
                    ),
                  ),
                if (phase == CoachSessionPhase.failedToStart)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _NoteCard(
                      key: const Key('coachLostSession'),
                      title: "Charles couldn't carry on",
                      body:
                          'What you said is still here. Try again to carry '
                          'on, or end the conversation.',
                      action: _TryAgainButton(onPressed: onRetryStart),
                    ),
                  ),
                if (state.saveFailed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            "This conversation couldn't be saved on your "
                            'iPhone.',
                            key: const Key('coachSaveFailed'),
                            style: context.steadyType.body,
                          ),
                        ),
                        SizedBox(
                          height: 44,
                          child: OutlineButton(
                            key: const Key('coachRetrySave'),
                            onPressed: onRetrySave,
                            child: const Text('Try again'),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Nothing new to show until the summary's written: the line
                // says what's happening, with the bar over it.
                if (phase == CoachSessionPhase.ending)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: SteadyLoading(
                      key: const Key('coachEnding'),
                      loading: true,
                      label: 'Writing a short summary',
                      barOffset: 6,
                      child: Text(
                        'Writing a short summary…',
                        textAlign: TextAlign.center,
                        style: context.steadyType.body,
                      ),
                    ),
                  ),
                if (phase == CoachSessionPhase.ended)
                  _EndedCard(state: state, onDone: onDone),
              ],
            ),
          ),
        ),
        // The last reply was cut off at the proxy's token limit
        // (`CoachStopReason.maxTokens`); shown as it came (`CoachKeepGoing`).
        if (state.replyCutOff && phase == CoachSessionPhase.ready)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: SizedBox(
              height: 44,
              child: OutlineButton(
                key: const Key('coachKeepGoing'),
                onPressed: onKeepGoing,
                child: const Center(child: Text('Keep going')),
              ),
            ),
          ),
        if (next != null && phase == CoachSessionPhase.ready)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: SizedBox(
              height: 44,
              child: OutlineButton(
                key: const Key('coachNextTopic'),
                onPressed: onNextTopic,
                child: Center(
                  child: Text('Next: ${weeklyTopicLabel(next).toLowerCase()}'),
                ),
              ),
            ),
          ),
        if (!over)
          _Composer(
            input: input,
            replying: replying,
            enabled: phase == CoachSessionPhase.ready || replying,
            onSend: onSend,
            onStop: onStop,
          ),
      ],
    );
  }

  static String _replyFailureLine(Failure failure) => switch (failure) {
    CoachRefusalFailure() => "Charles can't reply to that one.",
    CoachOfflineFailure() =>
      "Couldn't reach Charles. Check your connection and try sending it "
          'again.',
    CoachRateLimitedFailure() => coachUnavailableCopy(failure).body,
    CoachServerFailure() =>
      "Charles couldn't reply just now. Try sending it again.",
    CoachUnavailableFailure() => coachUnavailableCopy(failure).body,
    _ => "Charles couldn't reply. Try sending it again.",
  };
}

class _EndedCard extends StatelessWidget {
  const _EndedCard({required this.state, required this.onDone});

  final CoachSessionState state;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final summary = state.session.summary;
    final saidAnything = state.hasUserMessages;
    return GlassCard(
      key: const Key('coachEndedCard'),
      tint: GlassCardTint.coach,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (saidAnything) ...[
            Text('SUMMARY', style: context.steadyType.eyebrow),
            const SizedBox(height: 8),
            Text(
              // Don't promise it was saved when it wasn't: the save-failure
              // banner is on the same screen, and the two contradicting
              // each other is worse than either alone.
              summary ??
                  (state.saveFailed
                      ? "Charles couldn't write a summary this time, and "
                            "this conversation couldn't be saved on your "
                            'iPhone.'
                      : "Charles couldn't write a summary this time. The "
                            'conversation is saved.'),
              key: const Key('coachSummary'),
              style: context.steadyType.body.copyWith(
                color: context.steadyColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
          ],
          SizedBox(
            height: 52,
            child: PrimaryButton(
              key: const Key('coachSessionDone'),
              onPressed: onDone,
              child: const Center(child: Text('Done')),
            ),
          ),
        ],
      ),
    );
  }
}

/// The message box and its send / stop button (44pt), as on the Pass 01
/// artboard.
class _Composer extends StatelessWidget {
  const _Composer({
    required this.input,
    required this.replying,
    required this.enabled,
    required this.onSend,
    required this.onStop,
  });

  final TextEditingController input;
  final bool replying;
  final bool enabled;
  final VoidCallback onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: context.steadyColors.borderSubtle),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 10,
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: TextField(
                      key: const Key('coachMessageField'),
                      controller: input,
                      enabled: enabled,
                      placeholder: const Text('Message Charles'),
                      borderRadius: BorderRadius.circular(SteadyRadii.textArea),
                      minLines: 1,
                      maxLines: 4,
                      maxLength: coachMaxMessageChars,
                      maxLengthEnforcement: MaxLengthEnforcement.enforced,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) {
                        if (!replying) onSend();
                      },
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: replying ? 'Stop reply' : 'Send',
                  excludeSemantics: true,
                  child: SizedBox.square(
                    dimension: 44,
                    child: Clickable(
                      key: Key(replying ? 'coachStop' : 'coachSend'),
                      enabled: enabled,
                      onPressed: replying ? onStop : onSend,
                      mouseCursor: const WidgetStatePropertyAll(
                        SystemMouseCursors.click,
                      ),
                      decoration: WidgetStatePropertyAll(
                        BoxDecoration(
                          color: enabled
                              ? context.steadyColors.accentTeal
                              : context.steadyColors.accentTealTint(0.3),
                          shape: BoxShape.circle,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          replying ? LucideIcons.square : LucideIcons.arrowUp,
                          size: replying ? 14 : 20,
                          color: context.steadyColors.onAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Always in view, wherever the conversation is scrolled to.
            Text(
              CoachCopy.canBeWrong,
              key: const Key('coachCanBeWrong'),
              textAlign: TextAlign.center,
              style: context.steadyType.body.copyWith(
                fontSize: 12,
                color: context.steadyColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
