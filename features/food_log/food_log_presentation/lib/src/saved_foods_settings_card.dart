import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/meals.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:food_log_presentation/src/saved_foods.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Settings' "Saved foods" card (#237, iPhone only): how many there are,
/// that they stay on this iPhone (and in its device backup), "Edit saved
/// foods" ([onEditRequested], the saved foods screen) and "Delete saved
/// foods" (asks first). Deleting them never touches Apple Health.
///
/// Renders nothing unless [foodLogSupportAvailableProvider] is `true`. The
/// app layer composes it into the settings screen's `sections`.
class SavedFoodsSettingsCard extends ConsumerStatefulWidget {
  /// Creates the card.
  const SavedFoodsSettingsCard({required this.onEditRequested, super.key});

  /// Opens the saved foods screen.
  final VoidCallback onEditRequested;

  @override
  ConsumerState<SavedFoodsSettingsCard> createState() =>
      _SavedFoodsSettingsCardState();
}

class _SavedFoodsSettingsCardState
    extends ConsumerState<SavedFoodsSettingsCard> {
  var _deleting = false;

  /// After a delete: `null` for none yet, else whether it worked.
  bool? _deleted;

  Future<void> _confirmAndDelete() async {
    final confirmed = await showOverlay<bool>(
      context,
      const DialogConfiguration(),
      builder: (context) => SteadyAlertDialog(
        title: const Text(FoodLogCopy.deleteSavedFoodsTitle),
        content: const Text(FoodLogCopy.deleteSavedFoodsBody),
        actions: [
          OutlineButton(
            key: const Key('savedFoodsDeleteCancel'),
            onPressed: () => unawaited(closeOverlay<bool>(context, false)),
            child: const Text(FoodLogCopy.cancel),
          ),
          DestructiveButton(
            key: const Key('savedFoodsDeleteConfirm'),
            onPressed: () => unawaited(closeOverlay<bool>(context, true)),
            child: const Text(FoodLogCopy.deleteSavedFood),
          ),
        ],
      ),
    ).future;
    if (confirmed != true || !mounted) return;
    setState(() {
      _deleting = true;
      _deleted = null;
    });
    final failure =
        await ref.read(savedFoodsProvider.notifier).deleteAllSavedFoods() ??
        await ref.read(mealsProvider.notifier).deleteAllMeals();
    if (!mounted) return;
    setState(() {
      _deleting = false;
      _deleted = failure == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(foodLogSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final foods = ref.watch(savedFoodsProvider);
    final meals = ref.watch(mealsProvider);
    final foodCount = foods.value?.length;
    final mealCount = meals.value?.length;
    // Both counts are read before the card says anything or enables a button.
    final count = foodCount == null || mealCount == null
        ? null
        : foodCount + mealCount;
    final destructive = Theme.of(context).colorScheme.destructive;
    final status = switch (_deleted) {
      true => FoodLogCopy.savedFoodsDeleted,
      false => FoodLogCopy.savedFoodsDeleteFailed,
      null when foods.hasError || meals.hasError =>
        FoodLogCopy.savedFoodsFailed,
      null => null,
    };

    return SteadyCard(
      key: const Key('savedFoodsSettingsCard'),
      child: SteadyLoading(
        loading: _deleting,
        label: FoodLogCopy.deleteSavedFoods,
        barOffset: SteadyLoading.barOffsetInPadding(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              FoodLogCopy.savedFoodsCardTitle,
              style: context.steadyType.cardTitle,
            ),
            const SizedBox(height: 8),
            if (count != null) ...[
              Text(
                '${FoodLogCopy.savedFoodsCount(foodCount!)} · '
                '${FoodLogCopy.mealsCount(mealCount!)}',
                key: const Key('savedFoodsCount'),
                style: context.steadyType.body.copyWith(
                  color: context.steadyColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              FoodLogCopy.savedFoodsStorageLine,
              key: const Key('savedFoodsStorageLine'),
              style: context.steadyType.body,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  height: 44,
                  child: OutlineButton(
                    key: const Key('savedFoodsEditButton'),
                    onPressed: _deleting || (count ?? 0) == 0
                        ? null
                        : widget.onEditRequested,
                    child: const Text(FoodLogCopy.editSavedFoods),
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: OutlineButton(
                    key: const Key('savedFoodsDeleteButton'),
                    leading: Icon(LucideIcons.trash2, color: destructive),
                    onPressed: _deleting || (count ?? 0) == 0
                        ? null
                        : () => unawaited(_confirmAndDelete()),
                    child: Text(
                      FoodLogCopy.deleteSavedFoods,
                      style: TextStyle(color: destructive),
                    ),
                  ),
                ),
              ],
            ),
            if (status != null) ...[
              const SizedBox(height: 8),
              Text(
                status,
                key: const Key('savedFoodsDeleteStatus'),
                style: context.steadyType.body,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
