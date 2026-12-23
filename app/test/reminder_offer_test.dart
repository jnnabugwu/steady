import 'package:checkin_domain/testing.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reminder_domain/reminder_domain.dart';
import 'package:reminder_domain/testing.dart';
import 'package:reminder_presentation/reminder_presentation.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';

/// Today's reminder offer (#396) in the real app, for someone who finished
/// onboarding before it asked.
void main() {
  Future<void> pumpApp(
    WidgetTester tester,
    InMemoryReminderSettingsRepository settings,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844) * 3
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        promiseSupportAvailableProvider.overrideWithValue(true),
        promiseRepositoryProvider.overrideWithValue(
          InMemoryPromiseRepository(),
        ),
        reminderSupportAvailableProvider.overrideWithValue(true),
        reminderSettingsRepositoryProvider.overrideWithValue(settings),
        reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
        reminderCheckInRepositoryProvider.overrideWith(
          (ref) => ref.watch(checkInRepositoryProvider),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.pumpAndSettle();
  }

  Finder byKey(String key) => find.byKey(Key(key));

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(byKey(key));
    await tester.pumpAndSettle();
    await tester.tap(byKey(key));
    await tester.pumpAndSettle();
  }

  testWidgets('never asked: on Today, and turning it on takes it away', (
    tester,
  ) async {
    final settings = InMemoryReminderSettingsRepository();
    await pumpApp(tester, settings);
    expect(byKey('reminderOfferCard'), findsOneWidget);
    await tap(tester, 'reminderOfferTurnOn');
    expect(settings.settings.enabled, isTrue);
    expect(byKey('reminderOfferCard'), findsNothing);
  });

  testWidgets('never asked: the promise editor offers it too', (tester) async {
    await pumpApp(tester, InMemoryReminderSettingsRepository());
    await tap(tester, 'promiseMake');
    expect(byKey('promiseRemindSwitch'), findsOneWidget);
  });

  testWidgets('turned off before: no card, and a new promise does not offer '
      'to turn it back on', (tester) async {
    await pumpApp(
      tester,
      InMemoryReminderSettingsRepository(ReminderSettings.initial),
    );
    expect(byKey('reminderOfferCard'), findsNothing);
    await tap(tester, 'promiseMake');
    expect(byKey('promiseRemindSwitch'), findsNothing);
  });
}
