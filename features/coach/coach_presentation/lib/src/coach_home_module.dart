import 'package:coach_domain/coach_domain.dart';
import 'package:coach_presentation/src/coach_history_providers.dart';
import 'package:coach_presentation/src/coach_weekly_cards.dart';
import 'package:coach_presentation/src/coach_widgets.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Talk to Charles (`/coach`, iPhone only, #433): start a chat or the weekly check-in, or
/// read a past session.
///
/// Top to bottom: a way back and the title, Charles with a greeting, the
/// coach card (a chat, or why the coach can't run here:
/// [coachAvailabilityProvider]'s typed failure, through
/// [CoachUnavailableCard]; with no consent, **Turn on your AI coach**, which
/// opens the consent screen), the note that he's an AI and this isn't
/// medical advice ([CoachMedicalNote], in every state), the weekly check-in
/// ([CoachWeeklyCard], while the coach is available), and the past sessions,
/// newest first ([coachSessionListProvider]), each opening its read-only
/// transcript.
///
/// [lockedCard], when the app gives one, takes the place of the coach card
/// and the weekly check-in: the app's way of saying the coach can't be
/// started yet for a reason this package doesn't know about (the
/// subscription, #183). Past sessions stay listed and readable below it.
///
/// Knows nothing about routing (CLAUDE.md §5): [onChatRequested],
/// [onWeeklyRequested], [onConsentRequested] and [onSessionSelected] are
/// wired by the app layer. Past sessions stay readable with the coach off.
/// Only ever built on the iPhone; the app has no route to it on the Mac.
///
/// Shown over the shell, with no tab bar; [onBack] leaves it.
class CoachHomeModule extends ConsumerWidget {
  /// Creates the screen.
  const CoachHomeModule({
    required this.onBack,
    required this.onChatRequested,
    required this.onWeeklyRequested,
    required this.onConsentRequested,
    required this.onSessionSelected,
    this.lockedCard,
    super.key,
  });

  /// Shown instead of the coach card and the weekly check-in when set; the
  /// past sessions stay. `null` (the default) shows the coach as usual.
  final Widget? lockedCard;

  /// Called by the back button.
  final void Function() onBack;

  /// Called when "Start a chat" is tapped.
  final void Function() onChatRequested;

  /// Called when the weekly card's "Start the check-in" is tapped.
  final void Function() onWeeklyRequested;

  /// Called by "Turn on your AI coach" while the coach is off: open the
  /// consent screen. The screen follows the answer by itself.
  final void Function() onConsentRequested;

  /// Called with a past session's id when it's tapped.
  final void Function(String sessionId) onSessionSelected;

  /// Keeps the cards phone-width on a wide window.
  static const double maxWidth = 480;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final availability = ref.watch(coachAvailabilityProvider);
    final sessions = ref.watch(coachSessionListProvider);
    final padding = MediaQuery.paddingOf(context);

    return Scaffold(
      child: SingleChildScrollView(
        key: const Key('coachHomeScroll'),
        padding: EdgeInsets.fromLTRB(
          18,
          padding.top + 16,
          18,
          padding.bottom + 24,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    spacing: 12,
                    children: [
                      GlassIconButton(
                        key: const Key('coachHomeBack'),
                        icon: LucideIcons.chevronLeft,
                        semanticLabel: 'Back',
                        onPressed: onBack,
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Talk to Charles',
                            style: context.steadyType.headline.copyWith(
                              fontSize: 28,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _CharlesGreeting(
                  text: lockedCard == null && !availability.hasError
                      ? CoachCopy.greeting
                      : CoachCopy.introduction,
                ),
                if (lockedCard case final locked?)
                  locked
                else
                  // The chat card's skeleton while availability is checked
                  // (a local check: usually too quick to show anything).
                  SteadyLoading(
                    loading: availability.isLoading,
                    label: 'Checking Charles',
                    skeleton: const SteadySkeleton.card(),
                    child: switch (availability) {
                      AsyncError(:final error) => CoachUnavailableCard(
                        failure: error is Failure
                            ? error
                            : const CoachServerFailure(),
                        onRetry: () =>
                            ref.invalidate(coachAvailabilityProvider),
                        onTurnOn: onConsentRequested,
                      ),
                      AsyncValue(hasValue: true) => _ChatCard(
                        onChatRequested: onChatRequested,
                      ),
                      _ => null,
                    },
                  ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: CoachMedicalNote(),
                ),
                if (lockedCard == null && availability is AsyncData)
                  CoachWeeklyCard(onWeeklyRequested: onWeeklyRequested),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Semantics(
                    header: true,
                    child: Text(
                      'PAST CONVERSATIONS',
                      style: context.steadyType.eyebrow,
                    ),
                  ),
                ),
                // Past sessions: a few rows' skeleton on the first read; a
                // re-read keeps the list under the bar.
                SteadyLoading(
                  loading: sessions.isLoading,
                  label: 'Loading past conversations',
                  skeleton: const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      SteadySkeleton.box(height: 64),
                      SteadySkeleton.box(height: 64),
                    ],
                  ),
                  child: switch (sessions) {
                    AsyncError() => Text(
                      "Couldn't read past conversations on this iPhone.",
                      key: const Key('coachHistoryError'),
                      style: context.steadyType.body,
                    ),
                    AsyncValue(:final value?) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        if (value.isEmpty)
                          Text(
                            'Your conversations with Charles will show up '
                            'here. They stay on this iPhone.',
                            key: const Key('coachHistoryEmpty'),
                            style: context.steadyType.body,
                          )
                        else
                          for (final session in value)
                            _SessionTile(
                              session: session,
                              onPressed: () => onSessionSelected(session.id),
                            ),
                      ],
                    ),
                    _ => null,
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Charles standing on the card below him, saying [text].
class _CharlesGreeting extends StatelessWidget {
  const _CharlesGreeting({required this.text});

  final String text;

  static const double _size = 92;

  /// The gap the column leaves under him, and the space the drawing leaves
  /// under its feet (3.6 of its 64 units): moved down by both, he stands on
  /// the card.
  static const double _drop = 12 + _size * 3.6 / 64;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Transform.translate(
        offset: const Offset(0, _drop),
        child: const ExcludeSemantics(child: SteadyTortoise(size: _size)),
      ),
      Flexible(
        child: Semantics(
          container: true,
          label: 'Charles: $text',
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.steadyColors.bgInput,
              borderRadius: SteadyRadii.chatBubble,
              border: Border.all(color: context.steadyColors.borderSubtle),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                text,
                key: const Key('charlesGreeting'),
                style: context.steadyType.body.copyWith(
                  color: context.steadyColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _ChatCard extends StatelessWidget {
  const _ChatCard({required this.onChatRequested});

  final void Function() onChatRequested;

  @override
  Widget build(BuildContext context) => GlassCard(
    key: const Key('coachChatCard'),
    tint: GlassCardTint.coach,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text('Talk it through', style: context.steadyType.cardTitle),
        ),
        const SizedBox(height: 8),
        Text(
          'A short chat about your own tracking, with your last seven days '
          'in view.',
          style: context.steadyType.body,
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 52,
          child: PrimaryButton(
            key: const Key('coachStartChat'),
            onPressed: onChatRequested,
            child: const Center(child: Text('Start a chat')),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Replies come through Steady’s server. The conversation is saved '
          'only on this iPhone.',
          style: context.steadyType.body.copyWith(
            fontSize: 13,
            color: context.steadyColors.textTertiary,
          ),
        ),
      ],
    ),
  );
}

/// One past session: its kind and date, and its summary (or, without one,
/// the person's first message), two lines at most.
class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session, required this.onPressed});

  final CoachSession session;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final title =
        '${coachSessionKindLabel(session.kind)} · '
        '${coachSessionDateLabel(session.startedAt)}';
    final preview =
        session.summary ??
        session.messages
            .where((m) => m.role == CoachMessageRole.user)
            .map((m) => m.text)
            .firstOrNull ??
        '';
    return Semantics(
      container: true,
      button: true,
      label: preview.isEmpty ? title : '$title. $preview',
      // `excludeSemantics` drops the Clickable's own action along with its
      // labels, so without this the tile announces as a button VoiceOver
      // can't activate.
      onTap: onPressed,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Clickable(
          key: Key('coachSession_${session.id}'),
          onPressed: onPressed,
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          decoration: WidgetStatePropertyAll(
            BoxDecoration(
              color: context.steadyColors.glassFill,
              borderRadius: BorderRadius.circular(SteadyRadii.tile),
              border: Border.all(color: context.steadyColors.glassBorder),
            ),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Text(
                      title,
                      style: context.steadyType.body.copyWith(
                        color: context.steadyColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (preview.isNotEmpty)
                      Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.steadyType.body.copyWith(
                          fontSize: 14,
                          color: context.steadyColors.textTertiary,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: context.steadyColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
