import 'dart:async';
import 'dart:io';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:checkin_presentation/checkin_presentation.dart'
    show checkInRepositoryProvider;
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:logging/logging.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_domain/testing/in_memory_onboarding_repository.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:steady/app_router.dart';
import 'package:steady/groups_links.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/today_screen.dart';

/// Groups invite links (#413) in the real app. A link arrives here the way
/// Flutter's iOS engine sends a universal link: `pushRouteInformation` with
/// the whole URL, after the first frame, whether it launched Steady or not.
void main() {
  const link = 'https://jnnabugwu.dev/steady/join#K7QM-4XRD';

  group('the link', () {
    test('has the code only after the #', () {
      final uri = groupInviteLink('K7QM-4XRD');
      expect('$uri', link);
      expect(uri.removeFragment().toString(), isNot(contains('K7QM')));
      expect(isGroupInviteLink(uri), isTrue);
      expect(groupInviteCodeFrom(uri), 'K7QM-4XRD');
    });

    for (final (fragment, code) in [
      ('K7QM4XRD', 'K7QM-4XRD'),
      ('k7qm-4xrd', 'K7QM-4XRD'),
      ('%20K7QM%204XRD%20', 'K7QM-4XRD'),
      ('K7QM%E2%80%934XRD', 'K7QM-4XRD'),
      ('', null),
      ('K7QM', null),
      ('K7QM-4XRD-9', null),
      ('K7QM-4XR!', null),
      ('%FF%FE', null),
    ]) {
      test('#$fragment reads as $code', () {
        final uri = Uri.parse('https://jnnabugwu.dev/steady/join#$fragment');
        expect(groupInviteCodeFrom(uri), code);
      });
    }

    test("the app's entitlement names the site, and nothing turns Flutter's "
        'links off', () {
      expect(
        File('ios/Runner/Runner.entitlements').readAsStringSync(),
        contains('<string>applinks:$groupInviteHost</string>'),
      );
      final project = File('ios/Runner.xcodeproj/project.pbxproj')
          .readAsStringSync();
      expect(
        'CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;'.allMatches(
          project,
        ),
        hasLength(3),
        reason: 'Debug, Release and Profile',
      );
      expect(
        File('ios/Runner/Info.plist').readAsStringSync(),
        isNot(contains('FlutterDeepLinkingEnabled')),
      );
    });
  });

  late InMemoryGroupsConsentRepository consent;
  late InMemoryGroupsMemberRepository members;
  late InMemoryGroupsRepository groups;
  late RecordingAnalytics analytics;
  InMemoryOnboardingRepository? onboarding;

  setUp(() {
    consent = InMemoryGroupsConsentRepository(
      agreed: GroupsConsent.currentVersion,
    );
    members = InMemoryGroupsMemberRepository();
    groups = InMemoryGroupsRepository(members);
    analytics = RecordingAnalytics();
    onboarding = null;
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    String launchedWith = '/',
    bool bound = true,
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = launchedWith;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        if (bound) ...[
          groupsSupportAvailableProvider.overrideWithValue(true),
          groupsConsentRepositoryProvider.overrideWithValue(consent),
          groupsMemberRepositoryProvider.overrideWithValue(members),
          groupsRepositoryProvider.overrideWithValue(groups),
          groupsWeekRepositoryProvider.overrideWithValue(
            InMemoryGroupsWeekRepository(groups),
          ),
          groupsWeekNotesStoreProvider.overrideWithValue(
            InMemoryGroupsWeekNotesStore(),
          ),
          unlockedStickersStoreProvider.overrideWithValue(
            InMemoryUnlockedStickersStore(),
          ),
          groupsCheckInRepositoryProvider.overrideWith(
            (ref) => ref.watch(checkInRepositoryProvider),
          ),
        ],
        if (onboarding case final repository?) ...[
          onboardingSupportAvailableProvider.overrideWithValue(true),
          onboardingRepositoryProvider.overrideWithValue(repository),
        ],
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ProviderScope(
          overrides: [analyticsProvider.overrideWithValue(analytics)],
          child: const SteadyApp(),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
    return container;
  }

  /// What the engine sends. Answers whether the app handled it: if not, iOS
  /// would open the link in Safari.
  Future<bool> open(WidgetTester tester, [String url = link]) async {
    final answer = Completer<ByteData?>();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      const JSONMethodCodec().encodeMethodCall(
        MethodCall('pushRouteInformation', {'location': url}),
      ),
      answer.complete,
    );
    await tester.pumpAndSettle();
    return const JSONMethodCodec().decodeEnvelope((await answer.future)!)
        as bool;
  }

  String location(ProviderContainer container) =>
      container.read(routerProvider).state.matchedLocation;

  String codeField(WidgetTester tester) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('joinGroupCode')),
          matching: find.byType(EditableText),
        ),
      )
      .controller
      .text;

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('opens Join with the code filled in; only a tap joins', (
    tester,
  ) async {
    final code = groups.addFriendsGroup('Hikers');
    final container = await pumpApp(tester);
    expect(await open(tester, '${groupInviteLink(code)}'), isTrue);
    expect(location(container), '/groups/join');
    expect(readGroupInviteCode(codeField(tester)), code);
    expect(members.names.values, isNot(contains('Maya')));
    expect(groups.calls, isNot(contains('joinGroup')));

    await tester.enterText(find.byKey(const Key('joinGroupYourName')), 'Maya');
    await tester.pump();
    await tapKey(tester, 'joinGroupJoin');
    expect(location(container), '/groups/group-1');
    expect(find.text('Hikers'), findsOneWidget);
  });

  testWidgets('consent comes first, with nothing sent before it, and "Not '
      'now" leaves them on the Groups tab', (tester) async {
    consent.agreed = null;
    final container = await pumpApp(tester, launchedWith: '/week');
    await open(tester);
    expect(location(container), '/groups-consent');
    expect(members.requests, 0);
    await tapKey(tester, 'groupsConsentNotNow');
    expect(location(container), '/groups');
    expect(members.requests, 0);

    await open(tester);
    await tapKey(tester, 'groupsConsentAgree');
    expect(location(container), '/groups/join');
    expect(codeField(tester), 'K7QM-4XRD');
  });

  for (final url in [
    'https://jnnabugwu.dev/steady/join',
    'https://jnnabugwu.dev/steady/join/#',
    'https://jnnabugwu.dev/steady/join#nope',
    'https://jnnabugwu.dev/steady/join?code=K7QM4XRD',
  ]) {
    testWidgets('$url opens Join with an empty field', (tester) async {
      final container = await pumpApp(tester);
      expect(await open(tester, url), isTrue);
      expect(location(container), '/groups/join');
      expect(codeField(tester), isEmpty);
    });
  }

  testWidgets('a second link changes the code in the same screen, and Back '
      'leaves it once', (tester) async {
    final container = await pumpApp(tester);
    await open(tester);
    await tester.enterText(find.byKey(const Key('joinGroupYourName')), 'Maya');
    await open(tester, 'https://jnnabugwu.dev/steady/join#WWWW-3333');
    expect(codeField(tester), 'WWWW-3333');
    expect(find.text('Maya'), findsOneWidget);
    await tapKey(tester, 'groupsBack');
    expect(location(container), '/groups');
  });

  testWidgets('"Join with a code" after a link starts empty', (tester) async {
    await pumpApp(tester);
    await open(tester);
    await tapKey(tester, 'groupsBack');
    await tapKey(tester, 'groupsHaveCode');
    expect(codeField(tester), isEmpty);
  });

  testWidgets('a screen over the tabs stays under Join, and Back returns to '
      'it', (tester) async {
    final container = await pumpApp(tester);
    unawaited(container.read(routerProvider).push<void>('/import'));
    await tester.pumpAndSettle();
    await open(tester);
    expect(location(container), '/groups/join');
    await tapKey(tester, 'groupsBack');
    expect(location(container), '/import');
  });

  testWidgets('a dialog on top is closed as if dismissed', (tester) async {
    final container = await pumpApp(tester, launchedWith: '/week');
    var answered = false;
    unawaited(
      showGeneralDialog<bool>(
        context: tester.element(find.byType(Navigator).last),
        pageBuilder: (_, _, _) => const Text('A sheet'),
      ).then((answer) => answered = answer == null),
    );
    await tester.pumpAndSettle();
    expect(find.text('A sheet'), findsOneWidget);
    await open(tester);
    expect(find.text('A sheet'), findsNothing);
    expect(answered, isTrue);
    expect(location(container), '/groups/join');
    await tapKey(tester, 'groupsBack');
    expect(location(container), '/groups');
  });

  testWidgets("while onboarding isn't finished: Join opens over it, and Back "
      'returns there', (tester) async {
    onboarding = InMemoryOnboardingRepository();
    final container = await pumpApp(tester);
    expect(find.byType(OnboardingModule), findsOneWidget);
    await open(tester);
    expect(location(container), '/groups/join');
    await tapKey(tester, 'groupsBack');
    expect(find.byType(OnboardingModule), findsOneWidget);
    expect(
      (await onboarding!.read() as Ok<OnboardingRecord>).value.completed,
      isFalse,
    );
  });

  testWidgets('a first launch from a link: the same, though the link comes '
      'before onboarding does', (tester) async {
    onboarding = InMemoryOnboardingRepository();
    final container = await pumpApp(tester, settle: false);
    await open(tester);
    expect(location(container), '/groups/join');
    expect(codeField(tester), 'K7QM-4XRD');
    await tapKey(tester, 'groupsBack');
    expect(find.byType(OnboardingModule), findsOneWidget);
  });

  testWidgets('a launch straight into the link opens Join, with the Groups '
      'tab beneath', (tester) async {
    final container = await pumpApp(
      tester,
      launchedWith: '/steady/join#K7QM4XRD',
    );
    expect(location(container), '/groups/join');
    expect(codeField(tester), 'K7QM-4XRD');
    await tapKey(tester, 'groupsBack');
    expect(location(container), '/groups');
  });

  testWidgets('without Groups (the Mac), a link goes home', (tester) async {
    final container = await pumpApp(
      tester,
      launchedWith: '/week',
      bound: false,
    );
    expect(await open(tester), isTrue);
    expect(location(container), '/');
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  testWidgets('other links still reach the router', (tester) async {
    final container = await pumpApp(tester);
    await open(tester, '/week');
    expect(location(container), '/week');
  });

  testWidgets('the code is in no event, location, log or message to iOS', (
    tester,
  ) async {
    // Everything go_router, Flutter and the app say while a link opens,
    // with go_router's own logging fully on.
    final said = <String>[];
    hierarchicalLoggingEnabled = true;
    final goRouterLog = Logger('GoRouter')..level = Level.ALL;
    final records = goRouterLog.onRecord.listen((r) => said.add(r.message));
    addTearDown(records.cancel);
    final print = debugPrint;
    debugPrint = (message, {wrapWidth}) => said.add('$message');
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(SystemChannels.navigation, (call) async {
        said.add('$call');
        return null;
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.navigation, null),
    );
    try {
      final container = await pumpApp(tester);
      final router = container.read(routerProvider);
      // go_router's logging is one switch for every router.
      addTearDown(
        GoRouter(
          routes: [GoRoute(path: '/', builder: (_, _) => const SizedBox())],
          debugLogDiagnostics: true,
        ).dispose,
      );
      router.routerDelegate.addListener(
        () => said.add('${router.state.uri} ${router.state.fullPath}'),
      );
      await open(tester);
      expect(codeField(tester), 'K7QM-4XRD');
      await open(tester, 'https://jnnabugwu.dev/steady/join#WWWW3333');
      expect(codeField(tester), 'WWWW-3333');
      await tapKey(tester, 'groupsBack');
    } finally {
      debugPrint = print;
    }
    said.addAll([
      for (final e in analytics.events) '${e.name} ${e.properties}',
    ]);
    final everything = said.join('\n').toUpperCase();
    expect(everything, contains('GOING TO /GROUPS/JOIN'));
    expect(everything, contains('ROUTEINFORMATIONUPDATED'));
    expect(everything, contains('GROUPJOIN'));
    for (final secret in ['K7QM', '4XRD', 'WWWW', '3333']) {
      expect(everything, isNot(contains(secret)), reason: secret);
    }
  });

  testWidgets('nor in an error, if the link reaches the router itself', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    container.read(routerProvider).go(link);
    await tester.pumpAndSettle();
    expect(location(container), '/');
    expect(container.read(routerProvider).state.uri.hasFragment, isFalse);
    expect(find.textContaining('K7QM', findRichText: true), findsNothing);
  });
}
