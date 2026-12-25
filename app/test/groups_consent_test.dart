import 'package:analytics/analytics.dart' show AnalyticsScreen;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/privacy_card.dart';
import 'package:steady/providers.dart';
import 'package:steady/screen_tracking.dart';

/// `/groups-consent` in the real app (#409).
void main() {
  late InMemoryGroupsConsentRepository consent;
  late List<Uri> links;

  setUp(() {
    consent = InMemoryGroupsConsentRepository();
    links = [];
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    bool groups = true,
    String coldStart = '/',
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = coldStart;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        if (groups) ...[
          groupsSupportAvailableProvider.overrideWithValue(true),
          groupsConsentRepositoryProvider.overrideWithValue(consent),
        ],
        appLinkOpenerProvider.overrideWithValue((uri) async {
          links.add(uri);
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.pumpAndSettle();
    return container;
  }

  String location(ProviderContainer container) =>
      container.read(routerProvider).state.matchedLocation;

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('without Groups (the Mac) the link goes home', (tester) async {
    final container = await pumpApp(
      tester,
      groups: false,
      coldStart: '/groups-consent',
    );
    expect(location(container), '/');
    expect(find.byType(GroupsConsentModule), findsNothing);
  });

  testWidgets('pushed, it answers whoever asked', (tester) async {
    final container = await pumpApp(tester);
    final router = container.read(routerProvider);
    for (final (key, answer) in [
      ('groupsConsentNotNow', false),
      ('groupsConsentAgree', true),
    ]) {
      final asked = router.push<bool>(const GroupsConsentRoute().location);
      await tester.pumpAndSettle();
      await tapKey(tester, key);
      expect(await asked, answer);
      expect(location(container), '/');
      expect(consent.agreed, answer ? GroupsConsent.currentVersion : isNull);
    }
  });

  testWidgets('a cold start: the policy opens, and an answer goes '
      'home', (tester) async {
    final container = await pumpApp(tester, coldStart: '/groups-consent');
    await tapKey(tester, 'groupsConsentPrivacy');
    expect(links, [privacyPolicyUrl]);
    await tapKey(tester, 'groupsConsentAgree');
    expect(location(container), '/');
    expect(consent.agreed, GroupsConsent.currentVersion);
  });

  test('it has its own usage screen name', () {
    expect(
      analyticsScreenFor('/groups-consent'),
      AnalyticsScreen.groupsConsent,
    );
  });
}
