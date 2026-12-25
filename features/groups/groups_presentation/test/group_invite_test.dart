import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers/groups_harness.dart';

void main() {
  late GroupsScreens s;
  late FriendGroup crew;
  setUp(() async {
    s = GroupsScreens();
    await s.member();
    crew = await s.started();
  });

  Future<GroupInvite> current() async =>
      (await s.groups.invite(crew.id) as Ok<GroupInvite>).value;

  testWidgets('the first look makes a code; share, copy and '
      'done', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await s.pump(
      tester,
      s.invite(crew.id, appStoreUrl: Uri.parse('https://example.com/app')),
    );
    final code = (await current()).displayCode;
    expect(find.text('Crew'), findsOneWidget);
    expect(find.text(code), findsOneWidget);
    expect(
      find.text('Works for 7 days, until the group is full.'),
      findsOneWidget,
    );
    expect(find.text(GroupsCopy.anyone), findsOneWidget);

    await tapKey(tester, 'groupInviteShare');
    expect(s.shared.single, contains(code));
    expect(s.shared.single, contains('https://example.com/app'));
    // Nobody's name goes into a message.
    expect(s.shared.single, isNot(contains('Crew')));
    expect(s.shared.single, isNot(contains('Maya')));

    await tapKey(tester, 'groupInviteCopy');
    expect(copied, code);
    expect(find.text('Copied'), findsOneWidget);

    await tapKey(tester, 'groupInviteDone');
    expect(s.calls, ['done']);
  });

  testWidgets('with no App Store link known, the code is still '
      'shared', (tester) async {
    await s.pump(tester, s.invite(crew.id));
    await tapKey(tester, 'groupInviteShare');
    expect(s.shared.single, contains((await current()).displayCode));
    expect(s.shared.single, isNot(contains('null')));
  });

  testWidgets('opened again, it shows the same code, and how long is '
      'left', (tester) async {
    final first = await current();
    s.now = DateTime.now().add(const Duration(days: 5));
    await s.pump(tester, s.invite(crew.id));
    expect(find.text(first.displayCode), findsOneWidget);
    expect(
      find.text('Works for 2 days, until the group is full.'),
      findsOneWidget,
    );
    expect(s.groups.calls.where((c) => c == 'makeInvite'), hasLength(1));
  });

  testWidgets("a working code this iPhone doesn't have is replaced only by "
      'choice', (tester) async {
    final first = await current();
    s.groups.forgetKeptCodes();
    await s.pump(tester, s.invite(crew.id));
    expect(find.text(GroupsCopy.replaceWarning), findsOneWidget);
    expect(s.groups.calls.where((c) => c == 'makeInvite'), hasLength(1));
    await tapKey(tester, 'groupInviteReplace');
    final next = await current();
    expect(next.code, isNot(first.code));
    expect(find.text(next.displayCode), findsOneWidget);
  });

  testWidgets("a new code that can't be made: trying again is safe", (
    tester,
  ) async {
    await current();
    s.groups.forgetKeptCodes();
    await s.pump(tester, s.invite(crew.id));
    s.groups.failNext = const GroupsOfflineFailure();
    await tapKey(tester, 'groupInviteReplace');
    await tapKey(tester, 'groupsTryAgain');
    // The old one still works, so it asks again.
    expect(byKey('groupInviteElsewhere'), findsOneWidget);
    expect(s.groups.calls.where((c) => c == 'makeInvite'), hasLength(2));
  });

  testWidgets("a share sheet that doesn't open says so", (tester) async {
    s.shareWorks = false;
    await s.pump(tester, s.invite(crew.id));
    await tapKey(tester, 'groupInviteShare');
    expect(find.text(GroupsCopy.shareFailed), findsOneWidget);
  });

  test('every failure is covered', expectEveryFailureListed);

  for (final failure in everyGroupsFailure) {
    testWidgets('${failure.runtimeType}', (tester) async {
      s.members.requestFailure = failure;
      await s.pump(tester, s.invite(crew.id));
      expect(byKey('groupInviteCode'), findsNothing);
      expect(byKey('groupInviteShare'), findsNothing);
      switch (failure) {
        case GroupsBannedFailure():
          expect(byKey('groupsBanned'), findsOneWidget);
          return;
        case GroupsInviteElsewhereFailure():
          expect(byKey('groupInviteReplace'), findsOneWidget);
          return;
        case GroupsNotRunnerFailure() ||
            GroupsNotInGroupFailure() ||
            GroupsNotAMemberFailure():
          expect(find.text(failure.message), findsOneWidget);
          expect(byKey('groupsTryAgain'), findsNothing);
          await tapKey(tester, 'groupInviteDone');
          expect(s.calls, ['done']);
          return;
        case _:
          expect(find.text(GroupsCopy.problem(failure)), findsOneWidget);
      }
      s.members.requestFailure = null;
      await tapKey(
        tester,
        failure is GroupsConsentNotGivenFailure
            ? 'groupsSeeShared'
            : 'groupsTryAgain',
      );
      expect(byKey('groupInviteCode'), findsOneWidget);
    });
  }

  testWidgets('fits at three times the text size, the code on one '
      'line', (tester) async {
    await s.pump(tester, s.invite(crew.id), textScale: 3);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'groupInviteShare');
    expect(s.shared, hasLength(1));
  });

  testWidgets('VoiceOver spells the code out', (tester) async {
    final semantics = tester.ensureSemantics();
    await s.pump(tester, s.invite(crew.id));
    final spelled = (await current()).code.split('').join(' ');
    expect(find.bySemanticsLabel('Invite code: $spelled'), findsOneWidget);
    semantics.dispose();
  });
}
