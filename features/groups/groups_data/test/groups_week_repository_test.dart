import 'dart:convert';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_data/testing/groups_week_repository_contract.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_domain/testing.dart';

import 'helpers/fake_groups_server.dart';
import 'helpers/fake_groups_week.dart';
import 'helpers/groups_harnesses.dart';

class _Hosted implements GroupsWeekHarness {
  _Hosted() {
    server = FakeGroupsWeek(base.server);
  }

  @override
  final HostedGroupsHarness base = HostedGroupsHarness();
  late final FakeGroupsWeek server;
  @override
  late final HostedGroupsWeekRepository repository = HostedGroupsWeekRepository(
    client: base.client,
    store: base.store,
  );

  @override
  void setStones(String memberId, Map<DateTime, GroupStone> stones) {
    server.wholeWeek.add(memberId);
    server.stones[memberId] = {
      for (final MapEntry(:key, :value) in stones.entries)
        groupsDay(key): value.name,
    };
  }

  @override
  void setJoined(String groupId, String memberId, DateTime day) =>
      server.joinedOn[(groupId, memberId)] = groupsDay(day);
  @override
  void friendWaves({
    required String from,
    required String to,
    required DateTime day,
    WaveExtra? extra,
  }) => server.waves[(from, to, groupsDay(day))] = extra?.id;
  @override
  int wavesFrom(String memberId) =>
      server.waves.keys.where((w) => w.$1 == memberId).length;
  @override
  WaveExtra? sentWith({
    required String from,
    required String to,
    required DateTime day,
  }) => WaveExtra.fromId(server.waves[(from, to, groupsDay(day))]);
}

class _InMemory implements GroupsWeekHarness {
  @override
  final InMemoryGroupsHarness base = InMemoryGroupsHarness();
  @override
  late final InMemoryGroupsWeekRepository repository =
      InMemoryGroupsWeekRepository(base.repository);

  @override
  void setStones(String memberId, Map<DateTime, GroupStone> stones) =>
      repository.stones[memberId] = stones;
  @override
  void setJoined(String groupId, String memberId, DateTime day) =>
      repository.joinedOn[(groupId: groupId, memberId: memberId)] = day;
  @override
  void friendWaves({
    required String from,
    required String to,
    required DateTime day,
    WaveExtra? extra,
  }) => repository.friendWaves(from: from, to: to, day: day, extra: extra);
  @override
  int wavesFrom(String memberId) => repository.wavesFrom(memberId);
  @override
  WaveExtra? sentWith({
    required String from,
    required String to,
    required DateTime day,
  }) => repository.sentWith(from: from, to: to, day: day);
}

void main() {
  group('hosted', () => runGroupsWeekRepositoryContractTests(_Hosted.new));
  group('in memory', () => runGroupsWeekRepositoryContractTests(_InMemory.new));

  final friday = DateTime(2026, 12, 18);

  Future<(_Hosted, String)> withGroup() async {
    final h = _Hosted();
    await h.base.members.createMember('Maya');
    final joined = await h.base.repository.joinGroup(
      h.base.addFriendsGroup('Crew'),
    );
    h.base.server.sent.clear();
    return (h, (joined as Ok<FriendGroup>).value.id);
  }

  test('what is sent, exactly: IDs in the body, only a day in a URL', () async {
    final (h, crew) = await withGroup();
    final sam = h.base.server.byId(crew).members.first;
    await h.repository.sendWeek(
      StoneWeek(
        start: friday,
        stones: {
          friday: GroupStone.logged,
          DateTime(2026, 12, 20): GroupStone.partial,
        },
      ),
    );
    await h.repository.week(crew, friday);
    await h.repository.wave(sam, friday);
    await h.repository.wave(sam, friday, extra: WaveLine.thankYou);
    await h.repository.waves(friday);
    expect(
      [
        for (final (:request, :body) in h.base.server.sent)
          (
            request.method,
            request.url.toString().replaceFirst(
              'https://proxy.example.com',
              '',
            ),
            body.isEmpty ? null : jsonDecode(body),
          ),
      ].toString(),
      [
        (
          'PUT',
          '/api/groups/stones',
          {
            'start': '2026-12-18',
            'days': {'2026-12-18': 'logged', '2026-12-20': 'partial'},
            'wholeWeek': true,
          },
        ),
        ('POST', '/api/groups/week', {'groupId': crew, 'start': '2026-12-18'}),
        ('POST', '/api/groups/waves', {'memberId': sam, 'day': '2026-12-18'}),
        (
          'POST',
          '/api/groups/waves',
          {'memberId': sam, 'day': '2026-12-18', 'with': 'line.thank-you'},
        ),
        ('GET', '/api/groups/waves?day=2026-12-18', null),
      ].toString(),
    );
  });

  test('answers that are not what the README says are a server '
      'failure', () async {
    final (h, crew) = await withGroup();
    for (final answer in [
      const <String, Object?>{},
      {'start': '2026-02-30', 'members': <Object?>[]},
      {
        'start': '2026-12-18',
        'members': [
          {'memberId': 'a'},
        ],
      },
    ]) {
      h.base.server.next = () => FakeGroupsServer.answer(200, answer);
      expect(
        await h.repository.week(crew, friday),
        isA<Err<GroupWeek>>().having(
          (e) => e.failure,
          'failure',
          isA<GroupsServerFailure>(),
        ),
      );
    }
    h.base.server.next = () => FakeGroupsServer.answer(200, {
      'waves': [1],
    });
    expect(await h.repository.waves(friday), isA<Err<List<GroupWave>>>());
  });

  test('a stone of a kind this app does not know reads as no stone', () {
    final week = groupWeekFromJson({
      'start': '2026-12-18',
      'members': [
        {
          'memberId': 'a',
          'name': 'Sam',
          'days': {
            '2026-12-18': 'skipped',
            '2026-12-19': 'logged',
            'soon': 'logged',
          },
        },
      ],
    });
    expect(week!.people.single.stones, {
      DateTime(2026, 12, 19): GroupStone.logged,
    });
  });

  test('something this version does not know, or not even an ID, is a plain '
      'wave', () {
    for (final extra in [
      'sticker.from-later',
      'line.from-later',
      '',
      3,
      null,
    ]) {
      final waves = groupWavesFromJson({
        'waves': [
          {
            'memberId': 'a',
            'name': 'Sam',
            'groupIds': ['crew'],
            'with': extra,
          },
        ],
      }, friday);
      expect(waves!.single.extra, isNull, reason: '$extra');
    }
  });

  test('days survive the wire', () {
    for (final day in [friday, DateTime(2027), DateTime(2028, 2, 29)]) {
      expect(groupDayFromWire(groupsDay(day)), day);
    }
    for (final bad in ['2026-2-3', '2026-02-30', '', null, 5]) {
      expect(groupDayFromWire(bad), isNull);
    }
  });
}
