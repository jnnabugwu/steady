import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';

import 'helpers/groups_harness.dart';

/// What Groups records (#415): once per thing that happened, and nothing
/// when it didn't.
void main() {
  late GroupsScreens s;
  setUp(() => s = GroupsScreens());

  testWidgets('starting a group, once, however many tries it took', (
    tester,
  ) async {
    await s.member();
    await s.pump(tester, s.start());
    await type(tester, 'startGroupYourName', 'Maya');
    await type(tester, 'startGroupName', 'Crew');
    s.groups.failNext = const GroupsOfflineFailure();
    await tapKey(tester, 'startGroupCreate');
    expect(s.analytics.events, isEmpty);
    await tapKey(tester, 'startGroupCreate');
    expect(s.calls, ['started group-1']);
    expect(s.analytics.events, [AnalyticsEvent.groupCreated()]);
  });

  testWidgets('joining with a typed code', (tester) async {
    await s.member();
    final code = s.groups.addFriendsGroup('Hikers');
    await s.pump(tester, s.join());
    await type(tester, 'joinGroupYourName', 'Maya');
    await type(tester, 'joinGroupCode', 'WWWW-WWWW');
    await tapKey(tester, 'joinGroupJoin');
    expect(s.analytics.events, isEmpty);
    await type(tester, 'joinGroupCode', code);
    await tapKey(tester, 'joinGroupJoin');
    expect(s.analytics.events, [
      AnalyticsEvent.groupJoined(how: GroupJoinedWith.code),
    ]);
  });

  testWidgets("joining with a link's code", (tester) async {
    await s.member();
    final code = s.groups.addFriendsGroup('Hikers');
    await s.pump(tester, s.join(code: code));
    await type(tester, 'joinGroupYourName', 'Maya');
    await tapKey(tester, 'joinGroupJoin');
    expect(s.analytics.events, [
      AnalyticsEvent.groupJoined(how: GroupJoinedWith.link),
    ]);
  });

  testWidgets("a code for a group they're already in isn't joining", (
    tester,
  ) async {
    await s.member();
    final code = s.groups.addFriendsGroup('Hikers');
    await s.groups.joinGroup(code);
    await s.pump(tester, s.join(code: code));
    await tapKey(tester, 'joinGroupJoin');
    expect(s.calls, ['joined group-1']);
    expect(s.analytics.events, isEmpty);
  });

  test('leaving, only once it worked', () async {
    addTearDown(s.container.dispose);
    await s.member();
    final group = await s.started();
    final manage = s.container.listen(
      manageGroupControllerProvider(group.id).notifier,
      (_, _) {},
    );
    s.groups.failNext = const GroupsOfflineFailure();
    expect(await manage.read().leaveGroup(), isFalse);
    expect(s.analytics.events, isEmpty);
    expect(await manage.read().leaveGroup(), isTrue);
    expect(s.analytics.events, [AnalyticsEvent.groupLeft()]);
  });

  test('a wave with a line: that it had one, never which', () async {
    addTearDown(s.container.dispose);
    await s.member();
    await s.groups.joinGroup(s.groups.addFriendsGroup('Hikers'));
    final sam = s.members.names.entries.firstWhere((e) => e.value == 'Sam').key;
    await s.container.read(sentWavesProvider.future);
    await s.container
        .read(sentWavesProvider.notifier)
        .waveAt(sam, extra: WaveLine.thankYou);
    expect(s.analytics.events, [
      AnalyticsEvent.waveSent(carried: WaveSentWith.line),
    ]);
  });

  test('a wave, only one that was sent', () async {
    addTearDown(s.container.dispose);
    await s.member();
    await s.groups.joinGroup(s.groups.addFriendsGroup('Hikers'));
    final sam = s.members.names.entries.firstWhere((e) => e.value == 'Sam').key;
    await s.container.read(sentWavesProvider.future);
    final waves = s.container.read(sentWavesProvider.notifier);
    s.weeks.failNext = const GroupsOfflineFailure();
    expect(await waves.waveAt(sam), isA<Err<Unit>>());
    expect(s.analytics.events, isEmpty);
    expect(await waves.waveAt(sam), isA<Ok<Unit>>());
    expect(await waves.waveAt(sam), isNull);
    expect(s.analytics.events, [
      AnalyticsEvent.waveSent(carried: WaveSentWith.nothing),
    ]);
  });
}
