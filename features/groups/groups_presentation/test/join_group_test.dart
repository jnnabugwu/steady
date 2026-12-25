import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers/groups_harness.dart';

void main() {
  late GroupsScreens s;
  setUp(() => s = GroupsScreens());

  Future<void> join(WidgetTester tester, String code) async {
    await type(tester, 'joinGroupCode', code);
    await type(tester, 'joinGroupYourName', 'Maya');
    await tapKey(tester, 'joinGroupJoin');
  }

  testWidgets('a code pasted in any shape joins the group', (tester) async {
    final code = s.groups.addFriendsGroup('Hikers', people: ['Sam', 'Alex']);
    await s.pump(tester, s.join());
    expect(enabled(tester, 'joinGroupJoin'), isFalse);
    await join(
      tester,
      ' ${code.substring(0, 4).toLowerCase()}-${code.substring(4)} ',
    );
    expect(s.calls, ['joined group-1']);
    expect(s.members.names.values, ['Sam', 'Alex', 'Maya']);
  });

  testWidgets("a link's code is filled in, and nothing joins without a "
      'tap', (tester) async {
    final code = s.groups.addFriendsGroup('Hikers');
    await s.pump(tester, s.join(code: code));
    expect(find.text(code), findsOneWidget);
    expect(enabled(tester, 'joinGroupJoin'), isFalse);
    await type(tester, 'joinGroupYourName', 'Maya');
    expect(s.calls, isEmpty);
    expect(s.groups.calls, isNot(contains('joinGroup')));
    await tapKey(tester, 'joinGroupJoin');
    expect(s.calls, ['joined group-1']);
  });

  testWidgets("another link's code replaces a wrong one and what was said "
      'about it, and no code keeps what was typed', (tester) async {
    final code = s.groups.addFriendsGroup('Hikers');
    final invalid = find.text(const GroupsInviteInvalidFailure().message);
    await s.pump(tester, s.join(code: 'WWWW-WWWW'));
    await type(tester, 'joinGroupYourName', 'Maya');
    await tapKey(tester, 'joinGroupJoin');
    expect(invalid, findsOneWidget);

    await s.show(tester, s.join(code: code));
    expect(find.text(code), findsOneWidget);
    expect(find.text('Maya'), findsOneWidget);
    expect(invalid, findsNothing);

    await s.show(tester, s.join());
    expect(find.text(code), findsOneWidget);
    await tapKey(tester, 'joinGroupJoin');
    expect(s.calls, ['joined group-1']);
  });

  testWidgets("a code for a group they're already in opens it", (tester) async {
    await s.member();
    final code = s.groups.addFriendsGroup('Hikers');
    await s.groups.joinGroup(code);
    await s.pump(tester, s.join());
    await type(tester, 'joinGroupCode', code);
    await tapKey(tester, 'joinGroupJoin');
    expect(s.calls, ['joined group-1']);
  });

  testWidgets('consent comes first: "Not now" leaves, with nothing asked or '
      'sent', (tester) async {
    s
      ..withoutConsent()
      ..agrees = false;
    await s.pump(tester, s.join());
    expect(s.calls, ['consent', 'back']);
    expect(find.byType(TextField), findsNothing);
    expect(s.members.requests, 0);
  });

  testWidgets("at the limit, that's said before a code is asked for, with "
      "the server's number", (tester) async {
    s.groups.groupLimit = 2;
    await s.member();
    await s.started('One');
    await s.started('Two');
    await s.pump(tester, s.join());
    expect(find.text("You're in two groups"), findsOneWidget);
    expect(find.text(GroupsCopy.limitJoin), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets("text that can't be a code sends nothing, so it makes no "
      'member', (tester) async {
    await s.pump(tester, s.join());
    await join(tester, 'K7QM');
    expect(find.text(const GroupsInviteInvalidFailure().message), findsOne);
    expect(s.members.requests, 0);
    expect(s.members.names, isEmpty);
  });

  testWidgets('a wrong code, then a right one: one member', (tester) async {
    final code = s.groups.addFriendsGroup('Hikers');
    await s.pump(tester, s.join());
    await join(tester, 'WWWW-WWWW');
    expect(s.calls, isEmpty);
    await join(tester, code);
    expect(s.calls, ['joined group-1']);
    expect(s.members.names.values, ['Sam', 'Maya']);
  });

  testWidgets('a full group says so, and that the code can work '
      'later', (tester) async {
    final code = s.groups.addFriendsGroup(
      'Hikers',
      people: [for (var i = 0; i < 8; i++) 'Friend $i'],
    );
    await s.pump(tester, s.join());
    await join(tester, code);
    expect(find.textContaining('This group is full.'), findsOneWidget);
    expect(find.textContaining(GroupsCopy.fullLater), findsOneWidget);
  });

  test('every failure is covered', expectEveryFailureListed);

  for (final failure in everyGroupsFailure) {
    testWidgets('on opening: ${failure.runtimeType}', (tester) async {
      await s.member();
      s.groups.failNext = failure;
      await s.pump(tester, s.join());
      switch (failure) {
        case GroupsBannedFailure():
          expect(byKey('groupsBanned'), findsOneWidget);
          expect(find.byType(TextField), findsNothing);
        case GroupsLimitFailure():
          expect(byKey('groupsLimit'), findsOneWidget);
        case GroupsNotAMemberFailure():
          expect(byKey('joinGroupForm'), findsOneWidget);
        case GroupsConsentNotGivenFailure():
          await tapKey(tester, 'groupsSeeShared');
          expect(byKey('joinGroupForm'), findsOneWidget);
        case _:
          expect(find.text(GroupsCopy.problem(failure)), findsOneWidget);
          await tapKey(tester, 'groupsTryAgain');
          expect(byKey('joinGroupForm'), findsOneWidget);
      }
    });

    testWidgets('on Join: ${failure.runtimeType}', (tester) async {
      final code = s.groups.addFriendsGroup('Hikers');
      await s.pump(tester, s.join());
      s.groups.failNext = failure;
      await join(tester, code);
      switch (failure) {
        case GroupsBannedFailure():
          expect(byKey('groupsBanned'), findsOneWidget);
          expect(find.byType(TextField), findsNothing);
        case GroupsLimitFailure():
          expect(find.text("You're in three groups"), findsOneWidget);
        case _:
          expect(
            find.textContaining(GroupsCopy.problem(failure)),
            findsOneWidget,
          );
          await tapKey(tester, 'joinGroupJoin');
          expect(s.calls, ['joined group-1']);
          expect(
            s.members.names.values.where((name) => name == 'Maya'),
            hasLength(1),
          );
      }
    });
  }

  testWidgets('fits at three times the text size', (tester) async {
    final code = s.groups.addFriendsGroup('Hikers');
    await s.pump(tester, s.join(), textScale: 3);
    await join(tester, 'WWWW-WWWW');
    expect(tester.takeException(), isNull);
    await join(tester, code);
    expect(s.calls, ['joined group-1']);
  });

  for (final (key, failure) in [
    ('groupsLimit', const GroupsLimitFailure(groupLimit: 3)),
    ('groupsBanned', const GroupsBannedFailure(appealCode: 'K7QM-2XRD')),
  ]) {
    testWidgets('$key fits at three times the text size', (tester) async {
      await s.member();
      s.groups.failNext = failure;
      await s.pump(tester, s.join(), textScale: 3);
      expect(tester.takeException(), isNull);
      expect(byKey(key), findsOneWidget);
    });
  }
}
