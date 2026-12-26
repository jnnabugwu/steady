import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:checkin_domain/checkin_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Every [GroupsFailure] a screen can be handed. [expectEveryFailureListed]
/// switches over the sealed class, so a new one doesn't compile until it's
/// here.
const List<GroupsFailure> everyGroupsFailure = [
  GroupsConsentNotGivenFailure(),
  GroupsOfflineFailure(),
  GroupsTurnedOffFailure(),
  GroupsDeviceNotVerifiedFailure(),
  GroupsInvalidNameFailure(),
  GroupsInvalidGroupNameFailure(),
  GroupsInviteInvalidFailure(),
  GroupsGroupFullFailure(),
  GroupsLimitFailure(groupLimit: 3),
  GroupsNotRunnerFailure(),
  GroupsInviteElsewhereFailure(),
  GroupsNotInGroupFailure(),
  GroupsMemberGoneFailure(),
  GroupsNotAMemberFailure(),
  GroupsBannedFailure(appealCode: 'K7QM-2XRD'),
  GroupsRateLimitedFailure(retryAfter: Duration(minutes: 5)),
  GroupsServerFailure(),
  GroupsStorageFailure("Couldn't save that on this iPhone"),
  GroupsConfirmInactivityFailure(wouldLeave: 2),
];

/// Fails when [everyGroupsFailure] misses a kind.
void expectEveryFailureListed() {
  int kind(GroupsFailure failure) => switch (failure) {
    GroupsConsentNotGivenFailure() => 0,
    GroupsOfflineFailure() => 1,
    GroupsTurnedOffFailure() => 2,
    GroupsDeviceNotVerifiedFailure() => 3,
    GroupsInvalidNameFailure() => 4,
    GroupsInvalidGroupNameFailure() => 5,
    GroupsInviteInvalidFailure() => 6,
    GroupsGroupFullFailure() => 7,
    GroupsLimitFailure() => 8,
    GroupsNotRunnerFailure() => 9,
    GroupsInviteElsewhereFailure() => 10,
    GroupsNotInGroupFailure() => 11,
    GroupsNotAMemberFailure() => 12,
    GroupsBannedFailure() => 13,
    GroupsRateLimitedFailure() => 14,
    GroupsServerFailure() => 15,
    GroupsStorageFailure() => 16,
    GroupsMemberGoneFailure() => 17,
    GroupsConfirmInactivityFailure() => 18,
  };
  expect(
    everyGroupsFailure.map(kind),
    unorderedEquals(List.generate(19, (i) => i)),
  );
}

/// The Groups screens over the in-memory server, at iPhone size.
class GroupsScreens {
  factory GroupsScreens() {
    final members = InMemoryGroupsMemberRepository();
    final groups = InMemoryGroupsRepository(members);
    return GroupsScreens._(
      members,
      groups,
      InMemoryGroupsWeekRepository(groups),
      InMemoryGroupsWeekNotesStore(),
    );
  }

  /// A relaunch of [before]: the same server and files.
  GroupsScreens.over(GroupsScreens before)
    : this._(before.members, before.groups, before.weeks, before.notes);

  GroupsScreens._(this.members, this.groups, this.weeks, this.notes);

  final InMemoryGroupsMemberRepository members;
  final InMemoryGroupsRepository groups;
  final InMemoryGroupsWeekRepository weeks;
  final InMemoryGroupsWeekNotesStore notes;
  final CheckIns checkIns = CheckIns();

  /// The usage events recorded (#415).
  final RecordingAnalytics analytics = RecordingAnalytics();
  late final InMemoryGroupsManageRepository manage =
      InMemoryGroupsManageRepository(groups);
  late final InMemoryGroupsConsentRepository consent =
      InMemoryGroupsConsentRepository(agreed: GroupsConsent.currentVersion);

  /// Every callback, in order.
  final List<String> calls = [];

  /// What was handed to the share sheet, and whether it opens.
  final List<String> shared = [];
  bool shareWorks = true;

  /// The stickers they've unlocked (#474).
  final InMemoryUnlockedStickersStore stickers =
      InMemoryUnlockedStickersStore();

  /// What they answer on the consent screen, which this stands in for.
  bool agrees = true;

  DateTime now = DateTime.now();

  /// Someone who hasn't agreed yet.
  void withoutConsent() {
    consent.agreed = null;
    members.consentGiven = false;
  }

  /// Someone who is a member called [name] already.
  Future<void> member([String name = 'Maya']) => members.createMember(name);

  /// A group they run, called [name].
  Future<FriendGroup> started([String name = 'Crew']) async =>
      switch (await groups.startGroup(name)) {
        Ok(:final value) => value,
        Err(:final failure) => throw StateError('$failure'),
      };

  /// Holds the next member request until the answer is completed.
  Completer<void> holdMember() => members.holdCreates = Completer<void>();

  Future<bool> askConsent() async {
    calls.add('consent');
    if (agrees) {
      members.consentGiven = true;
      await container
          .read(groupsConsentGivenProvider.notifier)
          .giveGroupsConsent();
    }
    return agrees;
  }

  void email(String? code) => calls.add('email $code');

  Widget home({String? groupId}) => GroupsHomeModule(
    groupId: groupId,
    onInviteRequested: (id) => calls.add('invite $id'),
    onManageRequested: (id) => calls.add('manage $id'),
    onSettingsRequested: () => calls.add('settings'),
    onStartRequested: () => calls.add('start'),
    onJoinRequested: () => calls.add('join'),
    onGroupRequested: (id) => calls.add('group $id'),
    onConsentRequested: askConsent,
    contactEmail: 'hello@example.com',
    onEmailRequested: email,
  );

  Widget start() => StartGroupModule(
    onStarted: (id) => calls.add('started $id'),
    onConsentRequested: askConsent,
    onBack: () => calls.add('back'),
    onSeeGroups: () => calls.add('see'),
    contactEmail: 'hello@example.com',
    onEmailRequested: email,
  );

  Widget join({String? code}) => JoinGroupModule(
    initialCode: code,
    onJoined: (id) => calls.add('joined $id'),
    onConsentRequested: askConsent,
    onBack: () => calls.add('back'),
    onSeeGroups: () => calls.add('see'),
    contactEmail: 'hello@example.com',
    onEmailRequested: email,
  );

  Widget invite(String id) => GroupInviteModule(
    groupId: id,
    onDone: () => calls.add('done'),
    onConsentRequested: askConsent,
    contactEmail: 'hello@example.com',
    onEmailRequested: email,
    linkFor: (code) => Uri.parse('https://example.com/join#$code'),
  );

  Widget manageGroup(String id) => ManageGroupModule(
    groupId: id,
    onInviteRequested: () => calls.add('invite'),
    onRulesRequested: () => calls.add('rules'),
    onLeft: () => calls.add('left'),
    onBack: () => calls.add('back'),
    onConsentRequested: askConsent,
    contactEmail: 'hello@example.com',
    onEmailRequested: email,
  );

  Widget rules(String id) => GroupRulesModule(
    groupId: id,
    onBack: () => calls.add('back'),
    onSeeGroups: () => calls.add('see'),
    onConsentRequested: askConsent,
    contactEmail: 'hello@example.com',
    onEmailRequested: email,
  );

  Widget settings({List<Widget> children = const []}) => Scaffold(
    child: SingleChildScrollView(child: GroupsSettingsCard(children: children)),
  );

  /// Whether the screen is the one shown, as the app's tabs say it.
  final ValueNotifier<bool> onScreen = ValueNotifier(true);

  /// Whether Groups exist here, as on an iPhone.
  bool bound = true;

  late final ProviderContainer container = ProviderContainer(
    overrides: [
      analyticsProvider.overrideWithValue(analytics),
      groupsSupportAvailableProvider.overrideWithValue(bound),
      groupsConsentRepositoryProvider.overrideWithValue(consent),
      groupsMemberRepositoryProvider.overrideWithValue(members),
      groupsRepositoryProvider.overrideWithValue(groups),
      groupsManageRepositoryProvider.overrideWithValue(manage),
      groupsWeekRepositoryProvider.overrideWithValue(weeks),
      groupsWeekNotesStoreProvider.overrideWithValue(notes),
      groupsCheckInRepositoryProvider.overrideWithValue(checkIns),
      groupsClockProvider.overrideWithValue(() => now),
      unlockedStickersStoreProvider.overrideWithValue(stickers),
      stoneDaysReaderProvider.overrideWithValue(
        (from, to) async => checkIns.unreadable.isEmpty
            ? Ok({
                for (final MapEntry(key: day, value: status)
                    in checkIns.days.entries)
                  if (status != CheckInStatus.skipped &&
                      !day.isBefore(from) &&
                      !day.isAfter(to))
                    day,
              })
            : const Err(UnknownFailure('no')),
      ),
      groupInviteSharerProvider.overrideWithValue((text, {origin}) async {
        shared.add(text);
        return shareWorks ? const Ok(unit) : const Err(UnknownFailure('no'));
      }),
    ],
  );

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    double textScale = 1,
    bool bound = true,
  }) async {
    this.bound = bound;
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(container.dispose);
    await show(tester, screen);
  }

  /// Shows [screen] with everything as it is: the same widget is updated.
  Future<void> show(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ShadcnApp(
          theme: steadyTheme,
          home: ValueListenableBuilder(
            valueListenable: onScreen,
            builder: (_, enabled, child) =>
                TickerMode(enabled: enabled, child: child!),
            child: screen,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// The person's check-ins in memory.
class CheckIns implements CheckInRepository {
  final Map<DateTime, CheckInStatus> days = {};

  /// Days that can't be read.
  final Set<DateTime> unreadable = {};

  /// Held by every read until completed, when set.
  Completer<void>? hold;

  @override
  ResultFuture<CheckInStatus?> getStatus(DateTime date) async {
    if (hold case final hold?) await hold.future;
    return unreadable.contains(date)
        ? const Err(UnknownFailure('unreadable'))
        : Ok(days[date]);
  }

  @override
  ResultFuture<Unit> logCheckIn(DateTime date, CheckInStatus status) async {
    days[date] = status;
    return const Ok(unit);
  }
}

Finder byKey(String key) => find.byKey(Key(key));

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(byKey(key));
  await tester.pumpAndSettle();
}

Future<void> type(WidgetTester tester, String key, String text) async {
  await tester.enterText(byKey(key), text);
  await tester.pump();
}

/// Whether the button under [key] answers.
bool enabled(WidgetTester tester, String key) =>
    tester.widget<GroupsButton>(byKey(key)).onPressed != null;

/// A button to open something under test (`open`).
class GroupsButtonForTest extends StatelessWidget {
  const GroupsButtonForTest({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: GroupsButton.primary(
      'Open',
      key: const Key('open'),
      onPressed: onPressed,
    ),
  );
}
