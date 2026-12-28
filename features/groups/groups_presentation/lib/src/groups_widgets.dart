import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_consent_controller.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The frame of the Groups screens over the tab: a bar with [title] and a
/// back button, over content that scrolls and stays phone-width.
class GroupsPage extends StatelessWidget {
  /// Creates the frame.
  const GroupsPage({
    required this.title,
    required this.child,
    this.onBack,
    this.busy = false,
    super.key,
  });

  /// The app bar's title.
  final String title;

  /// Goes back, or `null` for no back button.
  final VoidCallback? onBack;

  /// Whether something is being sent: leaving waits until it's answered.
  final bool busy;

  /// The content.
  final Widget child;

  /// The widest the content gets.
  static const double maxWidth = 480;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: SteadyFlatSections(
      child: Scaffold(
        headers: [
          AppBar(
            backgroundColor: context.steadyColors.bgScreen,
            leading: [
              if (onBack != null)
                Semantics(
                  label: 'Back',
                  button: true,
                  child: IconButton.ghost(
                    key: const Key('groupsBack'),
                    icon: const Icon(LucideIcons.chevronLeft),
                    onPressed: busy ? null : onBack,
                  ),
                ),
            ],
            title: Text(title),
          ),
        ],
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: const Key('groupsScroll'),
            padding: const EdgeInsets.fromLTRB(
              SteadyFlatSections.margin,
              12,
              SteadyFlatSections.margin,
              24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: maxWidth),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// [child] at the side margin, and phone-width, on a tab whose landscape
/// spans the screen (#493).
class GroupsInset extends StatelessWidget {
  /// Creates the inset.
  const GroupsInset({required this.child, super.key});

  /// The words or buttons.
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: GroupsPage.maxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SteadyFlatSections.margin,
        ),
        child: child,
      ),
    ),
  );
}

/// A screen's heading.
class GroupsHeading extends StatelessWidget {
  /// Creates the heading.
  const GroupsHeading(this.text, {this.centered = false, super.key});

  /// What it says.
  final String text;

  /// Whether it's centred, under the tortoise.
  final bool centered;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: context.steadyType.headline,
      textAlign: centered ? TextAlign.center : null,
    ),
  );
}

/// A full-width button, tall enough to tap and free to grow with the text.
class GroupsButton extends StatelessWidget {
  /// Creates the screen's main button.
  const GroupsButton.primary(this.label, {required this.onPressed, super.key})
    : _primary = true;

  /// Creates another button.
  const GroupsButton.secondary(this.label, {required this.onPressed, super.key})
    : _primary = false;

  /// What it says.
  final String label;

  /// What it does, or `null` while it can't.
  final VoidCallback? onPressed;

  final bool _primary;

  @override
  Widget build(BuildContext context) {
    final text = Center(child: Text(label, textAlign: TextAlign.center));
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: _primary
          ? PrimaryButton(onPressed: onPressed, child: text)
          : OutlineButton(onPressed: onPressed, child: text),
    );
  }
}

/// The tortoise over a heading, some words and buttons: the screens with
/// one thing to say.
class GroupsMessage extends StatelessWidget {
  /// Creates the message.
  const GroupsMessage({
    required this.title,
    required this.text,
    this.children = const [],
    super.key,
  });

  /// The heading.
  final String title;

  /// Under it.
  final String text;

  /// Under that, such as buttons.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 24),
      const Center(child: SteadyTortoise(size: 140)),
      const SizedBox(height: 24),
      GroupsHeading(title, centered: true),
      const SizedBox(height: 12),
      Text(text, style: context.steadyType.body, textAlign: TextAlign.center),
      const SizedBox(height: 24),
      ...children,
    ],
  );
}

/// What went wrong, read out as it appears, with a button under it when
/// there's something to do about it.
///
/// Without consent, someone who agreed to an earlier version is told what
/// changed (#470).
class GroupsProblem extends ConsumerWidget {
  /// Creates it for [error], the state of a provider that failed.
  ///
  /// [onTryAgain] is `null` where the screen's own button tries again.
  const GroupsProblem(
    this.error, {
    required this.onConsentRequested,
    this.onTryAgain,
    super.key,
  });

  /// The failure.
  final Object? error;

  /// Opens the consent screen: shown instead of [onTryAgain] when that's
  /// what is missing.
  final VoidCallback? onConsentRequested;

  /// Runs it again.
  final VoidCallback? onTryAgain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final noConsent = error is GroupsConsentNotGivenFailure;
    final outdated = noConsent
        ? ref.watch(groupsConsentOutdatedProvider)
        : const AsyncData(false);
    // A moment, so one message isn't read out over the other.
    if (outdated.isLoading) return const SizedBox.shrink();
    final (label, key, action) = noConsent
        ? (GroupsCopy.seeShared, 'groupsSeeShared', onConsentRequested)
        : (GroupsCopy.tryAgain, 'groupsTryAgain', onTryAgain);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        GroupsFieldProblem(
          outdated.value ?? false
              ? GroupsConsent.changed
              : GroupsCopy.problem(error),
          key: const Key('groupsProblem'),
        ),
        if (action != null)
          GroupsButton.secondary(label, key: Key(key), onPressed: action),
      ],
    );
  }
}

/// One line about something that didn't work, read out as it appears.
class GroupsFieldProblem extends StatelessWidget {
  /// Creates the line.
  const GroupsFieldProblem(this.text, {super.key});

  /// What it says.
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      text,
      style: context.steadyType.body.copyWith(
        color: context.steadyColors.textPrimary,
      ),
    ),
  );
}

/// What someone banned from Groups sees instead of any Groups screen:
/// never a way to start or join. [appealCode] is what to quote.
class GroupsBannedView extends StatelessWidget {
  /// Creates the view.
  const GroupsBannedView({
    required this.appealCode,
    required this.contactEmail,
    required this.onEmailRequested,
    super.key,
  });

  /// The short code that finds the ban, or `null` when there's none.
  final String? appealCode;

  /// Where to write, shown for anyone without Mail set up.
  final String contactEmail;

  /// Opens an email with the code in it.
  final void Function(String? appealCode) onEmailRequested;

  @override
  Widget build(BuildContext context) => GroupsMessage(
    key: const Key('groupsBanned'),
    title: GroupsCopy.bannedTitle,
    text: GroupsCopy.banned,
    children: [
      if (appealCode case final code?) ...[
        Text(
          GroupsCopy.bannedCode,
          style: context.steadyType.body,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        SelectableText(
          code,
          key: const Key('groupsAppealCode'),
          style: context.steadyType.cardTitle.copyWith(letterSpacing: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
      ],
      GroupsButton.primary(
        GroupsCopy.emailUs,
        key: const Key('groupsEmailUs'),
        onPressed: () => onEmailRequested(appealCode),
      ),
      const SizedBox(height: 12),
      SelectableText(
        contactEmail,
        key: const Key('groupsContactEmail'),
        style: context.steadyType.body,
        textAlign: TextAlign.center,
      ),
    ],
  );
}

/// A labelled text field, with a [hint] or what's wrong with it underneath.
class GroupsField extends StatelessWidget {
  /// Creates the field.
  const GroupsField({
    required this.fieldKey,
    required this.label,
    required this.controller,
    required this.enabled,
    required this.onChanged,
    this.maxLength,
    this.hint,
    this.problem,
    this.isCode = false,
    this.textInputAction,
    this.onSubmitted,
    super.key,
  });

  /// The text field's key.
  final Key fieldKey;

  /// Above the field, and read with it.
  final String label;

  /// The text.
  final TextEditingController controller;

  /// Whether it can be edited.
  final bool enabled;

  /// After every edit.
  final VoidCallback onChanged;

  /// The most Unicode code points it takes, as the server counts them.
  final int? maxLength;

  /// Under the field.
  final String? hint;

  /// Under the field instead of [hint].
  final String? problem;

  /// Whether it takes an invite code: capitals, and nothing corrected.
  final bool isCode;

  /// The keyboard's action button.
  final TextInputAction? textInputAction;

  /// That button, pressed.
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      ExcludeSemantics(
        child: Text(
          label,
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      Semantics(
        label: label,
        hint: problem == null ? hint : null,
        textField: true,
        child: TextField(
          key: fieldKey,
          controller: controller,
          enabled: enabled,
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: isCode
              ? TextCapitalization.characters
              : TextCapitalization.words,
          textInputAction: textInputAction,
          inputFormatters: [
            if (maxLength case final max?) CodePointLimitFormatter(max),
          ],
          onChanged: (_) => onChanged(),
          onSubmitted: (_) => onSubmitted?.call(),
        ),
      ),
      if (problem case final problem?)
        GroupsFieldProblem(problem)
      else if (hint case final hint?)
        ExcludeSemantics(child: Text(hint, style: context.steadyType.body)),
    ],
  );
}

/// Keeps text within [max] Unicode code points, as the server counts them,
/// cut at a whole character so an emoji is never split.
class CodePointLimitFormatter extends TextInputFormatter {
  /// Creates the formatter.
  const CodePointLimitFormatter(this.max);

  /// The most code points kept.
  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.runes.length <= max) return newValue;
    final kept = StringBuffer();
    var codePoints = 0;
    for (final character in newValue.text.characters) {
      codePoints += character.runes.length;
      if (codePoints > max) break;
      kept.write(character);
    }
    final text = '$kept';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Shows [sheet] over everything, sliding up from the bottom. Completes with
/// what it was closed with.
Future<T?> showGroupsSheet<T>(BuildContext context, Widget sheet) =>
    showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: context.steadyColors.sheetScrim,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, _, _) {
        final padding = MediaQuery.paddingOf(context);
        return Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              padding.top + 12,
              12,
              padding.bottom + 12,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: GroupsPage.maxWidth),
              child: sheet,
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, _, child) {
        if (MediaQuery.disableAnimationsOf(context)) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.25),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
