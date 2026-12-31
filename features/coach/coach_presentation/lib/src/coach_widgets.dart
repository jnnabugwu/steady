import 'package:coach_domain/coach_domain.dart';
import 'package:coach_presentation/src/date_labels.dart';
import 'package:failures/failures.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// One message in a coach conversation, in the Pass 01 chat bubble: the
/// coach's on the left in [SteadyColors.bgInput] with the
/// [SteadyRadii.chatBubble] tail, the person's on the right in the teal
/// tint with [SteadyRadii.chatBubbleMirrored]. Teal and neutral only: no
/// status colours, nothing that grades what was said.
///
/// Screen readers hear "Charles: …" or "You: …".
class CoachMessageBubble extends StatelessWidget {
  /// Creates a bubble for [text], said by [role].
  const CoachMessageBubble({
    required this.role,
    required this.text,
    this.semanticLabel,
    super.key,
  });

  /// Who said it.
  final CoachMessageRole role;

  /// What was said.
  final String text;

  /// Overrides what screen readers hear.
  final String? semanticLabel;

  /// The person's bubble fill: the teal tint at 0.16 (Pass 01).
  static Color userFill(BuildContext context) =>
      context.steadyColors.accentTealTint(0.16);

  /// The person's bubble border: the teal tint at 0.32 (Pass 01).
  static Color userBorder(BuildContext context) =>
      context.steadyColors.accentTealTint(0.32);

  @override
  Widget build(BuildContext context) {
    final coach = role == CoachMessageRole.coach;
    return Semantics(
      container: true,
      label: semanticLabel ?? '${coach ? 'Charles' : 'You'}: $text',
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bubble = ConstrainedBox(
            // At most 82% of the row, as on the Pass 01 artboard.
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.82),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: coach ? context.steadyColors.bgInput : userFill(context),
                borderRadius: coach
                    ? SteadyRadii.chatBubble
                    : SteadyRadii.chatBubbleMirrored,
                border: Border.all(
                  color: coach
                      ? context.steadyColors.borderSubtle
                      : userBorder(context),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Text(
                  text,
                  style: context.steadyType.body.copyWith(
                    color: context.steadyColors.textPrimary,
                  ),
                ),
              ),
            ),
          );
          return coach
              ? _BesideCharles(child: bubble)
              : Align(alignment: Alignment.centerRight, child: bubble);
        },
      ),
    );
  }
}

/// [child], one of Charles's bubbles, with his face at its foot (#433).
class _BesideCharles extends StatelessWidget {
  const _BesideCharles({required this.child, this.thinking = false});

  final Widget child;

  /// Whether he's still working on it (#519).
  final bool thinking;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 8,
    children: [
      if (thinking) const ThinkingCharlesFace() else const CharlesFace(),
      Flexible(child: child),
    ],
  );
}

/// The coach's "typing" bubble: three teal dots, fading in turn, beside his
/// face looking up ([ThinkingCharlesFace]). Still with Reduce Motion on.
/// Screen readers hear [semanticLabel] once.
class CoachTypingIndicator extends StatefulWidget {
  /// Creates the indicator.
  const CoachTypingIndicator({
    this.semanticLabel = 'Charles is replying',
    super.key,
  });

  /// What screen readers hear.
  final String semanticLabel;

  @override
  State<CoachTypingIndicator> createState() => _CoachTypingIndicatorState();
}

class _CoachTypingIndicatorState extends State<CoachTypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: _BesideCharles(
        thinking: true,
        child: DecoratedBox(
          key: const Key('coachTyping'),
          decoration: BoxDecoration(
            color: context.steadyColors.bgInput,
            borderRadius: SteadyRadii.chatBubble,
            border: Border.all(color: context.steadyColors.borderSubtle),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 5,
                children: [
                  for (var i = 0; i < 3; i++)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.steadyColors.accentTealTint(
                          still ? 1 - i * 0.35 : _alpha(i),
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox(width: 6, height: 6),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Each dot peaks a third of a cycle after the one before it.
  double _alpha(int i) {
    final t = (_pulse.value - i / 3) % 1;
    return 0.3 + 0.7 * (t < 0.5 ? 1 - t * 2 : (t - 0.5) * 2);
  }
}

/// `CoachCopy.notMedicalAdvice`, small and quiet: on Talk to Charles and
/// at the top of every live session (#82).
class CoachMedicalNote extends StatelessWidget {
  /// Creates the note.
  const CoachMedicalNote({super.key});

  @override
  Widget build(BuildContext context) => Text(
    CoachCopy.notMedicalAdvice,
    key: const Key('coachMedicalNote'),
    textAlign: TextAlign.center,
    style: context.steadyType.body.copyWith(
      fontSize: 13,
      color: context.steadyColors.textMuted,
    ),
  );
}

/// `CoachCopy.helpLine` in the coach card style: shown when the model
/// refuses a reply (`CoachRefusalFailure`), which can be what a hard moment
/// looks like from here (#82).
class CoachHelpCard extends StatelessWidget {
  /// Creates the card.
  const CoachHelpCard({super.key});

  @override
  Widget build(BuildContext context) => GlassCard(
    key: const Key('coachHelpCard'),
    tint: GlassCardTint.coach,
    child: Text(CoachCopy.helpLine, style: context.steadyType.body),
  );
}

/// What the coach screens say when the coach can't run, per reason: a
/// title and a plain, kind line, and whether checking again could help.
///
/// Reads the typed `CoachModelFailure`s (#151). Any other failure gets a
/// generic "couldn't reach".
({String title, String body, bool canRetry}) coachUnavailableCopy(
  Failure failure,
) => switch (failure) {
  // Not agreed to yet, or turned off in Settings → Coach. The way back is
  // the consent screen ("Turn on your AI coach"), not "Check again".
  CoachConsentNotGivenFailure() => (
    title: "Talking to Charles isn't turned on",
    body:
        'Steady asks before it sends anything. Turn it on to see what’s sent '
        'and why. Everything else in Steady works as usual.',
    canRetry: false,
  ),
  CoachTurnedOffFailure() => (
    title: "Charles isn't available right now",
    body: 'Try again later. Everything else in Steady works as usual.',
    canRetry: true,
  ),
  CoachDeviceNotVerifiedFailure() => (
    title: "Charles can't run on this iPhone",
    body:
        'Steady couldn’t verify this iPhone, which Charles needs. '
        'Everything else in Steady works as usual.',
    canRetry: false,
  ),
  // The proxy found no subscription that counts (#182): the way back is
  // the paywall ("See plans"), not "Check again".
  CoachNotSubscribedFailure() => (
    title: "Charles, your AI coach, is part of Steady's subscription",
    body:
        'There’s no active subscription on this Apple Account. Your past '
        'conversations stay readable, and everything else in Steady works '
        'as usual.',
    canRetry: false,
  ),
  CoachDeviceLimitFailure() => (
    title: 'Your subscription is on too many devices',
    body:
        'Charles has been used on 5 other devices in the last 30 days. A '
        'device that hasn’t used him for 30 days frees its place.',
    canRetry: false,
  ),
  CoachOfflineFailure() => (
    title: "Can't reach Charles",
    body: 'Check your internet connection, then try again.',
    canRetry: true,
  ),
  CoachRateLimitedFailure(limit: CoachLimit.chatMessages, :final resetsAt) => (
    title: "That's today's messages",
    body:
        'You’ve used today’s $coachDailyChatLimit messages to Charles. You '
        'can send more ${coachResetLabel(resetsAt)}. Your weekly check-in '
        'with him still works.',
    canRetry: true,
  ),
  CoachRateLimitedFailure(limit: CoachLimit.weeklyCheckIn, :final resetsAt) => (
    title: 'The weekly check-in is done for this week',
    body:
        'It’s used this week’s replies. It opens again '
        '${coachResetLabel(resetsAt, weekday: true)}.',
    canRetry: true,
  ),
  CoachRateLimitedFailure(:final retryAfter) => (
    title: "That's all from Charles today",
    body:
        'Charles has a daily limit, and it’s been reached. Try again '
        '${coachRetryAfterLabel(retryAfter)}.',
    canRetry: true,
  ),
  _ => (
    title: "Couldn't reach Charles",
    body: 'Try again in a moment.',
    canRetry: true,
  ),
};

/// When one of the subscription's limits resets, in the person's local
/// time: "after 6:00 PM", or with [weekday] "on Sunday at 6:00 PM"; "later"
/// when the proxy didn't say.
String coachResetLabel(DateTime? resetsAt, {bool weekday = false}) {
  if (resetsAt == null) return 'later';
  final local = resetsAt.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final time = '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
  if (!weekday) return 'after $time';
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return 'on ${days[local.weekday - 1]} at $time';
}

/// When a rate limit lifts, in words: "in a few minutes", "in about an
/// hour", "in about 5 hours", or "later" when the proxy didn't say.
String coachRetryAfterLabel(Duration? retryAfter) {
  if (retryAfter == null) return 'later';
  final minutes = (retryAfter.inSeconds / 60).ceil();
  if (minutes <= 10) return 'in a few minutes';
  if (minutes < 60) return 'in about $minutes minutes';
  final hours = (minutes / 60).round();
  return hours == 1 ? 'in about an hour' : 'in about $hours hours';
}

/// The unavailable state as a coach-tinted card: [coachUnavailableCopy]'s
/// title and line, and "Check again" (44pt) when that could help. For
/// [CoachConsentNotGivenFailure], **Turn on your AI coach** instead, which
/// opens the consent screen ([onTurnOn]); for [CoachNotSubscribedFailure],
/// **See plans**, which opens the paywall ([onSubscribe]).
class CoachUnavailableCard extends StatelessWidget {
  /// Creates the card for [failure]. [onRetry] null hides "Check again";
  /// [onTurnOn] null hides "Turn on your AI coach".
  const CoachUnavailableCard({
    required this.failure,
    this.onRetry,
    this.onTurnOn,
    this.onSubscribe,
    super.key,
  });

  /// Why the coach can't run.
  final Failure failure;

  /// Checks again.
  final VoidCallback? onRetry;

  /// Opens the consent screen, for [CoachConsentNotGivenFailure].
  final VoidCallback? onTurnOn;

  /// Opens the paywall, for [CoachNotSubscribedFailure].
  final VoidCallback? onSubscribe;

  @override
  Widget build(BuildContext context) {
    final copy = coachUnavailableCopy(failure);
    return GlassCard(
      key: const Key('coachUnavailableCard'),
      tint: GlassCardTint.coach,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(copy.title, style: context.steadyType.cardTitle),
          ),
          const SizedBox(height: 8),
          Text(copy.body, style: context.steadyType.body),
          if (failure is CoachConsentNotGivenFailure && onTurnOn != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: PrimaryButton(
                key: const Key('coachTurnOn'),
                onPressed: onTurnOn,
                child: const Center(child: Text(CoachCopy.turnOn)),
              ),
            ),
          ],
          if (failure is CoachNotSubscribedFailure && onSubscribe != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: PrimaryButton(
                key: const Key('coachSeePlans'),
                onPressed: onSubscribe,
                child: const Center(child: Text('See plans')),
              ),
            ),
          ],
          if (copy.canRetry && onRetry != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 44,
              child: OutlineButton(
                key: const Key('coachCheckAgain'),
                onPressed: onRetry,
                child: const Text('Check again'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A session's kind as the coach screens name it.
String coachSessionKindLabel(CoachSessionKind kind) => switch (kind) {
  CoachSessionKind.chat => 'Chat',
  CoachSessionKind.weekly => 'Weekly check-in',
};

/// A session's date, e.g. "Sat, Oct 24", in local time.
String coachSessionDateLabel(DateTime at) {
  final local = at.toLocal();
  return '${shortWeekday(local)}, ${shortMonth(local)} ${local.day}';
}

/// A conversation's skeleton (docs/ux_practices.md, "Loading"): the
/// coach's bubbles on the left, the person's on the right, at the widths
/// messages tend to have. With [summary], a summary card above them, as a
/// past session's transcript shows it.
class CoachConversationSkeleton extends StatelessWidget {
  /// Creates the skeleton, with a summary card above the bubbles when
  /// [summary].
  const CoachConversationSkeleton({this.summary = false, super.key});

  /// Whether a summary card sits above the bubbles.
  final bool summary;

  /// Each bubble: the coach's or the person's, its share of the width and
  /// its height.
  static const _bubbles = <({bool coach, double width, double height})>[
    (coach: true, width: 0.82, height: 72),
    (coach: false, width: 0.56, height: 40),
    (coach: true, width: 0.74, height: 56),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (summary) ...[
          const SteadySkeleton.card(),
          const SizedBox(height: 18),
        ],
        for (final bubble in _bubbles) ...[
          Align(
            alignment: bubble.coach
                ? AlignmentDirectional.centerStart
                : AlignmentDirectional.centerEnd,
            child: FractionallySizedBox(
              widthFactor: bubble.width,
              child: SteadySkeleton.box(
                height: bubble.height,
                radius: SteadyRadii.md,
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}
