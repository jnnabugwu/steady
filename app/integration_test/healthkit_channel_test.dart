// WARNING, on a physical iPhone: pass `--no-uninstall`. `flutter test`
// uninstalls the app after the run by default, which deletes everything
// Steady keeps only on the phone (craving check-ins, coach history,
// onboarding answers, the coach consent, the reminder setting). A simulator
// is safe either way.

import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:integration_test/integration_test.dart';

/// The real `steady/healthkit` channel (`ios/Runner/HealthKitChannel.swift`)
/// on an iOS simulator or device. iOS only: there's no macOS handler.
///
/// Needs no Health permission and never shows the permission sheet, which
/// an integration test can't tap through. On a fresh install it checks the
/// channel is registered and answers in the documented shapes; if the
/// sheet was already answered on this device, it also checks `dailyTotals`
/// returns one row per local day.
///
/// Writing food (#199): on any device it checks that nothing is written
/// without permission and that the native side re-checks every value. The
/// round trip (write, read back, edit, delete) needs write access, which
/// only the permission sheet grants; pass
/// `--dart-define=HEALTHKIT_ASK_FOOD_WRITE=true` to have the test show the
/// sheet, then tap "Turn On All" and "Allow" by hand. Without it, the round
/// trip runs only if access was already granted on this device. It writes
/// two entries dated now and deletes them again; nothing else is touched.
///
/// Reading workouts (#290) is a **device check with real Watch workouts**,
/// not run yet: on a physical iPhone paired with an Apple Watch that has
/// recorded workouts (ideally a few types, one with no energy, one from
/// another app), pass `--dart-define=HEALTHKIT_ASK_WORKOUTS=true`, tap
/// "Turn On All" and "Allow" by hand, then read the printed types and
/// compare them with the Health app's Workouts list. A simulator only proves
/// the channel answers a list: it has no real workouts.
///
/// `flutter test integration_test/healthkit_channel_test.dart -d <simulator id>`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final repository = MethodChannelHealthKitRepository();
  final today = DateTime.now();
  final start = DateTime(today.year, today.month, today.day - 6);

  testWidgets(
    'answers isAvailable, authorizationStatus and dailyTotals',
    skip: !Platform.isIOS,
    (_) async {
      final available = await repository.isAvailable();
      expect(available, isA<Ok<bool>>());
      expect((available as Ok<bool>).value, isTrue);

      final status = await repository.authorizationStatus();
      expect(status, isA<Ok<HealthAuthorizationStatus>>());

      final totals = await repository.dailyTotals(start, today);
      final value = (status as Ok<HealthAuthorizationStatus>).value;
      debugPrint('steady/healthkit authorizationStatus: $value');
      switch (value) {
        case HealthAuthorizationStatus.notDetermined:
          // Before the sheet, HealthKit refuses the query.
          expect(totals, isA<Err<List<HealthDayTotals>>>());
          final failure = (totals as Err<List<HealthDayTotals>>).failure;
          expect(failure, isA<PlatformChannelFailure>());
          expect(
            (failure as PlatformChannelFailure).code,
            HealthKitChannel.authorizationNotDeterminedCode,
          );
        case HealthAuthorizationStatus.requested:
          expect(totals, isA<Ok<List<HealthDayTotals>>>());
          final days = (totals as Ok<List<HealthDayTotals>>).value;
          expect(days.map((d) => d.date), [
            for (var i = 0; i < 7; i++)
              DateTime(start.year, start.month, start.day + i),
          ]);
        case HealthAuthorizationStatus.unavailable:
          fail('isAvailable was true');
      }
    },
  );

  group('food (#199)', () {
    const askForWriteAccess = bool.fromEnvironment('HEALTHKIT_ASK_FOOD_WRITE');
    T okValue<T>(Result<T> result) => switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => fail('Expected Ok, got $failure'),
    };
    final stamp = DateTime.now().microsecondsSinceEpoch;
    HealthFoodEntry latteAt(DateTime at) => HealthFoodEntry(
      entryId: 'it-latte-$stamp',
      mealId: 'it-meal-$stamp',
      kcal: 190,
      at: at,
      name: 'Latte',
      amount: '12 oz',
      proteinGrams: 10,
      carbsGrams: 15,
      fatGrams: 7.5,
      estimated: true,
    );
    HealthFoodEntry bananaAt(DateTime at) => HealthFoodEntry(
      entryId: 'it-banana-$stamp',
      mealId: 'it-meal-$stamp',
      kcal: 105,
      at: at,
    );

    testWidgets(
      'without write access, a save is refused and nothing is written',
      skip: !Platform.isIOS,
      (_) async {
        final status = okValue(await repository.foodWriteStatus());
        debugPrint('steady/healthkit foodWriteStatus: $status');
        if (status == HealthWriteStatus.allowed) {
          markTestSkipped('Food write access is already granted here');
          return;
        }
        final now = DateTime.now();
        final saved = await repository.saveFoodEntries([latteAt(now)]);
        expect(saved, isA<Err<Unit>>());
        expect((saved as Err<Unit>).failure, isA<HealthWriteDeniedFailure>());
        final entries = await repository.steadyFoodEntries(now);
        if (entries case Ok(:final value)) {
          expect(
            value.where((e) => e.entryId == latteAt(now).entryId),
            isEmpty,
          );
        }
        // Answers a bool (false before food was ever asked about), never
        // an error, without write access.
        expect(await repository.hasSteadyFoodEntries(), isA<Ok<bool>>());
      },
    );

    testWidgets(
      'the native side rejects out-of-range values itself',
      skip: !Platform.isIOS,
      (_) async {
        const channel = MethodChannel(HealthKitChannel.name);
        final now = DateTime.now();
        Map<String, Object?> entry({
          int kcal = 190,
          double? proteinG,
          DateTime? at,
        }) => {
          'entryId': 'it-invalid-$stamp',
          'mealId': 'it-meal-$stamp',
          'kcal': kcal,
          'at': (at ?? now).millisecondsSinceEpoch,
          'proteinG': proteinG,
          'estimated': false,
        };
        for (final bad in [
          entry(kcal: 0),
          entry(kcal: 5001),
          entry(proteinG: 1001),
          entry(at: now.add(const Duration(hours: 1))),
          entry(at: now.subtract(const Duration(days: 3))),
        ]) {
          await expectLater(
            channel.invokeMethod<void>(HealthKitChannel.saveFoodEntriesMethod, {
              'entries': [bad],
            }),
            throwsA(
              isA<PlatformException>().having(
                (e) => e.code,
                'code',
                'invalidArguments',
              ),
            ),
          );
        }
      },
    );

    testWidgets(
      'write, read back, edit and delete, all four types',
      skip: !Platform.isIOS,
      (_) async {
        var status = okValue(await repository.foodWriteStatus());
        // Asks for anything but allowed: iOS 27 can answer `denied` before
        // the sheet was ever shown.
        if (status != HealthWriteStatus.allowed &&
            status != HealthWriteStatus.unavailable &&
            askForWriteAccess) {
          okValue(await repository.requestFoodWriteAccess());
          status = okValue(await repository.foodWriteStatus());
        }
        if (status != HealthWriteStatus.allowed) {
          markTestSkipped(
            'Food write access is $status: run with '
            '--dart-define=HEALTHKIT_ASK_FOOD_WRITE=true and allow all four',
          );
          return;
        }
        // `allowed` covers dietary energy only, and the channel can't say
        // which macros are allowed: this expects all four, as "Turn On All"
        // grants. A macro turned off in Health fails the protein checks
        // below; turn it back on rather than reading that as a bug.
        final now = DateTime.now();
        // Whole milliseconds, as the wire carries them.
        final at = DateTime.fromMillisecondsSinceEpoch(
          now.millisecondsSinceEpoch - 60000,
        );
        final latte = latteAt(at);
        final banana = bananaAt(at);
        final day = DateTime(at.year, at.month, at.day);

        Future<HealthDayTotals> totals() async =>
            okValue(await repository.dailyTotals(day, day)).single;
        Future<List<HealthFoodEntry>> mine() async => [
          for (final e in okValue(await repository.steadyFoodEntries(day)))
            if (e.mealId == latte.mealId) e,
        ];

        final before = await totals();
        // Deletes them even if a check below fails, so no test food stays
        // in Health. Ids with nothing in Health are ignored.
        addTearDown(
          () => repository.deleteFoodEntries({latte.entryId, banana.entryId}),
        );
        okValue(await repository.saveFoodEntries([latte, banana]));
        final readBack = await mine();
        // `allowed` covers dietary energy only: a macro turned off on the
        // sheet is left out of the save, by design. This test needs all
        // four, so it cleans up and skips rather than fail.
        final savedLatte = readBack
            .where((e) => e.entryId == latte.entryId)
            .singleOrNull;
        if (savedLatte != null &&
            (savedLatte.proteinGrams == null ||
                savedLatte.carbsGrams == null ||
                savedLatte.fatGrams == null)) {
          okValue(
            await repository.deleteFoodEntries({latte.entryId, banana.entryId}),
          );
          markTestSkipped(
            'Writing a food macro is off: turn on protein, carbs and fat '
            'for Steady in Health, then run again',
          );
          return;
        }
        expect(readBack, unorderedEquals([latte, banana]));
        // The range read (the + sheet's recent foods, #237) finds the same
        // entries over a month ending today.
        expect([
          for (final e in okValue(
            await repository.steadyFoodEntriesBetween(
              DateTime(day.year, day.month, day.day - 29),
              day,
            ),
          ))
            if (e.mealId == latte.mealId) e,
        ], unorderedEquals([latte, banana]));
        // What Today's food-logging announcement reads (#235).
        expect(okValue(await repository.hasSteadyFoodEntries()), isTrue);
        final after = await totals();
        expect(
          after.caloriesEatenSteady,
          (before.caloriesEatenSteady ?? 0) + 295,
        );
        expect(
          after.proteinGramsSteady,
          closeTo((before.proteinGramsSteady ?? 0) + 10, 0.001),
        );
        // Steady's own samples never count as another app's.
        expect(after.caloriesEatenOther, before.caloriesEatenOther);

        // An edit: same id, new numbers, no protein. The old samples go,
        // the protein one included.
        final edited = latte.copyWith(kcal: 210, proteinGrams: null);
        okValue(await repository.saveFoodEntries([edited]));
        expect(await mine(), unorderedEquals([edited, banana]));
        expect(
          (await totals()).caloriesEatenSteady,
          (before.caloriesEatenSteady ?? 0) + 315,
        );

        okValue(
          await repository.deleteFoodEntries({latte.entryId, banana.entryId}),
        );
        expect(await mine(), isEmpty);
        final cleared = await totals();
        expect(cleared.caloriesEatenSteady, before.caloriesEatenSteady);
        expect(cleared.proteinGramsSteady, before.proteinGramsSteady);
      },
    );
  });

  group('workouts (#290)', () {
    const askWorkouts = bool.fromEnvironment('HEALTHKIT_ASK_WORKOUTS');

    testWidgets(
      'the channel answers a list of workouts in the documented shape',
      skip: !Platform.isIOS,
      (_) async {
        if (askWorkouts) {
          expect(await repository.requestWorkoutAccess(), isA<Ok<Unit>>());
        }
        final since = DateTime.now().subtract(const Duration(days: 90));
        final result = await repository.workoutsBetween(since, DateTime.now());
        // Without access (or without workouts) this is an empty Ok, never an
        // error: HealthKit doesn't say which.
        expect(result, isA<Ok<List<HealthWorkout>>>());
        final workouts = (result as Ok<List<HealthWorkout>>).value;
        for (final w in workouts) {
          expect(w.activityType, isNotEmpty);
          expect(w.durationSeconds, greaterThanOrEqualTo(0));
          debugPrint(
            'workout ${w.activityType} ${w.start} ${w.duration} '
            'kcal=${w.activeKcal} source=${w.sourceName}',
          );
        }
        final types = await repository.recordedWorkoutTypes(since: since);
        expect(types, isA<Ok<List<RecordedWorkoutType>>>());
        final recorded = (types as Ok<List<RecordedWorkoutType>>).value;
        debugPrint('recordedWorkoutTypes: $recorded');
      },
    );
  });
}
