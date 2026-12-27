import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/appearance.dart';
import 'package:ui_kit/ui_kit.dart';

/// Settings → Appearance (#489): "Change with the day", and when it's off,
/// Match iPhone, Light or Dark.
class AppearanceCard extends ConsumerWidget {
  /// Creates the card.
  const AppearanceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appearanceControllerProvider);
    void change({bool? changesWithDay, AppearanceChoice? choice}) => unawaited(
      ref
          .read(appearanceControllerProvider.notifier)
          .changeAppearance(
            AppearanceSettings(
              changesWithDay: changesWithDay ?? settings.changesWithDay,
              choice: choice ?? settings.choice,
            ),
          ),
    );
    return SteadyCard(
      key: const Key('appearanceCard'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Appearance', style: context.steadyType.cardTitle),
          const SizedBox(height: 8),
          Text(
            'Light until 6:00 PM, then dark. Light again at 6:00 AM.',
            style: context.steadyType.body,
          ),
          const SizedBox(height: 16),
          Switch(
            key: const Key('appearanceDaySwitch'),
            value: settings.changesWithDay,
            onChanged: (on) => change(changesWithDay: on),
            trailing: Flexible(
              child: Text(
                'Change with the day',
                style: context.steadyType.body,
              ),
            ),
          ),
          if (!settings.changesWithDay) ...[
            const SizedBox(height: 16),
            for (final (choice, label, note) in const [
              (
                AppearanceChoice.matchIPhone,
                'Match iPhone',
                "Follows your iPhone's light or dark setting",
              ),
              (AppearanceChoice.light, 'Light', null),
              (AppearanceChoice.dark, 'Dark', null),
            ])
              _ChoiceRow(
                key: Key('appearance_${choice.name}'),
                label: label,
                note: note,
                picked: settings.choice == choice,
                onPressed: () => change(choice: choice),
              ),
          ],
        ],
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.label,
    required this.note,
    required this.picked,
    required this.onPressed,
    super.key,
  });

  final String label;
  final String? note;
  final bool picked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.steadyColors;
    return Semantics(
      container: true,
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: picked,
      onTap: onPressed,
      label: [label, ?note].join('. '),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.borderSubtle)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: context.steadyType.body.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (note case final note?)
                      Text(note, style: context.steadyType.body),
                  ],
                ),
              ),
              if (picked)
                Icon(LucideIcons.check, size: 20, color: colors.accentTeal),
            ],
          ),
        ),
      ),
    );
  }
}
