/// Logging a weight (the ruler from `ui_kit`), saved to Apple Health.
///
/// The weight goes to Health only: never to Steady's iCloud-synced store
/// (App Store 5.1.3(ii)). Health is where Steady reads weight from, so the
/// new reading shows on Today like any other once it's saved.
///
/// Writing is asked for here, the first time someone saves a weight, not at
/// launch or when Health is connected: reading and writing are separate
/// permissions, and Steady asks to write weight only.
library;

import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/src/live_health.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

part 'log_weight.g.dart';

/// Where the ruler starts when Health has no weight to start from, in
/// kilograms: 135 lb, so it shows as 135.0 lb (about 61.2 kg). Only a
/// placeholder: Save stays off until the ruler moves.
const double logWeightDefaultKg = 135 / poundsPerKilogram;

/// Regions where body weight is usually in pounds: the United States,
/// Liberia and Myanmar.
const Set<String> poundsRegions = {'US', 'LR', 'MM'};

/// The unit to show before Health can say which it uses (it answers only
/// after its permission sheet has been shown, and someone with no weight in
/// Health often hasn't seen it): pounds in [poundsRegions], else kilograms.
/// [countryCode] is the phone's region, e.g. `US`; `null` is kilograms.
WeightUnit weightUnitForRegion(String? countryCode) =>
    poundsRegions.contains(countryCode?.toUpperCase())
    ? WeightUnit.pounds
    : WeightUnit.kilograms;

/// The ruler for [unit]: kilograms or pounds, in tenths. Stones show on the
/// ruler in pounds, since a ruler of stones and pounds can't step evenly.
({double min, double max, String label, double perKg}) logWeightScale(
  WeightUnit unit,
) => switch (unit) {
  WeightUnit.kilograms => (min: 20, max: 300, label: 'kg', perKg: 1),
  WeightUnit.pounds || WeightUnit.stones => (
    min: 44,
    max: 660,
    label: 'lb',
    perKg: poundsPerKilogram,
  ),
};

/// The latest weight reading in [days], in kilograms, or `null` with none.
double? latestWeightKg(Iterable<HealthDayTotals> days) {
  HealthDayTotals? latest;
  for (final day in days) {
    if (day.weightKg == null) continue;
    if (latest == null || day.date.isAfter(latest.date)) latest = day;
  }
  return latest?.weightKg;
}

/// Saving a weight to Health. `AsyncData(null)` until something happens;
/// `AsyncLoading` while saving; `AsyncError` with a typed [Failure] when it
/// couldn't be saved (a [HealthWriteDeniedFailure] when writing isn't
/// allowed).
///
/// Auto-dispose: it belongs to the screen.
@riverpod
class LogWeightController extends _$LogWeightController {
  @override
  FutureOr<void> build() {}

  /// Domain event: WeightLogged. Asks to write weight unless it's allowed
  /// (iOS shows the sheet only the first time), then
  /// saves [kilograms] at the current time to Health, and re-reads Health
  /// so Today shows it, even if the screen closed meanwhile. Returns whether
  /// it was saved.
  Future<bool> logWeight(double kilograms) async {
    if (!ref.mounted || state.isLoading) return false;
    final health = ref.read(metricsHealthKitRepositoryProvider);
    if (health == null) return false;
    state = const AsyncLoading();
    // Held until the save ends: closing the screen mid-save would otherwise
    // dispose this before it re-reads Health, and Today would keep showing
    // the old weight although the new one is in Health.
    final link = ref.keepAlive();
    try {
      return await _save(health, kilograms);
    } finally {
      link.close();
    }
  }

  Future<bool> _save(HealthKitRepository health, double kilograms) async {
    var status = await health.weightWriteStatus();
    if (!ref.mounted) return false;
    // Ask whenever writing isn't allowed, not only when it's undetermined:
    // iOS 27 answers `denied` before the sheet was ever shown (seen on an
    // iPhone on 27.2.1), and asking then shows the sheet. Where it really
    // was answered, HealthKit returns at once without showing anything.
    if (status case Ok(
      value: HealthWriteStatus.notDetermined || HealthWriteStatus.denied,
    )) {
      final asked = await health.requestWeightWriteAccess();
      if (!ref.mounted) return false;
      if (asked case Err(:final failure)) return _fail(failure);
      status = await health.weightWriteStatus();
      if (!ref.mounted) return false;
    }
    switch (status) {
      case Err(:final failure):
        return _fail(failure);
      case Ok(value: HealthWriteStatus.allowed):
        break;
      case Ok():
        return _fail(const HealthWriteDeniedFailure());
    }

    final saved = await health.saveWeight(
      kilograms: kilograms,
      at: DateTime.now(),
    );
    if (!ref.mounted) return false;
    if (saved case Err(:final failure)) return _fail(failure);
    ref
      ..invalidate(healthDayTotalsProvider)
      ..invalidate(healthWeightUnitProvider);
    state = const AsyncData(null);
    return true;
  }

  bool _fail(Failure failure) {
    state = AsyncError(failure, StackTrace.current);
    return false;
  }
}

/// The Log weight screen: the ruler, starting at the latest reading in
/// Health, in the unit the Health app uses (before Health can say, the
/// phone's region's: [weightUnitForRegion]), and "Save to Apple Health". No
/// unit switch.
///
/// With no reading in the last 30 days, the ruler starts at
/// [logWeightDefaultKg] as a placeholder and Save stays off until the
/// person moves it, so a weight is never saved that they didn't pick.
///
/// Calls [onSaved] once the weight is in Health, and [onClosed] from the
/// close button. iPhone only: the app opens it only where Health is bound.
class LogWeightModule extends ConsumerStatefulWidget {
  /// Creates the screen.
  const LogWeightModule({
    required this.onSaved,
    required this.onClosed,
    super.key,
  });

  /// Called after the weight was saved.
  final VoidCallback onSaved;

  /// Called from the close button.
  final VoidCallback onClosed;

  @override
  ConsumerState<LogWeightModule> createState() => _LogWeightModuleState();
}

class _LogWeightModuleState extends ConsumerState<LogWeightModule> {
  /// The ruler's value, in the ruler's unit; `null` until the person moves
  /// it, so it follows Health's reading until then.
  double? _picked;

  late final ({DateTime start, DateTime end}) _window = healthHistoryWindow(
    DateTime.now(),
  );

  Future<void> _save(double kilograms) async {
    final saved = await ref
        .read(logWeightControllerProvider.notifier)
        .logWeight(kilograms);
    if (saved && mounted) widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final days = ref.watch(healthDayTotalsProvider(_window.start, _window.end));
    final unit = ref.watch(healthWeightUnitProvider);
    final saving = ref.watch(logWeightControllerProvider);
    // A unit Health can't give yet (before its permission sheet) falls
    // back to the phone's region; no Health days just starts from the
    // default.
    final ready = !days.isLoading && !unit.isLoading;
    final scale = logWeightScale(
      unit.value ??
          weightUnitForRegion(
            View.of(context).platformDispatcher.locale.countryCode,
          ),
    );
    final latestKg = latestWeightKg(days.value?.values ?? const []);
    final startKg = latestKg ?? logWeightDefaultKg;
    // With no reading to start from, the ruler's start is a placeholder, not
    // the person's weight: Save waits until they've moved it, so a quick tap
    // can't write a made-up weight to Health.
    final canSave =
        ready && !saving.isLoading && (latestKg != null || _picked != null);
    final value = (_picked ?? startKg * scale.perKg).clamp(
      scale.min,
      scale.max,
    );

    return Scaffold(
      headers: [
        AppBar(
          title: const Text('Log weight'),
          leading: [
            Semantics(
              label: 'Close',
              button: true,
              child: IconButton.ghost(
                key: const Key('logWeightClose'),
                icon: const Icon(LucideIcons.x),
                onPressed: widget.onClosed,
              ),
            ),
          ],
        ),
      ],
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              SteadyLoading(
                loading: !ready,
                label: 'Loading your weight',
                skeleton: const SteadySkeleton.box(height: 160),
                child: ready
                    ? SteadyRulerPicker(
                        key: const Key('logWeightRuler'),
                        value: value,
                        min: scale.min,
                        max: scale.max,
                        unit: scale.label,
                        label: 'Weight',
                        onChanged: (v) => setState(() => _picked = v),
                      )
                    : null,
              ),
              const SizedBox(height: 16),
              Text(
                latestKg == null && _picked == null
                    ? 'Slide the ruler to your weight. It’s saved to Apple '
                          'Health.'
                    : 'Saved to Apple Health, where Steady reads your weight '
                          'from.',
                key: const Key('logWeightHint'),
                textAlign: TextAlign.center,
                style: _captionStyle(context),
              ),
              const Spacer(),
              if (saving case AsyncError(:final error))
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _errorText(error),
                    key: const Key('logWeightError'),
                    textAlign: TextAlign.center,
                    style: context.steadyType.body,
                  ),
                ),
              SteadyLoading(
                loading: saving.isLoading,
                label: 'Saving your weight',
                child: SizedBox(
                  height: 52,
                  child: PrimaryButton(
                    key: const Key('logWeightSave'),
                    onPressed: canSave
                        ? () => unawaited(_save(value / scale.perKg))
                        : null,
                    child: const Center(child: Text('Save to Apple Health')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _errorText(Object error) => switch (error) {
    HealthWriteDeniedFailure() =>
      "Steady isn't allowed to save weight to Apple Health. To allow it, "
          'open Settings → Health → Data Access & Devices → Steady and turn '
          'on Weight.',
    Failure(:final message) => 'Something went wrong: $message',
    _ => 'Something went wrong',
  };

  static TextStyle _captionStyle(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: context.steadyColors.textMuted,
  );
}
