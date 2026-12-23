import 'package:analytics/analytics.dart';
import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/src/providers.dart';
import 'package:checkin_presentation/src/retry_unless_failure.dart';
import 'package:failures/failures.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'week_promise_controller.g.dart';

/// This week's promise, and the week before's for "keep the same".
typedef WeekPromises = ({WeekPromise? current, WeekPromise? previous});

/// The promise of the week starting [weekStart], for screens that only need
/// to word a check-in: `null` for none, while it's read, when it can't be
/// read, and where there are no promises ([promiseSupportAvailableProvider]).
@riverpod
WeekPromise? weekPromise(Ref ref, DateTime weekStart) =>
    ref.watch(promiseSupportAvailableProvider)
    ? ref.watch(weekPromiseControllerProvider(weekStart)).value?.current
    : null;

/// The promise for the week starting [weekStart] (a Friday, local midnight).
@Riverpod(retry: retryUnlessFailure)
class WeekPromiseController extends _$WeekPromiseController {
  @override
  Future<WeekPromises> build(DateTime weekStart) async {
    final repository = ref.watch(promiseRepositoryProvider);
    Future<WeekPromise?> read(DateTime week) async =>
        switch (await repository.promiseFor(week)) {
          Ok(:final value) => value,
          Err(:final failure) => throw failure,
        };
    final previousStart = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day - DateTime.daysPerWeek,
    );
    return (
      current: await read(weekStart),
      previous: await read(previousStart),
    );
  }

  /// Domain event: WeekPromiseMade (also a promise edited).
  ///
  /// Returns whether it was saved. Blank text is ignored.
  Future<bool> makeWeekPromise(String text) async {
    final trimmed = text.trim();
    final current = state.value;
    if (!ref.mounted || state.isLoading || current == null) return false;
    if (trimmed.isEmpty) return false;
    final analytics = ref.read(analyticsProvider);
    final changed = ref.read(promisesChangedProvider);
    final promise = WeekPromise(
      weekStart: weekStart,
      text: trimmed.length > weekPromiseMaxLength
          ? trimmed.substring(0, weekPromiseMaxLength)
          : trimmed,
    );
    state = const AsyncLoading();
    final saved = await ref.read(promiseRepositoryProvider).save(promise);
    if (saved is Ok) {
      analytics.record(
        AnalyticsEvent.promiseSaved(
          how: switch (current) {
            (current: _?, previous: _) => PromiseSave.edited,
            (current: _, previous: null) => PromiseSave.made,
            (current: _, :final previous?) =>
              previous.text == promise.text
                  ? PromiseSave.kept
                  : PromiseSave.fresh,
          },
        ),
      );
      changed();
    }
    if (!ref.mounted) return saved is Ok;
    switch (saved) {
      case Ok():
        state = AsyncData((current: promise, previous: current.previous));
        return true;
      case Err(:final failure):
        state = AsyncError(failure, StackTrace.current);
        return false;
    }
  }
}
