import 'dart:io';

import 'package:account_domain/account_domain.dart';
import 'package:account_presentation/account_presentation.dart';
import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:coach_presentation/coach_presentation.dart'
    show coachConsentGivenProvider;
import 'package:daily_metrics_data/daily_metrics_data.dart';
import 'package:daily_metrics_data/testing/fake_daily_metrics_store.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:data_export_domain/data_export_domain.dart';
import 'package:data_export_presentation/data_export_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:metrics_domain/metrics_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:onboarding_data/onboarding_data.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:pdf_import_domain/pdf_import_domain.dart';
import 'package:pdf_import_presentation/pdf_import_presentation.dart';
import 'package:speech_data/speech_data.dart';
import 'package:steady/onboarding.dart';
import 'package:steady/providers.dart';
import 'package:subscription_data/subscription_data.dart';
import 'package:subscription_domain/subscription_domain.dart';
import 'package:subscription_presentation/subscription_presentation.dart';
import 'package:workouts_data/workouts_data.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

/// Guards the DI wiring in `lib/providers.dart`, built from the **real**
/// [appProviderOverrides] list rather than hand-picked fakes, so a broken
/// override fails here even when every feature's own unit tests pass.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer.test(overrides: appProviderOverrides);
  });

  test('every repository interface resolves', () {
    // Reading a feature-declared provider that isn't overridden throws, so
    // each read below also proves the override list binds it.
    expect(
      container.read(dailyMetricRepositoryProvider),
      isA<DailyMetricRepository>(),
    );
    expect(container.read(checkInRepositoryProvider), isA<CheckInRepository>());
    expect(container.read(metricsRepositoryProvider), isA<MetricsRepository>());
    expect(
      container.read(pdfImportRepositoryProvider),
      isA<PdfImportRepository>(),
    );
  });

  test("the history's live Health read is the app's one Health source, "
      'bound on iOS only', () {
    final health = InMemoryHealthKitRepository();
    final ios = ProviderContainer.test(
      overrides: [
        // The iOS list binds the real channel; swap only that for a fake.
        ...appProviderOverridesFor(isIOS: false),
        healthKitRepositoryProvider.overrideWithValue(health),
      ],
    );
    expect(ios.read(metricsHealthKitRepositoryProvider), same(health));
    expect(
      ProviderContainer.test(overrides: appProviderOverridesFor(isIOS: true))
          .read(metricsHealthKitRepositoryProvider),
      isA<MethodChannelHealthKitRepository>(),
    );
    expect(container.read(metricsHealthKitRepositoryProvider), isNull);
  });

  test('speech-to-text is the steady/speech channel on iOS only (#201)', () {
    expect(
      ProviderContainer.test(overrides: appProviderOverridesFor(isIOS: true))
          .read(speechRecognizerProvider),
      isA<MethodChannelSpeechRecognizer>(),
    );
    expect(
      ProviderContainer.test(overrides: appProviderOverridesFor(isIOS: false))
          .read(speechRecognizerProvider),
      isNull,
    );
  });

  test("describing a meal uses the app's one recognizer (#202)", () {
    final ios = ProviderContainer.test(
      overrides: appProviderOverridesFor(isIOS: true),
    );
    expect(
      ios.read(foodSpeechRecognizerProvider),
      same(ios.read(speechRecognizerProvider)),
    );
    expect(
      ProviderContainer.test(overrides: appProviderOverridesFor(isIOS: false))
          .read(foodSpeechRecognizerProvider),
      isNull,
    );
  });

  test('checkin and daily_metrics share the same underlying store', () async {
    final date = DateTime(2026, 8, 24);
    await container
        .read(checkInRepositoryProvider)
        .logCheckIn(date, CheckInStatus.logged);

    final result = await container
        .read(dailyMetricRepositoryProvider)
        .getByDate(date);
    final row = (result as Ok<DailyMetric?>).value;

    expect(row?.loggingStatus, LoggingStatus.logged);
  });

  test(
    'pdf_import and daily_metrics share the same underlying store',
    () async {
      final date = DateTime(2026, 8, 24);
      final commit = await container
          .read(pdfImportRepositoryProvider)
          .commitDailyTotals([
            ParsedDay(date: date, caloriesEaten: 1850, foodEntries: const []),
          ]);
      expect(commit, isA<Ok<Unit>>());

      final result = await container
          .read(dailyMetricRepositoryProvider)
          .getByDate(date);
      final row = (result as Ok<DailyMetric?>).value;

      expect(row?.caloriesEaten, 1850);
    },
  );

  test('metrics reads what the other features wrote, merged per day', () async {
    final date = DateTime(2026, 8, 24);
    await container
        .read(checkInRepositoryProvider)
        .logCheckIn(date, CheckInStatus.partial);
    await container.read(pdfImportRepositoryProvider).commitDailyTotals([
      ParsedDay(date: date, caloriesEaten: 1850, foodEntries: const []),
    ]);

    final result = await container
        .read(metricsRepositoryProvider)
        .getRange(date, date);
    final rows = (result as Ok<List<DailyMetric>>).value;

    expect(rows, hasLength(1));
    expect(rows.single.loggingStatus, LoggingStatus.partial);
    expect(rows.single.caloriesEaten, 1850);
  });

  test('data_export reads what checkin and pdf_import wrote, from the same '
      'store', () async {
    // The real override list; only the share sheet and the clock are
    // faked, so the export never reaches the share_plus plugin.
    final shared = <ExportFile>[];
    final exporting = ProviderContainer.test(
      overrides: [
        ...appProviderOverrides,
        exportFileSharerProvider.overrideWithValue((
          file, {
          sharePositionOrigin,
        }) async {
          shared.add(file);
          return const Ok(ExportShareOutcome.shared);
        }),
        exportClockProvider.overrideWithValue(() => DateTime(2026, 10, 22)),
      ],
    );
    final date = DateTime(2026, 8, 24);
    await exporting
        .read(checkInRepositoryProvider)
        .logCheckIn(date, CheckInStatus.partial);
    await exporting.read(pdfImportRepositoryProvider).commitDailyTotals([
      ParsedDay(date: date, caloriesEaten: 1850, foodEntries: const []),
    ]);

    // The export's repository is the shared store itself, not a copy.
    expect(
      exporting.read(exportDailyMetricRepositoryProvider),
      same(exporting.read(dailyMetricRepositoryProvider)),
    );

    exporting.listen(dataExportControllerProvider, (_, _) {});
    await exporting
        .read(dataExportControllerProvider.notifier)
        .exportData(ExportFormat.csv);

    expect(shared.single.fileName, 'steady-export-2026-10-22.csv');
    expect(
      shared.single.contents.split('\r\n')[1],
      '2026-08-24,1850,,,,partial',
    );
  });

  test('data_export reads rows dated anywhere a DateTime can hold, from the '
      'real store', () async {
    final store = container.read(dailyMetricRepositoryProvider);
    final dates = [
      exportRangeStart,
      DateTime(-5, 6, 7),
      DateTime(1969, 12, 31),
      DateTime(2026, 8, 24),
      DateTime(10000),
      exportRangeEnd,
    ];
    for (final date in dates) {
      await store.upsert(date, steps: 1);
    }

    final result = await readExportBundle(
      store,
      exportedAt: DateTime(2026, 10, 22),
    );

    final bundle = (result as Ok<ExportBundle>).value;
    expect(bundle.dailyMetrics.map((m) => m.date), dates);
  });

  test('with the SwiftData store, imports survive into a fresh container '
      '(an app restart)', () async {
    // A Dart stand-in for the native plugin; its rows outlive containers.
    final native = FakeDailyMetricsStore()..install();
    addTearDown(native.uninstall);
    ProviderContainer launch() => ProviderContainer.test(
      overrides: [
        ...appProviderOverrides,
        dailyMetricStoreProvider.overrideWithValue(DailyMetricStore.swiftData),
      ],
    );

    final date = DateTime(2026, 8, 24);
    final first = launch();
    expect(
      first.read(dailyMetricRepositoryProvider),
      isA<SwiftDataDailyMetricRepository>(),
    );
    await first.read(pdfImportRepositoryProvider).commitDailyTotals([
      ParsedDay(date: date, caloriesEaten: 1850, foodEntries: const []),
    ]);
    await first
        .read(checkInRepositoryProvider)
        .logCheckIn(date, CheckInStatus.partial);

    final result = await launch()
        .read(metricsRepositoryProvider)
        .getRange(date, date);
    final rows = (result as Ok<List<DailyMetric>>).value;

    expect(rows.single.caloriesEaten, 1850);
    expect(rows.single.loggingStatus, LoggingStatus.partial);
  });

  test('by default the shared store is in memory (no native plugin)', () {
    expect(
      container.read(dailyMetricRepositoryProvider),
      isA<InMemoryDailyMetricRepository>(),
    );
  });

  test('with the SwiftData store, data_export reads it, including days '
      'written before an app restart', () async {
    // A Dart stand-in for the native plugin; its rows outlive containers.
    final native = FakeDailyMetricsStore()..install();
    addTearDown(native.uninstall);
    final shared = <ExportFile>[];
    ProviderContainer launch() => ProviderContainer.test(
      overrides: [
        ...appProviderOverrides,
        dailyMetricStoreProvider.overrideWithValue(DailyMetricStore.swiftData),
        exportFileSharerProvider.overrideWithValue((
          exported, {
          sharePositionOrigin,
        }) async {
          shared.add(exported);
          return const Ok(ExportShareOutcome.shared);
        }),
        exportClockProvider.overrideWithValue(() => DateTime(2026, 10, 22)),
      ],
    );

    final date = DateTime(2026, 8, 24);
    await launch().read(pdfImportRepositoryProvider).commitDailyTotals([
      ParsedDay(date: date, caloriesEaten: 1850, foodEntries: const []),
    ]);

    // A fresh container: the export can only see the day through the store.
    final exporting = launch();
    expect(
      exporting.read(exportDailyMetricRepositoryProvider),
      allOf(
        isA<SwiftDataDailyMetricRepository>(),
        same(exporting.read(dailyMetricRepositoryProvider)),
      ),
    );
    exporting.listen(dataExportControllerProvider, (_, _) {});
    await exporting
        .read(dataExportControllerProvider.notifier)
        .exportData(ExportFormat.csv);

    expect(shared.single.contents.split('\r\n')[1], '2026-08-24,1850,,,,');
  });

  test('the share card reads the week from the shared store', () async {
    final day = DateTime(2026, 8, 24);
    await container
        .read(checkInRepositoryProvider)
        .logCheckIn(day, CheckInStatus.partial);
    await container.read(pdfImportRepositoryProvider).commitDailyTotals([
      ParsedDay(date: day, caloriesEaten: 1850, foodEntries: const []),
    ]);

    final weekStart = weekCardStart(day);
    final sub = container.listen(
      weekCardControllerProvider(weekStart),
      (_, _) {},
    );
    addTearDown(sub.close);
    final week = await container.read(
      weekCardControllerProvider(weekStart).future,
    );

    final shown = week.days.singleWhere((d) => d.date == day);
    expect(shown.status, LoggingStatus.partial);
    expect(shown.caloriesEaten, 1850);
    expect(
      container.read(weekMetricsRepositoryProvider),
      same(container.read(metricsRepositoryProvider)),
    );
  });

  group('onboarding (#161)', () {
    late Directory support;

    setUp(() {
      // path_provider's application support directory, as a real temp
      // directory: the binding's own file lookup runs against it.
      support = Directory.systemTemp.createTempSync('steady_support');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async => call.method == 'getApplicationSupportDirectory'
                ? support.path
                : null,
          );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            null,
          );
      support.deleteSync(recursive: true);
    });

    test('iOS binds the device-only file store on onboarding.json, and '
        'still has one shared DailyMetricRepository', () async {
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(ios.read(onboardingSupportAvailableProvider), isTrue);
      final repository = ios.read(onboardingRepositoryProvider);
      expect(repository, isA<FileOnboardingRepository>());
      expect(ios.read(onboardingRepositoryProvider), same(repository));

      // No file: a first launch (and a 1.0 user's first launch after the
      // update), so the launch decision says show.
      expect(await shouldShowOnboardingAtLaunch(repository), isTrue);
      final file = File('${support.path}/onboarding.json');
      expect(file.existsSync(), isFalse);

      expect(await repository.markCompleted(), isA<Ok<OnboardingRecord>>());
      expect(file.existsSync(), isTrue);
      // A fresh launch reads the same file: done.
      final relaunch = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(
        await shouldShowOnboardingAtLaunch(
          relaunch.read(onboardingRepositoryProvider),
        ),
        isFalse,
      );

      // The shared-store invariant holds on the iOS list too.
      final store = ios.read(dailyMetricRepositoryProvider);
      expect(ios.read(exportDailyMetricRepositoryProvider), same(store));
      final date = DateTime(2026, 8, 24);
      await ios
          .read(checkInRepositoryProvider)
          .logCheckIn(date, CheckInStatus.logged);
      final row = (await store.getByDate(date) as Ok<DailyMetric?>).value;
      expect(row?.loggingStatus, LoggingStatus.logged);
    });

    test('iOS binds the device-only file store on workouts.json; elsewhere '
        'the workout week is unbound', () async {
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(ios.read(workoutsSupportAvailableProvider), isTrue);
      final repository = ios.read(workoutsRepositoryProvider);
      expect(repository, isA<FileWorkoutsRepository>());
      expect(ios.read(workoutsRepositoryProvider), same(repository));

      // No file: no plan, and reading writes nothing.
      final file = File('${support.path}/workouts.json');
      expect(await repository.read(), isA<Ok<WorkoutsData>>());
      expect(file.existsSync(), isFalse);

      const lift = PlanItem(id: 'lift', name: 'Lift', timesPerWeek: 3);
      await ios
          .read(workoutsControllerProvider.notifier)
          .savePlan(const WorkoutPlan(items: [lift]));
      expect(file.existsSync(), isTrue);
      // A fresh launch reads the same file.
      final relaunch = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      final data = await relaunch.read(workoutsControllerProvider.future);
      expect(data.plan.items, [lift]);

      // The plan and links screens read recorded types through the app's one
      // Health source (#292), never a second instance.
      expect(ios.read(workoutTypesReaderProvider), isNotNull);

      final other = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: false),
      );
      expect(other.read(workoutsSupportAvailableProvider), isFalse);
      expect(other.read(workoutTypesReaderProvider), isNull);
      expect(
        () => other.read(workoutsRepositoryProvider),
        throwsA(isA<ProviderException>()),
      );
    });

    test('a damaged onboarding.json counts as done', () async {
      File('${support.path}/onboarding.json').writeAsStringSync('{not json');
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      final repository = ios.read(onboardingRepositoryProvider);
      expect(
        await repository.read(),
        isA<Err<OnboardingRecord>>().having(
          (e) => e.failure,
          'failure',
          isA<OnboardingUnreadableFailure>(),
        ),
      );
      expect(await shouldShowOnboardingAtLaunch(repository), isFalse);
    });

    test('the Mac (and the default list here) binds no onboarding: not '
        'available, and the repository is never bound', () {
      for (final list in [
        appProviderOverridesFor(isIOS: false),
        appProviderOverrides,
      ]) {
        final mac = ProviderContainer.test(overrides: list);
        expect(mac.read(onboardingSupportAvailableProvider), isFalse);
        expect(
          () => mac.read(onboardingRepositoryProvider),
          throwsA(isA<ProviderException>()),
        );
      }
    });
  });

  group('food logging (#200)', () {
    late Directory support;
    late List<MethodCall> healthCalls;

    setUp(() {
      support = Directory.systemTemp.createTempSync('steady_support');
      healthCalls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => call.method == 'getApplicationSupportDirectory'
              ? support.path
              : null,
        )
        // The app's one Health source, at its channel: what reaches it is
        // what the iPhone would write.
        ..setMockMethodCallHandler(const MethodChannel(HealthKitChannel.name), (
          call,
        ) async {
          healthCalls.add(call);
          return null;
        });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        )
        ..setMockMethodCallHandler(
          const MethodChannel(HealthKitChannel.name),
          null,
        );
      support.deleteSync(recursive: true);
    });

    test("iOS binds the food log to Apple Health, through the app's one "
        'Health channel', () async {
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(ios.read(foodLogSupportAvailableProvider), isTrue);
      final log = ios.read(foodLogRepositoryProvider);
      expect(log, isA<HealthFoodLogRepository>());
      expect(ios.read(foodLogRepositoryProvider), same(log));

      expect(healthCalls, isEmpty, reason: 'nothing is written unasked');
      final saved = await log.saveMeal(const [
        FoodItemDraft(name: 'Toast', kcal: 120),
      ], eatenAt: DateTime.now());
      expect(saved, isA<Ok<List<FoodEntry>>>());
      expect(healthCalls.single.method, HealthKitChannel.saveFoodEntriesMethod);
    });

    test('iOS binds the pending estimates to the device-only '
        'pending_estimates.json, which a relaunch reads', () async {
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      final store = ios.read(pendingEstimateRepositoryProvider);
      expect(store, isA<FilePendingEstimateRepository>());
      expect(ios.read(pendingEstimateRepositoryProvider), same(store));

      final file = File('${support.path}/pending_estimates.json');
      expect(file.existsSync(), isFalse);
      final started = await store.start(
        kind: FoodEstimateKind.described,
        locale: 'en-US',
        text: 'two eggs',
      );
      final meal = (started as Ok<PendingEstimate>).value;
      expect(file.existsSync(), isTrue);

      final relaunch = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(
        await relaunch.read(pendingEstimateRepositoryProvider).pending(),
        isA<Ok<List<PendingEstimate>>>().having((r) => r.value, 'value', [
          meal,
        ]),
      );
    });

    test('iOS binds the hosted estimator, which sends nothing without '
        'consent', () async {
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      final estimator = ios.read(foodEstimatorProvider);
      expect(estimator, isA<HostedFoodEstimator>());
      expect(await ios.read(foodEstimateConsentGivenProvider.future), isFalse);
      expect(
        await estimator.estimate(
          const FoodEstimateRequest.described(
            requestId: '3f2b8c1e-7d4a-4c9b-9e21-5a6f0d8b7c43',
            text: 'toast',
            locale: 'en',
          ),
        ),
        isA<Err<FoodEstimate>>().having(
          (e) => e.failure,
          'failure',
          isA<FoodEstimateConsentNotGivenFailure>(),
        ),
      );
    });

    test('iOS binds the consent to the device-only '
        'food_estimate_consent.json, next to coach_consent.json, which a '
        'relaunch reads; the coach consent is a separate answer', () async {
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      final store = ios.read(foodEstimateConsentRepositoryProvider);
      expect(store, isA<FileFoodEstimateConsentRepository>());
      expect(ios.read(foodEstimateConsentRepositoryProvider), same(store));
      expect(await ios.read(foodEstimateConsentGivenProvider.future), isFalse);

      await ios
          .read(foodEstimateConsentGivenProvider.notifier)
          .giveFoodEstimateConsent();
      final file = File('${support.path}/food_estimate_consent.json');
      expect(
        file.readAsStringSync(),
        '{"version":${FoodEstimateConsent.currentVersion}}',
      );
      expect(File('${support.path}/coach_consent.json').existsSync(), isFalse);
      expect(await ios.read(coachConsentGivenProvider.future), isFalse);

      final relaunch = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(
        await relaunch.read(foodEstimateConsentGivenProvider.future),
        isTrue,
      );

      await relaunch
          .read(foodEstimateConsentGivenProvider.notifier)
          .withdrawFoodEstimateConsent();
      expect(file.existsSync(), isFalse);
    });

    test('the bound estimator follows the consent: refused while '
        'withdrawing, and from then on', () async {
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      final consent = ios.read(foodEstimateConsentGivenProvider.notifier);
      await ios.read(foodEstimateConsentGivenProvider.future);
      await consent.giveFoodEstimateConsent();
      final estimator = ios.read(foodEstimatorProvider);
      // Given: past the consent check. With no proxy configured in tests
      // it stops at the next one, so nothing is sent either way.
      expect(
        await estimator.estimate(
          const FoodEstimateRequest.described(
            requestId: '3f2b8c1e-7d4a-4c9b-9e21-5a6f0d8b7c43',
            text: 'toast',
            locale: 'en',
          ),
        ),
        isA<Err<FoodEstimate>>().having(
          (e) => e.failure,
          'failure',
          isNot(isA<FoodEstimateConsentNotGivenFailure>()),
        ),
      );

      final withdrawing = consent.withdrawFoodEstimateConsent();
      expect(
        await estimator.estimate(
          const FoodEstimateRequest.described(
            requestId: '3f2b8c1e-7d4a-4c9b-9e21-5a6f0d8b7c43',
            text: 'toast',
            locale: 'en',
          ),
        ),
        isA<Err<FoodEstimate>>().having(
          (e) => e.failure,
          'failure',
          isA<FoodEstimateConsentNotGivenFailure>(),
        ),
      );
      await withdrawing;
    });

    test('iOS binds the barcode lookup and the search (#285) to Open Food '
        'Facts, under one User-Agent', () {
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(
        ios.read(productLookupProvider),
        isA<OpenFoodFactsProductLookup>(),
      );
      final search = ios.read(foodSearchProvider);
      expect(search, isA<OpenFoodFactsFoodSearch>());
      expect(
        (search as OpenFoodFactsFoodSearch).searchUri('oats').host,
        'search.openfoodfacts.org',
      );
    });

    test('iOS binds Groups: the consent to the device-only '
        'groups_consent.json, its own answer, and the member to the '
        'Keychain; nothing is read or sent without consent', () async {
      const keychain = MethodChannel(
        KeychainGroupsCredentialsStore.channelName,
      );
      final keychainCalls = <String>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            ..setMockMethodCallHandler(keychain, (call) async {
              keychainCalls.add(call.method);
              return null;
            });
      addTearDown(() => messenger.setMockMethodCallHandler(keychain, null));

      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(ios.read(groupsSupportAvailableProvider), isTrue);
      final members = ios.read(groupsMemberRepositoryProvider);
      expect(members, isA<HostedGroupsMemberRepository>());
      expect(await ios.read(groupsConsentGivenProvider.future), isFalse);
      Matcher failsWith<F>() =>
          isA<Err<Unit>>().having((e) => e.failure, 'failure', isA<F>());
      expect(
        await members.createMember('Maya'),
        failsWith<GroupsConsentNotGivenFailure>(),
      );
      expect(keychainCalls, isEmpty);

      await ios.read(groupsConsentGivenProvider.notifier).giveGroupsConsent();
      expect(
        File('${support.path}/groups_consent.json').readAsStringSync(),
        '{"version":${GroupsConsent.currentVersion}}',
      );
      expect(await ios.read(foodEstimateConsentGivenProvider.future), isFalse);
      expect(await ios.read(coachConsentGivenProvider.future), isFalse);
      // Past the consent check: the Keychain is read, and with no server
      // configured in tests it stops there.
      expect(
        await members.createMember('Maya'),
        failsWith<GroupsTurnedOffFailure>(),
      );
      expect(keychainCalls, ['read']);
    });

    test('iOS binds the groups themselves over the same client, consent and '
        'Keychain: a yes and a member first, and deleting the member forgets '
        'the invite codes (#410)', () async {
      const keychain = MethodChannel(GroupsKeychainItem.channelName);
      final calls = <(String, String)>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            ..setMockMethodCallHandler(keychain, (call) async {
              final account = (call.arguments as Map)['account'] as String;
              calls.add((call.method, account));
              return null;
            });
      addTearDown(() => messenger.setMockMethodCallHandler(keychain, null));

      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      final groups = ios.read(groupsRepositoryProvider);
      expect(groups, isA<HostedGroupsRepository>());
      Matcher failsWith<F>() =>
          isA<Err<FriendGroup>>().having((e) => e.failure, 'failure', isA<F>());
      expect(await ios.read(groupsConsentGivenProvider.future), isFalse);
      expect(
        await groups.startGroup('Crew'),
        failsWith<GroupsConsentNotGivenFailure>(),
      );
      expect(calls, isEmpty);

      await ios.read(groupsConsentGivenProvider.notifier).giveGroupsConsent();
      expect(
        await groups.startGroup('Crew'),
        failsWith<GroupsNotAMemberFailure>(),
      );
      expect(calls, [('read', 'member')]);
      calls.clear();
      final manage = ios.read(groupsManageRepositoryProvider);
      expect(manage, isA<HostedGroupsManageRepository>());
      expect(
        await manage.renameGroup('group', 'Crew'),
        failsWith<GroupsNotAMemberFailure>(),
      );
      expect(calls, [('read', 'member')]);
      calls.clear();
      await ios.read(groupsMemberRepositoryProvider).deleteMember();
      expect(calls, [('read', 'member'), ('delete', 'invites')]);
    });

    test('iOS binds wave notifications (#414): the switch to the device-only '
        'wave_notifications.json, and nothing asked of Apple or sent without '
        'consent', () async {
      final calls = <String>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      for (final name in [
        KeychainGroupsCredentialsStore.channelName,
        'steady/wave_notifications',
      ]) {
        final channel = MethodChannel(name);
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      }
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(
        ios.read(waveNotificationsProvider),
        isA<MethodChannelWaveNotifications>(),
      );
      expect(
        ios.read(groupsPushRepositoryProvider),
        isA<HostedGroupsPushRepository>(),
      );
      await ios
          .read(waveNotificationsSyncProvider.notifier)
          .syncWaveNotifications();
      expect(calls, isEmpty);

      final settings = ios.read(waveNotificationSettingsRepositoryProvider);
      await settings.setOn(on: false);
      expect(
        File('${support.path}/wave_notifications.json').readAsStringSync(),
        '{"version":1,"on":false}',
      );
    });

    test('the Mac binds no Groups', () {
      final mac = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: false),
      );
      expect(mac.read(groupsSupportAvailableProvider), isFalse);
      expect(mac.read(groupsConsentRepositoryProvider), isNull);
      expect(mac.read(waveNotificationsProvider), isNull);
      expect(
        () => mac.read(groupsMemberRepositoryProvider),
        throwsA(isA<ProviderException>()),
      );
      expect(
        () => mac.read(groupsRepositoryProvider),
        throwsA(isA<ProviderException>()),
      );
      expect(
        () => mac.read(groupsManageRepositoryProvider),
        throwsA(isA<ProviderException>()),
      );
      expect(
        () => mac.read(groupsWeekRepositoryProvider),
        throwsA(isA<ProviderException>()),
      );
    });

    test('the Mac (and the default list here) binds no food logging', () {
      for (final list in [
        appProviderOverridesFor(isIOS: false),
        appProviderOverrides,
      ]) {
        final mac = ProviderContainer.test(overrides: list);
        expect(mac.read(foodLogSupportAvailableProvider), isFalse);
        final unbound = throwsA(isA<ProviderException>());
        expect(() => mac.read(foodLogRepositoryProvider), unbound);
        expect(() => mac.read(foodEstimatorProvider), unbound);
        expect(() => mac.read(pendingEstimateRepositoryProvider), unbound);
        expect(() => mac.read(savedFoodRepositoryProvider), unbound);
        expect(() => mac.read(mealRepositoryProvider), unbound);
        expect(() => mac.read(productLookupProvider), unbound);
        expect(() => mac.read(foodSearchProvider), unbound);
        expect(mac.read(exportSavedFoodRepositoryProvider), isNull);
        expect(mac.read(foodEstimateConsentRepositoryProvider), isNull);
      }
    });

    test('iOS binds saved foods (#237) to the device-only saved_foods.json '
        'in app support, which a relaunch reads; the export reads the same '
        'store', () async {
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      final store = ios.read(savedFoodRepositoryProvider);
      expect(store, isA<FileSavedFoodRepository>());
      expect(ios.read(exportSavedFoodRepositoryProvider), same(store));
      expect(
        await store.addSavedFood(const FoodItemDraft(name: 'Oats', kcal: 150)),
        isA<Ok<SavedFood>>(),
      );
      expect(File('${support.path}/saved_foods.json').existsSync(), isTrue);

      final relaunch = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      final relaunched = relaunch.read(savedFoodRepositoryProvider);
      expect(
        await relaunched.savedFoods(),
        isA<Ok<List<SavedFood>>>().having(
          (ok) => ok.value.single.name,
          'name',
          'Oats',
        ),
      );
    });

    test('iOS binds meals (#367) to the device-only meals.json in app support, '
        'which a relaunch reads', () async {
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      final store = ios.read(mealRepositoryProvider);
      expect(store, isA<FileMealRepository>());
      expect(
        await store.addMeal(
          name: 'Bowl',
          items: const [FoodItemDraft(name: 'Oats', kcal: 150)],
        ),
        isA<Ok<Meal>>(),
      );
      expect(File('${support.path}/meals.json').existsSync(), isTrue);

      final relaunch = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(
        await relaunch.read(mealRepositoryProvider).meals(),
        isA<Ok<List<Meal>>>().having(
          (ok) => ok.value.single.name,
          'name',
          'Bowl',
        ),
      );
    });
  });

  group("the coach's subscription (#181)", () {
    test('iOS binds RevenueCat, which has no key in tests, so it never '
        'reaches the SDK', () async {
      final ios = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(ios.read(subscriptionSupportAvailableProvider), isTrue);
      final repository = ios.read(subscriptionRepositoryProvider);
      expect(repository, isA<RevenueCatSubscriptionRepository>());
      expect(ios.read(subscriptionRepositoryProvider), same(repository));
      // No --dart-define=REVENUECAT_API_KEY here: not configured, with no
      // platform channel call (there's no plugin in a unit test).
      expect(
        await repository.status(),
        isA<Err<SubscriptionStatus>>().having(
          (e) => e.failure,
          'failure',
          isA<SubscriptionNotConfiguredFailure>(),
        ),
      );
    });

    test('the Mac (and the default list here) binds no subscription', () {
      for (final list in [
        appProviderOverridesFor(isIOS: false),
        appProviderOverrides,
      ]) {
        final mac = ProviderContainer.test(overrides: list);
        expect(mac.read(subscriptionSupportAvailableProvider), isFalse);
        expect(
          () => mac.read(subscriptionRepositoryProvider),
          throwsA(isA<ProviderException>()),
        );
      }
    });
  });

  test('without appProviderOverrides, feature repositories are unbound', () {
    final bare = ProviderContainer.test();
    // Riverpod 3 wraps an error thrown while building a provider.
    final unbound = throwsA(
      isA<ProviderException>().having(
        (e) => e.exception,
        'exception',
        isA<UnimplementedError>(),
      ),
    );

    expect(() => bare.read(checkInRepositoryProvider), unbound);
    expect(() => bare.read(metricsRepositoryProvider), unbound);
    expect(() => bare.read(pdfImportRepositoryProvider), unbound);
  });

  test('accountStatusRepositoryProvider is bound by appProviderOverrides', () {
    expect(
      container.read(accountStatusRepositoryProvider),
      isA<AccountStatusRepository>(),
    );

    // And it's genuinely the override doing it: unbound without the list.
    final bare = ProviderContainer.test();
    expect(
      () => bare.read(accountStatusRepositoryProvider),
      throwsA(
        isA<ProviderException>().having(
          (e) => e.exception,
          'exception',
          isA<UnimplementedError>(),
        ),
      ),
    );
  });
}
