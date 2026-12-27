import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_entries.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_item_form.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:food_log_presentation/src/meal_time.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// One food entry, opened from Today's card (issue #202, §5): what it is,
/// how much, its calories and macros, when, and that Steady saved it to
/// Apple Health; with **Edit** (rewrites it in Health: the new values are
/// written, then the old ones removed) and **Delete from Apple Health**
/// (asked once more first).
///
/// Looks the entry up among today's and yesterday's food
/// (`foodEntryProvider`); one deleted in the Health app, or older, says
/// so. [onChanged] runs after an edit or a delete, so the app re-reads
/// Today's Health totals; [onDeleted] then closes the screen. [onBack] is
/// the back button. [onOpenSettings] opens Settings when Steady may no
/// longer write food.
///
/// Built from `shadcn_flutter` and `ui_kit` only.
class FoodEntryModule extends ConsumerStatefulWidget {
  /// Creates the screen for [entryId].
  const FoodEntryModule({
    required this.entryId,
    required this.onBack,
    required this.onChanged,
    required this.onDeleted,
    required this.onOpenSettings,
    super.key,
  });

  /// The entry's id.
  final String entryId;

  /// Back to where it was opened from.
  final VoidCallback onBack;

  /// Called after the entry was changed or deleted in Apple Health.
  final VoidCallback onChanged;

  /// Called after the entry was deleted.
  final VoidCallback onDeleted;

  /// Opens the Settings app.
  final VoidCallback onOpenSettings;

  @override
  ConsumerState<FoodEntryModule> createState() => _FoodEntryModuleState();
}

class _FoodEntryModuleState extends ConsumerState<FoodEntryModule> {
  var _editing = false;
  var _confirmingDelete = false;
  var _deleted = false;
  FoodItemDraft? _draft;
  DateTime? _at;

  FoodEntryController get _controller =>
      ref.read(foodEntryControllerProvider(widget.entryId).notifier);

  Future<void> _save(FoodEntry entry) async {
    final draft = _draft;
    if (draft == null) return;
    final saved = await _controller.editFoodEntry(
      entry.copyWith(
        name: draft.name,
        amount: draft.amount,
        kcal: draft.kcal,
        proteinGrams: draft.proteinGrams,
        carbsGrams: draft.carbsGrams,
        fatGrams: draft.fatGrams,
        loggedAt: _at ?? entry.loggedAt,
      ),
    );
    if (!mounted || !saved) return;
    setState(() => _editing = false);
    widget.onChanged();
  }

  Future<void> _delete() async {
    final deleted = await _controller.deleteFoodEntry();
    if (!mounted || !deleted) return;
    setState(() => _deleted = true);
    widget.onChanged();
    widget.onDeleted();
  }

  @override
  Widget build(BuildContext context) {
    final entry = ref.watch(foodEntryProvider(widget.entryId));
    final write = ref.watch(foodEntryControllerProvider(widget.entryId));
    final now = ref.watch(foodLogClockProvider)();
    final found = entry.value;
    final title = found?.name ?? FoodLogCopy.unnamedFood;

    return Scaffold(
      headers: [
        AppBar(
          title: Text(entry.hasValue && found != null ? title : ''),
          leading: [
            Semantics(
              label: FoodLogCopy.backToToday,
              button: true,
              excludeSemantics: true,
              child: IconButton.ghost(
                key: const Key('foodEntryBack'),
                icon: const Icon(LucideIcons.chevronLeft),
                onPressed: write.isLoading ? null : widget.onBack,
              ),
            ),
          ],
        ),
      ],
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              key: const Key('foodEntryScreen'),
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
              children: [
                SteadyLoading(
                  loading: entry.isLoading,
                  label: 'Loading this food',
                  skeleton: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      SteadySkeleton.line(widthFactor: 0.6),
                      SteadySkeleton.line(widthFactor: 0.4),
                      SteadySkeleton.line(widthFactor: 0.7),
                    ],
                  ),
                  child: switch (entry) {
                    AsyncError(:final error) when !entry.hasValue => Text(
                      FoodLogCopy.saveProblem(error),
                      key: const Key('foodEntryError'),
                      style: context.steadyType.body,
                    ),
                    _ when !entry.hasValue => null,
                    _ when found == null || _deleted => Text(
                      FoodLogCopy.entryGone,
                      key: const Key('foodEntryGone'),
                      style: context.steadyType.body,
                    ),
                    _ when _editing => _editor(found, now, write),
                    _ => _details(found, now, write),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _details(FoodEntry entry, DateTime now, AsyncValue<void> write) {
    final macros = foodMacrosLine(
      protein: entry.proteinGrams,
      carbs: entry.carbsGrams,
      fat: entry.fatGrams,
    );
    final busy = write.isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(
          foodEntrySummary(entry),
          key: const Key('foodEntrySummary'),
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textPrimary,
          ),
        ),
        if (macros != null) Text(macros, style: context.steadyType.body),
        Text(
          foodDayTimeLabel(entry.loggedAt, now: now),
          key: const Key('foodEntryTime'),
          style: context.steadyType.body,
        ),
        const SizedBox(height: 6),
        Text(FoodLogCopy.savedBySteady, style: _caption(context)),
        Text(
          entry.estimated
              ? FoodLogCopy.estimatedAndChecked
              : FoodLogCopy.typedByHand,
          style: _caption(context),
        ),
        if (write case AsyncError(:final error)) ...[
          const SizedBox(height: 10),
          _problem(error),
        ],
        const SizedBox(height: 22),
        SteadyLoading(
          loading: busy,
          label: FoodLogCopy.savingLabel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              if (!_confirmingDelete) ...[
                SizedBox(
                  height: 52,
                  child: OutlineButton(
                    key: const Key('foodEntryEdit'),
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            _editing = true;
                            _draft = FoodItemDraft(
                              name: entry.name,
                              amount: entry.amount,
                              kcal: entry.kcal,
                              proteinGrams: entry.proteinGrams,
                              carbsGrams: entry.carbsGrams,
                              fatGrams: entry.fatGrams,
                              estimated: entry.estimated,
                            );
                            _at = entry.loggedAt;
                          }),
                    child: const Center(child: Text(FoodLogCopy.edit)),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: GhostButton(
                    key: const Key('foodEntryDelete'),
                    onPressed: busy
                        ? null
                        : () => setState(() => _confirmingDelete = true),
                    child: const Text(FoodLogCopy.deleteFromHealth),
                  ),
                ),
              ] else ...[
                Text(
                  FoodLogCopy.deleteConfirm,
                  key: const Key('foodEntryDeleteConfirm'),
                  style: context.steadyType.body,
                ),
                Row(
                  spacing: 10,
                  children: [
                    PrimaryButton(
                      key: const Key('foodEntryDeleteYes'),
                      onPressed: busy ? null : () => unawaited(_delete()),
                      child: const Text(FoodLogCopy.delete),
                    ),
                    OutlineButton(
                      key: const Key('foodEntryDeleteNo'),
                      onPressed: busy
                          ? null
                          : () => setState(() => _confirmingDelete = false),
                      child: const Text(FoodLogCopy.keep),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _editor(FoodEntry entry, DateTime now, AsyncValue<void> write) {
    final busy = write.isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        FoodItemForm(
          initial: _draft,
          nameRequired: false,
          estimated: entry.estimated,
          enabled: !busy,
          onChanged: (draft) => setState(() => _draft = draft),
        ),
        MealTimeRow(
          at: _at ?? entry.loggedAt,
          now: now,
          enabled: !busy,
          onChanged: (at) => setState(() => _at = at),
        ),
        if (write case AsyncError(:final error)) _problem(error),
        SteadyLoading(
          loading: busy,
          label: FoodLogCopy.savingLabel,
          child: Row(
            spacing: 10,
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: PrimaryButton(
                    key: const Key('foodEntrySave'),
                    onPressed: busy || _draft == null
                        ? null
                        : () => unawaited(_save(entry)),
                    child: const Center(child: Text(FoodLogCopy.saveChanges)),
                  ),
                ),
              ),
              SizedBox(
                height: 52,
                child: OutlineButton(
                  key: const Key('foodEntryEditCancel'),
                  onPressed: busy
                      ? null
                      : () => setState(() => _editing = false),
                  child: const Text(FoodLogCopy.cancel),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _problem(Object failure) => GlassCard(
    key: const Key('foodEntryProblem'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          FoodLogCopy.saveProblem(failure),
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textPrimary,
          ),
        ),
        if (failure is FoodLogWriteDeniedFailure)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlineButton(
              key: const Key('foodEntryOpenSettings'),
              onPressed: widget.onOpenSettings,
              child: const Text(FoodLogCopy.openSettings),
            ),
          ),
      ],
    ),
  );

  static TextStyle _caption(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: context.steadyColors.textMuted,
  );
}
