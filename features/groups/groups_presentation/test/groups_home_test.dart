import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/groups_harness.dart';

void main() {
  late GroupsScreens s;
  setUp(() => s = GroupsScreens());

  testWidgets('in no group: what a group is, and both ways in, with nothing '
      'sent', (tester) async {
    s.withoutConsent();
    await s.pump(tester, s.home());
    expect(find.byType(SteadyTortoise), findsOneWidget);
    expect(find.text('Stack with friends'), findsOneWidget);
    expect(find.text(GroupsCopy.intro), findsOneWidget);
    await tapKey(tester, 'groupsStart');
    await tapKey(tester, 'groupsHaveCode');
    expect(s.calls, ['start', 'join']);
    expect(s.members.requests, 0);
    // A tab has nowhere to go back to.
    expect(byKey('groupsBack'), findsNothing);
  });

  testWidgets('in groups: each opens, with who runs it', (tester) async {
    await s.member();
    await s.started();
    await s.groups.joinGroup(
      s.groups.addFriendsGroup('Hikers', people: ['Sam', 'Alex']),
    );
    await s.pump(tester, s.home());
    expect(find.text('Just you so far · You run it'), findsOneWidget);
    expect(find.text('3 people'), findsOneWidget);
    await tapKey(tester, 'groupsRow_1');
    await tapKey(tester, 'groupsStart');
    expect(s.calls, ['group group-2', 'start']);
  });

  testWidgets('a group started since shows up', (tester) async {
    await s.pump(tester, s.home());
    await s.member();
    await s.started();
    s.container.invalidate(myGroupsProvider);
    await tester.pumpAndSettle();
    expect(find.text('Crew'), findsOneWidget);
  });

  testWidgets("already in groups, but consent isn't on this iPhone: nothing "
      'is sent until they agree, then their groups load', (tester) async {
    await s.member();
    await s.started();
    s.withoutConsent();
    final before = s.members.requests;
    await s.pump(tester, s.home());
    expect(byKey('groupsStart'), findsNothing);
    expect(s.members.requests, before);
    await tapKey(tester, 'groupsSeeShared');
    expect(find.text('Crew'), findsOneWidget);
  });

  test('every failure is covered', expectEveryFailureListed);

  for (final failure in everyGroupsFailure) {
    testWidgets('${failure.runtimeType}', (tester) async {
      await s.member();
      await s.started();
      s.groups.failNext = failure;
      await s.pump(tester, s.home());
      switch (failure) {
        case GroupsBannedFailure():
          expect(find.text("You can't use Groups anymore"), findsOneWidget);
          expect(byKey('groupsStart'), findsNothing);
          expect(byKey('groupsHaveCode'), findsNothing);
          await tapKey(tester, 'groupsEmailUs');
          expect(s.calls, ['email K7QM-2XRD']);
        case GroupsNotAMemberFailure():
          expect(find.text(failure.message), findsOneWidget);
          await tapKey(tester, 'groupsStart');
          expect(s.calls, ['start']);
        case GroupsConsentNotGivenFailure():
          expect(byKey('groupsSeeShared'), findsOneWidget);
        case _:
          expect(find.text(GroupsCopy.problem(failure)), findsOneWidget);
          await tapKey(tester, 'groupsTryAgain');
          expect(find.text('Crew'), findsOneWidget);
      }
    });
  }

  testWidgets('fits at three times the text size', (tester) async {
    await s.pump(tester, s.home(), textScale: 3);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'groupsHaveCode');
    await s.member();
    await s.started('A long name for a small group of us');
    s.container.invalidate(myGroupsProvider);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'groupsRow_0');
    expect(s.calls, ['join', 'group group-1']);
  });
}
