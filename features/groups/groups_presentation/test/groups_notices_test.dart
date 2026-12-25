import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers/groups_harness.dart';

/// What someone is told about their groups, at the top of the tab (#412).
void main() {
  late GroupsScreens s;
  setUp(() => s = GroupsScreens());

  String me() => s.members.names.keys.first;

  /// Crew, which they run with Sam, and Hikers, which Alex runs.
  Future<void> twoGroups() async {
    await s.member();
    final crew = await s.started();
    s.groups.friendJoins(crew.id, 'Sam');
    await s.groups.joinGroup(
      s.groups.addFriendsGroup('Hikers', people: ['Alex']),
    );
  }

  Future<void> readAgain(WidgetTester tester) async {
    s.container.invalidate(myGroupsProvider);
    await tester.pumpAndSettle();
  }

  /// Opens the app afresh: what was read in memory is gone.
  Future<void> relaunch(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    s = GroupsScreens.over(s);
    await s.pump(tester, s.home());
  }

  testWidgets('nothing to say: nothing shown', (tester) async {
    await twoGroups();
    await s.pump(tester, s.home());
    expect(byKey('groupsNoticeAction'), findsNothing);
  });

  testWidgets("left for being away: said once, and the server's told", (
    tester,
  ) async {
    await twoGroups();
    s.groups.takeOutForBeingAway('group-2', me());
    await s.pump(tester, s.home());
    expect(byKey('groupsNoticeLeft_group-2'), findsOneWidget);
    expect(find.text('Hikers'), findsOneWidget);
    expect(
      find.text(
        "You haven't opened Steady in 2 months, so you're no longer in this "
        'group. You can rejoin with an invite.',
      ),
      findsOneWidget,
    );
    await tapKey(tester, 'groupsNoticeAction');
    expect(byKey('groupsNoticeLeft_group-2'), findsNothing);
    expect(s.groups.leftGroups, isEmpty);
    await relaunch(tester);
    expect(byKey('groupsNoticeLeft_group-2'), findsNothing);
  });

  testWidgets("if the server couldn't be told, it stays read until the next "
      'launch, then shows again', (tester) async {
    await twoGroups();
    s.groups.takeOutForBeingAway('group-2', me());
    await s.pump(tester, s.home());
    s.groups.failNext = const GroupsOfflineFailure();
    await tapKey(tester, 'groupsNoticeAction');
    await readAgain(tester);
    expect(byKey('groupsNoticeLeft_group-2'), findsNothing);
    await relaunch(tester);
    expect(byKey('groupsNoticeLeft_group-2'), findsOneWidget);
  });

  testWidgets('left for being away from the only group: above the way back '
      'in, and not said twice', (tester) async {
    await s.member();
    await s.groups.joinGroup(s.groups.addFriendsGroup('Hikers'));
    s.groups.takeOutForBeingAway('group-1', me());
    await s.pump(tester, s.home(groupId: 'group-1'));
    expect(byKey('groupsNoticeLeft_group-1'), findsOneWidget);
    expect(byKey('groupsHaveCode'), findsOneWidget);
    expect(find.text("You're no longer in this group."), findsNothing);
  });

  testWidgets('they run it now: said once', (tester) async {
    await twoGroups();
    s.groups.goes('group-2', 'friend-group-2-0');
    await s.pump(tester, s.home());
    expect(find.text('You run this group now.'), findsOneWidget);
    await tapKey(tester, 'groupsNoticeAction');
    expect(find.text('You run this group now.'), findsNothing);
    expect(s.groups.onServer('group-2')!.tookOver, isFalse);
  });

  testWidgets('their name was changed: it stays until they choose another', (
    tester,
  ) async {
    await twoGroups();
    s.groups.resetName(me());
    await s.pump(tester, s.home());
    expect(find.text(GroupsManageCopy.nameReset), findsOneWidget);
    await tapKey(tester, 'groupsNoticeAction');
    expect(s.calls, ['manage group-1']);
    await s.members.renameMember('Mai');
    await readAgain(tester);
    expect(find.text(GroupsManageCopy.nameReset), findsNothing);
  });

  testWidgets("a group's name was changed: only whoever runs it is asked", (
    tester,
  ) async {
    await twoGroups();
    s.groups.onServer('group-1')!.nameReset = true;
    s.groups.onServer('group-2')!.nameReset = true;
    await s.pump(tester, s.home());
    expect(byKey('groupsNoticeGroupReset_group-1'), findsOneWidget);
    expect(byKey('groupsNoticeGroupReset_group-2'), findsNothing);
    await tapKey(tester, 'groupsNoticeAction');
    expect(s.calls, ['manage group-1']);
    await s.manage.renameGroup('group-1', 'Kind');
    await readAgain(tester);
    expect(byKey('groupsNoticeAction'), findsNothing);
  });

  testWidgets('taken out by someone: said once, never by whom', (tester) async {
    await twoGroups();
    await s.pump(tester, s.home());
    s.groups.takeOut('group-2', me());
    await readAgain(tester);
    expect(byKey('groupsNoticeGone_group-2'), findsOneWidget);
    expect(find.text("You're no longer in this group."), findsOneWidget);
    expect(find.textContaining('Alex'), findsNothing);
    await readAgain(tester);
    expect(byKey('groupsNoticeGone_group-2'), findsOneWidget);
    await tapKey(tester, 'groupsNoticeAction');
    await readAgain(tester);
    expect(byKey('groupsNoticeGone_group-2'), findsNothing);
  });

  testWidgets("leaving yourself isn't news", (tester) async {
    await twoGroups();
    await s.pump(tester, s.home());
    final manage = s.container.listen(
      manageGroupControllerProvider('group-2').notifier,
      (_, _) {},
    );
    addTearDown(manage.close);
    expect(await manage.read().leaveGroup(), isTrue);
    await tester.pumpAndSettle();
    expect(byKey('groupsRow_1'), findsNothing);
    expect(byKey('groupsNoticeAction'), findsNothing);
  });

  testWidgets('several at once fit at three times the text size', (
    tester,
  ) async {
    await twoGroups();
    s.groups
      ..resetName(me())
      ..onServer('group-1')!.nameReset = true
      ..takeOutForBeingAway('group-2', me());
    await s.pump(tester, s.home(), textScale: 3);
    expect(byKey('groupsNoticeAction'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });
}
