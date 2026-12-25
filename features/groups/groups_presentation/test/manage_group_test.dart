import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:groups_presentation/src/groups_manage_widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/groups_harness.dart';

/// Manage group (#412), over the in-memory server.
void main() {
  late GroupsScreens s;
  setUp(() => s = GroupsScreens());

  /// A group they run with Sam and Alex in it.
  Future<String> running() async {
    await s.member();
    final id = (await s.started()).id;
    s.groups
      ..friendJoins(id, 'Sam')
      ..friendJoins(id, 'Alex');
    return id;
  }

  /// A group Sam runs.
  Future<String> joined() async {
    await s.member();
    await s.groups.joinGroup(
      s.groups.addFriendsGroup('Hikers', people: ['Sam', 'Alex']),
    );
    return 'group-1';
  }

  String? me() => s.groups.members.names.keys.firstOrNull;

  Future<void> confirm(WidgetTester tester) => tapKey(tester, 'groupsConfirm');

  bool rowAnswers(WidgetTester tester, String key) =>
      tester.widget<GroupsRow>(byKey(key)).onPressed != null;

  testWidgets("someone who doesn't run it: their name, the people, the rules, "
      'a report and leaving, and nothing else', (tester) async {
    await s.pump(tester, s.manageGroup(await joined()));
    for (final key in [
      'manageYourNameField',
      'managePerson_0',
      'manageRules',
      'manageReportGroup',
      'manageLeave',
    ]) {
      expect(byKey(key), findsOneWidget, reason: key);
    }
    for (final key in [
      'manageGroupName',
      'manageInvite',
      'manageAway',
      'manageNext',
    ]) {
      expect(byKey(key), findsNothing, reason: key);
    }
    expect(find.text(GroupsManageCopy.peopleHint), findsOneWidget);
    await tapKey(tester, 'managePerson_0');
    expect(find.text('Sam'), findsOneWidget);
    expect(byKey('groupReportSend'), findsOneWidget);
    expect(byKey('manageRemove'), findsNothing);
    await tapKey(tester, 'groupsBack');
    expect(byKey('manageGroup'), findsOneWidget);
    await tapKey(tester, 'manageRules');
    await tapKey(tester, 'groupsBack');
    expect(s.calls, ['rules', 'back']);
  });

  testWidgets('changing your name changes it in every group, and says so', (
    tester,
  ) async {
    final id = await running();
    await s.groups.joinGroup(s.groups.addFriendsGroup('Hikers'));
    await s.pump(tester, s.manageGroup(id));
    expect(find.text(GroupsManageCopy.yourNameHint), findsOneWidget);
    expect(enabled(tester, 'manageYourNameSave'), isFalse);
    await type(tester, 'manageYourNameField', '   ');
    expect(enabled(tester, 'manageYourNameSave'), isFalse);
    await type(tester, 'manageYourNameField', ' Mai ');
    await tapKey(tester, 'manageYourNameSave');
    expect(byKey('manageSaved'), findsOneWidget);
    expect(find.widgetWithText(GroupsRow, 'Mai'), findsOneWidget);
    final mine = await s.container.read(myGroupsProvider.future);
    expect(mine.groups, hasLength(2));
    for (final group in mine.groups) {
      expect(group.members.map((m) => m.name), contains('Mai'));
    }
  });

  testWidgets('whoever runs it renames the group', (tester) async {
    final id = await running();
    await s.pump(tester, s.manageGroup(id));
    await type(tester, 'manageGroupNameField', 'Early birds');
    await tapKey(tester, 'manageGroupNameSave');
    expect(s.groups.groupNames, ['Early birds']);
    expect(byKey('manageSaved'), findsOneWidget);
  });

  testWidgets('a refused name says so under its own field, and can be '
      'changed', (tester) async {
    s.groups.refusedNames.add('Rude');
    final id = await running();
    await s.pump(tester, s.manageGroup(id));
    await type(tester, 'manageGroupNameField', 'Rude');
    await tapKey(tester, 'manageGroupNameSave');
    expect(
      find.descendant(
        of: byKey('manageGroupName'),
        matching: find.text(const GroupsInvalidGroupNameFailure().message),
      ),
      findsOneWidget,
    );
    await type(tester, 'manageGroupNameField', 'Kind');
    await tapKey(tester, 'manageGroupNameSave');
    expect(s.groups.groupNames, ['Kind']);
  });

  testWidgets('turning off the code forgets the copy on this iPhone too', (
    tester,
  ) async {
    final id = await running();
    await s.groups.makeInvite(id);
    await s.pump(tester, s.manageGroup(id));
    expect(find.textContaining('Works for 7 days'), findsOneWidget);
    await tapKey(tester, 'manageInviteOff');
    expect(s.groups.onServer(id)!.invite, isNull);
    expect(s.groups.keptCodes, isEmpty);
    expect(find.text(GroupsManageCopy.noInvite), findsOneWidget);
    expect(byKey('manageInviteOff'), findsNothing);
    await tapKey(tester, 'manageInviteFriends');
    expect(s.calls, ['invite']);
  });

  testWidgets('removing someone asks first, then they and the code are '
      'gone', (tester) async {
    final id = await running();
    await s.groups.makeInvite(id);
    await s.pump(tester, s.manageGroup(id));
    await tapKey(tester, 'managePerson_1');
    await tapKey(tester, 'manageRemove');
    expect(find.text('Remove Sam?'), findsOneWidget);
    expect(find.text(GroupsManageCopy.removeBody), findsOneWidget);
    await tapKey(tester, 'groupsConfirmCancel');
    expect(s.groups.onServer(id)!.members, hasLength(3));
    await tapKey(tester, 'manageRemove');
    await confirm(tester);
    expect(s.groups.onServer(id)!.members, hasLength(2));
    expect(s.groups.keptCodes, isEmpty);
    expect(byKey('manageGroup'), findsOneWidget);
    expect(find.widgetWithText(GroupsRow, 'Sam'), findsNothing);
  });

  testWidgets('someone who left in the meantime: it says so and goes back', (
    tester,
  ) async {
    final id = await running();
    await s.pump(tester, s.manageGroup(id));
    await tapKey(tester, 'managePerson_1');
    s.groups.takeOut(id, 'friend-$id-Sam');
    await tapKey(tester, 'manageRemove');
    await confirm(tester);
    expect(byKey('managePersonGone'), findsOneWidget);
    await tapKey(tester, 'managePersonDone');
    expect(byKey('manageGroup'), findsOneWidget);
    expect(find.widgetWithText(GroupsRow, 'Sam'), findsNothing);
  });

  group('time away', () {
    testWidgets('changes at once when nobody would leave', (tester) async {
      final id = await running();
      await s.pump(tester, s.manageGroup(id));
      expect(rowAnswers(tester, 'manageAway_2'), isFalse);
      await tapKey(tester, 'manageAway_1');
      expect(byKey('groupsConfirm'), findsNothing);
      expect(s.groups.onServer(id)!.inactiveMonths, 1);
    });

    testWidgets('says how many would leave, never who, and asks again when '
        "it's more by then", (tester) async {
      final id = await running();
      s.groups.onServer(id)!.away = {1: 1};
      await s.pump(tester, s.manageGroup(id));
      await tapKey(tester, 'manageAway_1');
      expect(find.text('Change it to 1 month?'), findsOneWidget);
      expect(find.text(GroupsManageCopy.awayConfirm(1)), findsOneWidget);
      expect(GroupsManageCopy.awayConfirm(1), startsWith("1 person hasn't"));
      expect(s.groups.onServer(id)!.inactiveMonths, 2);
      s.groups.onServer(id)!.away = {1: 2};
      await confirm(tester);
      expect(find.text(GroupsManageCopy.awayConfirm(2)), findsOneWidget);
      expect(s.groups.onServer(id)!.inactiveMonths, 2);
      await confirm(tester);
      expect(s.groups.onServer(id)!.inactiveMonths, 1);
      expect(byKey('groupsConfirm'), findsNothing);
    });

    testWidgets('Cancel changes nothing, and nothing looks wrong', (
      tester,
    ) async {
      final id = await running();
      s.groups.onServer(id)!.away = {1: 1};
      await s.pump(tester, s.manageGroup(id));
      await tapKey(tester, 'manageAway_1');
      await tapKey(tester, 'groupsConfirmCancel');
      expect(s.groups.onServer(id)!.inactiveMonths, 2);
      expect(byKey('manageProblem'), findsNothing);
    });
  });

  testWidgets('who takes over: whoever has been here longest, or a pick', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final id = await running();
    await s.pump(tester, s.manageGroup(id));
    await tester.ensureVisible(byKey('manageNext_0'));
    expect(
      tester.getSemantics(byKey('manageNext_0')),
      isSemantics(
        label: GroupsManageCopy.nextLongest,
        isSelected: true,
        isButton: true,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    await tapKey(tester, 'manageNext_2');
    expect(s.groups.onServer(id)!.nextMemberId, 'friend-$id-Alex');
    await tapKey(tester, 'manageNext_0');
    expect(s.groups.onServer(id)!.nextMemberId, isNull);
    handle.dispose();
  });

  group('leaving', () {
    Future<void> leave(WidgetTester tester, {required String body}) async {
      await tapKey(tester, 'manageLeave');
      expect(tester.widget<Text>(byKey('groupsConfirmBody')).data, body);
      await confirm(tester);
      expect(s.calls, ['left']);
      expect(s.groups.inGroups(me()!), isEmpty);
      expect(s.groups.keptCodes, isEmpty);
    }

    testWidgets("a group they don't run, their only one", (tester) async {
      await s.pump(tester, s.manageGroup(await joined()));
      await leave(
        tester,
        body:
            "Your stones leave this group at once. It's your only group, so "
            "your stones and waves are deleted from Steady's server. Your "
            'days in Steady stay. You can rejoin with an invite.',
      );
    });

    testWidgets('one they run says who takes over, the pick first', (
      tester,
    ) async {
      final id = await running();
      await s.groups.makeInvite(id);
      await s.manage.setNextMember(id, 'friend-$id-Alex');
      await s.pump(tester, s.manageGroup(id));
      await tapKey(tester, 'manageLeave');
      expect(find.textContaining('Alex will run it'), findsOneWidget);
      await confirm(tester);
      expect(s.groups.onServer(id)!.runner, 'friend-$id-Alex');
      expect(s.groups.keptCodes, isEmpty);
    });

    testWidgets('the last one in it deletes it', (tester) async {
      await s.member();
      final id = (await s.started()).id;
      await s.pump(tester, s.manageGroup(id));
      expect(byKey('manageNext'), findsNothing);
      await leave(
        tester,
        body:
            "You're the only one here, so the group is deleted. It's your "
            "only group, so your stones and waves are deleted from Steady's "
            'server. Your days in Steady stay.',
      );
      expect(s.groups.onServer(id), isNull);
    });

    testWidgets('Cancel stays', (tester) async {
      await s.pump(tester, s.manageGroup(await joined()));
      await tapKey(tester, 'manageLeave');
      await tapKey(tester, 'groupsConfirmCancel');
      expect(s.calls, isEmpty);
      expect(s.groups.calls, isNot(contains('leaveGroup')));
    });
  });

  group('a report', () {
    testWidgets('of a person: one of four reasons, nothing to type, sent '
        'once', (tester) async {
      await s.pump(tester, s.manageGroup(await joined()));
      await tapKey(tester, 'managePerson_0');
      expect(find.byType(TextField), findsNothing);
      expect(enabled(tester, 'groupReportSend'), isFalse);
      for (final reason in [
        'Offensive name',
        'Pretending to be someone',
        'Bothering me',
        'Something else',
      ]) {
        expect(find.text(reason), findsOneWidget);
      }
      await tapKey(tester, 'groupReport_impersonation');
      await tapKey(tester, 'groupReportSend');
      expect(find.text("Sent. We'll look within 2 days."), findsOneWidget);
      expect(byKey('groupReportSend'), findsNothing);
      expect(s.manage.reports, {
        ('friend-group-1-0', GroupReportReason.impersonation),
      });
    });

    testWidgets("of the group's name", (tester) async {
      final id = await joined();
      await s.pump(tester, s.manageGroup(id));
      await tapKey(tester, 'manageReportGroup');
      expect(find.text(GroupsManageCopy.reportGroupHint), findsOneWidget);
      await tapKey(tester, 'groupReport_offensiveName');
      await tapKey(tester, 'groupReportSend');
      expect(s.manage.reports, {(id, GroupReportReason.offensiveName)});
    });

    for (final failure in everyGroupsFailure) {
      testWidgets('that fails can be sent again: ${failure.runtimeType}', (
        tester,
      ) async {
        await s.pump(tester, s.manageGroup(await joined()));
        await tapKey(tester, 'managePerson_0');
        await tapKey(tester, 'groupReport_other');
        s.groups.failNext = failure;
        await tapKey(tester, 'groupReportSend');
        expect(byKey('groupReportProblem'), findsOneWidget);
        expect(find.text(GroupsManageCopy.problem(failure)), findsOneWidget);
        await tapKey(tester, 'groupReportSend');
        expect(byKey('groupReportSent'), findsOneWidget);
      });
    }
  });

  testWidgets('while a change is being sent: the bar, and nothing else '
      'answers, back included', (tester) async {
    final id = await running();
    await s.groups.makeInvite(id);
    await s.pump(tester, s.manageGroup(id));
    final hold = s.groups.holdNext = Completer<void>();
    await tester.ensureVisible(byKey('manageInviteOff'));
    await tester.pumpAndSettle();
    await tester.tap(byKey('manageInviteOff'));
    await tester.tap(byKey('manageInviteOff'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SteadyProgressBar), findsOneWidget);
    for (final key in [
      'manageInviteOff',
      'manageInviteFriends',
      'manageLeave',
      'manageYourNameSave',
      'manageGroupNameSave',
    ]) {
      expect(enabled(tester, key), isFalse, reason: key);
    }
    expect(rowAnswers(tester, 'manageAway_1'), isFalse);
    expect(rowAnswers(tester, 'manageNext_1'), isFalse);
    await tester.tap(byKey('groupsBack'));
    expect(s.calls, isEmpty);
    hold.complete();
    await tester.pumpAndSettle();
    expect(s.groups.calls.where((c) => c == 'turnOffInvite'), hasLength(1));
    expect(enabled(tester, 'manageLeave'), isTrue);
  });

  test('every failure is covered', expectEveryFailureListed);

  for (final failure in everyGroupsFailure) {
    testWidgets('on opening: ${failure.runtimeType}', (tester) async {
      final id = await joined();
      s.groups.failNext = failure;
      await s.pump(tester, s.manageGroup(id));
      switch (failure) {
        case GroupsBannedFailure():
          expect(find.text('K7QM-2XRD'), findsOneWidget);
        case GroupsNotAMemberFailure():
          await tapKey(tester, 'groupSeeGroups');
          expect(s.calls, ['left']);
        case GroupsConsentNotGivenFailure():
          expect(find.text(failure.message), findsOneWidget);
          await tapKey(tester, 'groupsSeeShared');
          expect(s.calls, ['consent']);
          expect(byKey('manageGroup'), findsOneWidget);
        case _:
          expect(find.text(GroupsCopy.problem(failure)), findsOneWidget);
          await tapKey(tester, 'groupsTryAgain');
          expect(byKey('manageGroup'), findsOneWidget);
      }
    });

    testWidgets('on a change: ${failure.runtimeType}', (tester) async {
      final id = await running();
      await s.groups.makeInvite(id);
      await s.pump(tester, s.manageGroup(id));
      s.groups.failNext = failure;
      await tapKey(tester, 'manageInviteOff');
      // It didn't happen, and it's said, unless it's the question.
      expect(s.groups.onServer(id)!.invite, isNotNull);
      if (failure is GroupsConfirmInactivityFailure) return;
      expect(byKey('manageProblem'), findsOneWidget);
      expect(find.text(GroupsManageCopy.problem(failure)), findsOneWidget);
      await tapKey(tester, 'manageInviteOff');
      expect(s.groups.onServer(id)!.invite, isNull);
    });
  }

  testWidgets('they stopped running it meanwhile: it says so and shows what '
      'they can do now', (tester) async {
    final id = await running();
    await s.pump(tester, s.manageGroup(id));
    s.groups.onServer(id)!.runner = 'friend-$id-Sam';
    await tapKey(tester, 'manageAway_1');
    expect(find.text("You don't run this group any more."), findsOneWidget);
    expect(byKey('manageAway'), findsNothing);
    expect(byKey('manageLeave'), findsOneWidget);
  });

  testWidgets("taken out meanwhile: it says they're not in it, never who did "
      'it', (tester) async {
    final id = await joined();
    await s.pump(tester, s.manageGroup(id));
    s.groups.takeOut(id, me()!);
    await tapKey(tester, 'managePerson_0');
    await tapKey(tester, 'groupsBack');
    s.container.invalidate(myGroupsProvider);
    await tester.pumpAndSettle();
    expect(find.text("You're no longer in this group."), findsOneWidget);
    await tapKey(tester, 'groupSeeGroups');
    expect(s.calls, ['left']);
  });

  testWidgets('a cold start without consent sends nothing', (tester) async {
    final id = await running();
    s.withoutConsent();
    final before = s.members.requests;
    await s.pump(tester, s.manageGroup(id));
    expect(byKey('groupsSeeShared'), findsOneWidget);
    expect(s.members.requests, before);
  });

  for (final scale in [2.0, 3.0]) {
    testWidgets('fits at $scale times the text size', (tester) async {
      final id = await running();
      await s.groups.makeInvite(id);
      await s.pump(tester, s.manageGroup(id), textScale: scale);
      await tapKey(tester, 'manageLeave');
      expect(tester.takeException(), isNull);
      await tapKey(tester, 'groupsConfirmCancel');
      await tapKey(tester, 'managePerson_1');
      await tapKey(tester, 'manageRemove');
      await tapKey(tester, 'groupsConfirm');
      expect(tester.takeException(), isNull);
      expect(s.groups.onServer(id)!.members, hasLength(2));
    });
  }

  testWidgets('VoiceOver: one label a person, and 44 px targets', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final id = await running();
    await s.pump(tester, s.manageGroup(id));
    await tester.ensureVisible(byKey('managePerson_1'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(byKey('managePerson_0')),
      isSemantics(label: 'Maya\nYou · Runs this group', hasTapAction: false),
    );
    expect(
      tester.getSemantics(byKey('managePerson_1')),
      isSemantics(label: 'Sam', isButton: true, hasTapAction: true),
    );
    for (final row in tester.widgetList<GroupsRow>(find.byType(GroupsRow))) {
      expect(
        tester.getSize(find.byWidget(row)).height,
        greaterThanOrEqualTo(44),
      );
    }
    handle.dispose();
  });
}
