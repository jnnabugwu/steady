import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_domain/testing.dart';
import 'package:coach_domain/coach_domain.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:data_export_domain/data_export_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';

/// Answers `getRange` with [rangeResult] and records each call's bounds.
class _FakeDailyMetricRepository implements DailyMetricRepository {
  _FakeDailyMetricRepository(this.rangeResult);

  final Result<List<DailyMetric>> rangeResult;
  final List<(DateTime, DateTime)> rangeCalls = [];

  @override
  ResultFuture<List<DailyMetric>> getRange(DateTime start, DateTime end) async {
    rangeCalls.add((start, end));
    return rangeResult;
  }

  @override
  ResultFuture<DailyMetric?> getByDate(DateTime date) =>
      throw UnimplementedError();

  @override
  ResultFuture<DailyMetric> upsert(
    DateTime date, {
    int? caloriesEaten,
    int? caloriesBurnedActive,
    int? caloriesBurnedBasal,
    int? steps,
    LoggingStatus? loggingStatus,
  }) => throw UnimplementedError();

  @override
  ResultFuture<Unit> clearFields(DateTime date, Set<DailyMetricField> fields) =>
      throw UnimplementedError();

  @override
  ResultFuture<Unit> delete(DateTime date) => throw UnimplementedError();
}

/// Answers `listSessions` with [listResult] and counts calls.
class _FakeCoachRepository implements CoachRepository {
  _FakeCoachRepository(this.listResult);

  final Result<List<CoachSession>> listResult;
  int listCalls = 0;

  @override
  ResultFuture<List<CoachSession>> listSessions() async {
    listCalls++;
    return listResult;
  }

  @override
  ResultFuture<CoachSession?> getSession(String id) =>
      throw UnimplementedError();

  @override
  ResultFuture<Unit> saveSession(CoachSession session) =>
      throw UnimplementedError();

  @override
  ResultFuture<Unit> deleteAll() => throw UnimplementedError();
}

void main() {
  final exportedAt = DateTime(2026, 10, 22, 9, 30);

  test('reads the all-time range and bundles every row', () async {
    final rows = [
      DailyMetric(date: DateTime(2026, 10, 19), steps: 1),
      DailyMetric(date: DateTime(2026, 10, 20), caloriesEaten: 0),
    ];
    final repository = _FakeDailyMetricRepository(Ok(rows));

    final result = await readExportBundle(repository, exportedAt: exportedAt);

    expect(repository.rangeCalls, [(exportRangeStart, exportRangeEnd)]);
    final bundle = (result as Ok<ExportBundle>).value;
    expect(bundle.exportedAt, exportedAt);
    expect(bundle.dailyMetrics, rows);
  });

  test('the range covers the past and any future-dated row', () {
    expect(exportRangeStart.isBefore(DateTime(2000)), isTrue);
    expect(
      exportRangeEnd.isAfter(DateTime.now().add(const Duration(days: 3650))),
      isTrue,
    );
  });

  group("the range is pinned to DateTime's representable limit", () {
    // 100,000,000 days either side of the epoch, in milliseconds.
    const limitMs = 8640000000000000;
    // Longest a local day can be (DST), so "within a day" holds in any zone.
    final longestDayMs = const Duration(hours: 25).inMilliseconds;

    bool isLocalMidnight(DateTime d) =>
        !d.isUtc &&
        d.hour == 0 &&
        d.minute == 0 &&
        d.second == 0 &&
        d.millisecond == 0 &&
        d.microsecond == 0;

    test('start is the earliest representable local midnight', () {
      final start = exportRangeStart;
      expect(isLocalMidnight(start), isTrue);
      expect(start.year, -271821);
      expect(start.millisecondsSinceEpoch, greaterThanOrEqualTo(-limitMs));
      // The previous midnight would be past the limit.
      expect(start.millisecondsSinceEpoch - longestDayMs, lessThan(-limitMs));
    });

    test('end is the latest representable local midnight', () {
      final end = exportRangeEnd;
      expect(isLocalMidnight(end), isTrue);
      expect(end.year, 275760);
      expect(end.millisecondsSinceEpoch, lessThanOrEqualTo(limitMs));
      // The next midnight would be past the limit.
      expect(end.millisecondsSinceEpoch + longestDayMs, greaterThan(limitMs));
    });

    test('both bounds survive the DateTime(y, m, d) normalization a '
        'repository applies to them', () {
      for (final bound in [exportRangeStart, exportRangeEnd]) {
        expect(DateTime(bound.year, bound.month, bound.day), bound);
      }
    });

    test('rows before 1970 and after 9999 are inside the range', () {
      for (final date in [
        DateTime(-5000, 6, 15),
        DateTime(1),
        DateTime(1969, 12, 31),
        DateTime(10000),
        DateTime(275000),
      ]) {
        expect(date.isBefore(exportRangeStart), isFalse, reason: '$date');
        expect(date.isAfter(exportRangeEnd), isFalse, reason: '$date');
      }
    });
  });

  test('an Err passes its Failure through, with no bundle', () async {
    const failure = PlatformChannelFailure('store unavailable');
    final repository = _FakeDailyMetricRepository(const Err(failure));

    final result = await readExportBundle(repository, exportedAt: exportedAt);

    expect(result, isA<Err<ExportBundle>>());
    expect((result as Err<ExportBundle>).failure, same(failure));
  });

  group('coach sessions', () {
    final sessions = [
      CoachSession(
        id: 'a',
        kind: CoachSessionKind.weekly,
        startedAt: DateTime(2026, 10, 23, 19),
        summary: 'Calm week.',
      ),
    ];

    test(
      'without a coach repository (the Mac), coachSessions is null',
      () async {
        final result = await readExportBundle(
          _FakeDailyMetricRepository(const Ok([])),
          exportedAt: exportedAt,
        );
        final bundle = (result as Ok<ExportBundle>).value;
        expect(bundle.coachSessions, isNull);
        expect(bundle.coachHistoryUnreadable, isFalse);
      },
    );

    test('with one (the iPhone), every session is bundled', () async {
      final coach = _FakeCoachRepository(Ok(sessions));
      final result = await readExportBundle(
        _FakeDailyMetricRepository(const Ok([])),
        exportedAt: exportedAt,
        coachRepository: coach,
      );
      final bundle = (result as Ok<ExportBundle>).value;
      expect(bundle.coachSessions, sessions);
      expect(bundle.coachHistoryUnreadable, isFalse);
      expect(coach.listCalls, 1);
    });

    test('with one and no sessions, coachSessions is empty', () async {
      final result = await readExportBundle(
        _FakeDailyMetricRepository(const Ok([])),
        exportedAt: exportedAt,
        coachRepository: _FakeCoachRepository(const Ok([])),
      );
      final bundle = (result as Ok<ExportBundle>).value;
      expect(bundle.coachSessions, isEmpty);
      expect(bundle.coachHistoryUnreadable, isFalse);
    });

    for (final (failure, leftOut) in const <(Failure, CoachHistoryLeftOut)>[
      (
        CoachHistoryUnreadableFailure('corrupt'),
        CoachHistoryLeftOut.unreadable,
      ),
      (CoachHistoryStorageFailure('locked'), CoachHistoryLeftOut.readFailed),
    ]) {
      test('a coach Err (${failure.runtimeType}) leaves the coach out as '
          '${leftOut.name} but keeps every daily row', () async {
        final rows = [DailyMetric(date: DateTime(2026, 10, 19), steps: 1)];
        final result = await readExportBundle(
          _FakeDailyMetricRepository(Ok(rows)),
          exportedAt: exportedAt,
          coachRepository: _FakeCoachRepository(Err(failure)),
        );
        final bundle = (result as Ok<ExportBundle>).value;
        expect(bundle.dailyMetrics, rows);
        expect(bundle.coachSessions, isNull);
        expect(bundle.coachHistoryUnreadable, isTrue);
        expect(bundle.coachHistoryFailure, same(failure));
        expect(bundle.coachHistoryLeftOut, leftOut);
      });
    }

    test('a daily-metrics Err fails first; the coach store is not '
        'read', () async {
      final coach = _FakeCoachRepository(Ok(sessions));
      final result = await readExportBundle(
        _FakeDailyMetricRepository(const Err(UnknownFailure('down'))),
        exportedAt: exportedAt,
        coachRepository: coach,
      );
      expect(result, isA<Err<ExportBundle>>());
      expect(coach.listCalls, 0);
    });
  });

  group('weekly promises (#401)', () {
    Future<Result<ExportBundle>> read([PromiseRepository? promises]) =>
        readExportBundle(
          _FakeDailyMetricRepository(const Ok([])),
          exportedAt: exportedAt,
          promiseRepository: promises,
        );
    final promise = WeekPromise(
      weekStart: DateTime(2026, 12, 18),
      text: 'Walk',
    );

    test('are bundled where there are any to read', () async {
      final with_ = await read(InMemoryPromiseRepository([promise]));
      expect((with_ as Ok<ExportBundle>).value.promises, [promise]);
      expect((await read() as Ok<ExportBundle>).value.promises, isNull);
    });

    test('an Err fails the export: never partial', () async {
      const failure = PromiseStorageFailure('locked');
      final result = await read(
        InMemoryPromiseRepository()..failWith = failure,
      );
      expect((result as Err<ExportBundle>).failure, failure);
    });
  });

  group('meals (#371)', () {
    test('without a meal repository (the Mac), meals is null', () async {
      final result = await readExportBundle(
        _FakeDailyMetricRepository(const Ok([])),
        exportedAt: exportedAt,
      );
      expect((result as Ok<ExportBundle>).value.meals, isNull);
    });

    test('with one (the iPhone), every meal is bundled', () async {
      final repo = InMemoryMealRepository();
      await repo.addMeal(
        name: 'Bowl',
        items: const [FoodItemDraft(name: 'Rice', kcal: 200)],
      );
      final result = await readExportBundle(
        _FakeDailyMetricRepository(const Ok([])),
        exportedAt: exportedAt,
        mealRepository: repo,
      );
      expect((result as Ok<ExportBundle>).value.meals!.single.name, 'Bowl');
    });

    test('a meal Err fails the export: never partial', () async {
      const failure = MealStorageFailure('locked');
      final repo = InMemoryMealRepository()..failure = failure;
      final result = await readExportBundle(
        _FakeDailyMetricRepository(const Ok([])),
        exportedAt: exportedAt,
        mealRepository: repo,
      );
      expect((result as Err<ExportBundle>).failure, failure);
    });
  });

  group('saved foods (#237)', () {
    final foods = [
      SavedFood(id: 'x', name: 'Toast', kcal: 120, savedAt: DateTime.utc(2026)),
    ];

    test(
      'without a saved-food repository (the Mac), savedFoods is null',
      () async {
        final result = await readExportBundle(
          _FakeDailyMetricRepository(const Ok([])),
          exportedAt: exportedAt,
        );
        expect((result as Ok<ExportBundle>).value.savedFoods, isNull);
      },
    );

    test('with one (the iPhone), every saved food is bundled', () async {
      final saved = InMemorySavedFoodRepository(initial: foods);
      final result = await readExportBundle(
        _FakeDailyMetricRepository(const Ok([])),
        exportedAt: exportedAt,
        savedFoodRepository: saved,
      );
      expect((result as Ok<ExportBundle>).value.savedFoods, foods);
    });

    test('a saved-food Err fails the export: never partial', () async {
      const failure = SavedFoodStorageFailure('locked');
      final saved = InMemorySavedFoodRepository()..failure = failure;
      final result = await readExportBundle(
        _FakeDailyMetricRepository(
          Ok([DailyMetric(date: DateTime(2026, 12), steps: 1)]),
        ),
        exportedAt: exportedAt,
        savedFoodRepository: saved,
      );
      expect((result as Err<ExportBundle>).failure, same(failure));
    });
  });
}
