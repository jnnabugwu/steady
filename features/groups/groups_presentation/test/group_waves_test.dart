import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';

import 'helpers/groups_harness.dart';

void main() {
  final today = DateTime(2026, 12, 22);
  final yesterday = DateTime(2026, 12, 21);

  late GroupsScreens s;
  late String me;
  late FriendGroup crew;
  setUp(() async {
    s = GroupsScreens()..now = DateTime(2026, 12, 22, 9);
    await s.member();
    crew = await s.started();
    for (final name in ['Sam', 'Alex']) {
      s.groups.friendJoins(crew.id, name);
    }
    me = (await s.members.memberId() as Ok<String?>).value!;
  });

  String friend(String name) => 'friend-${crew.id}-$name';
  GroupWaves waves() => s.container.read(groupWavesProvider.notifier);
  List<ReceivedWave> shown() => s.container.read(groupWavesProvider);
  void wave(String name, DateTime day) =>
      s.weeks.friendWaves(from: friend(name), to: me, day: day);

  /// A relaunch: the same server and file, nothing else.
  void relaunch() {
    final next = GroupsScreens.over(s)..now = s.now;
    s.container.dispose();
    s = next;
  }

  tearDown(() => s.container.dispose());

  test("reads today's and yesterday's, for friends whose day is "
      'behind', () async {
    wave('Sam', today);
    wave('Alex', yesterday);
    await waves().refreshWaves();
    expect(
      {for (final w in shown()) w.wave.name: w.isToday},
      {'Sam': true, 'Alex': false},
    );
  });

  test('one per friend: today wins over yesterday', () async {
    wave('Sam', yesterday);
    wave('Sam', today);
    await waves().refreshWaves();
    expect(shown().single.isToday, isTrue);
  });

  test('a wave is listed on the day it was noticed and the next, then gone '
      '(#480)', () async {
    void midnight(int day) {
      s.now = DateTime(2026, 12, day, 0, 1);
      s.container.invalidate(groupsTodayProvider);
    }

    wave('Sam', today);
    await waves().refreshWaves();
    expect(shown().single.isToday, isTrue);
    midnight(23);
    // Before and after a read.
    for (final refresh in [false, true]) {
      if (refresh) await waves().refreshWaves();
      expect(shown().single.isToday, isFalse);
      expect(shown().single.noticedOn, today);
    }
    await waves().openWavesIn(crew.id);
    wave('Sam', DateTime(2026, 12, 23));
    await waves().refreshWaves();
    expect(shown().single.opened, isFalse, reason: 'a new wave');
    midnight(24);
    expect(shown(), hasLength(1));
    midnight(25);
    expect(shown(), isEmpty);
    await waves().refreshWaves();
    expect(shown(), isEmpty);
  });

  test("an opened group's wave is still opened after a relaunch; another "
      "group's is not", () async {
    final hikers = await s.started('Hikers');
    s.groups.friendJoins(hikers.id, 'Jo');
    wave('Sam', today);
    s.weeks.friendWaves(from: 'friend-${hikers.id}-Jo', to: me, day: today);
    await waves().refreshWaves();
    await waves().openWavesIn(crew.id);
    Map<String, bool> opened() => {
      for (final w in shown()) w.wave.name: w.opened,
    };
    expect(opened(), {'Sam': true, 'Jo': false});
    relaunch();
    expect(shown(), isEmpty);
    await s.container.read(groupsConsentGivenProvider.future);
    await waves().refreshWaves();
    expect(opened(), {'Sam': true, 'Jo': false});
  });

  test('a group opened while the waves are being read counts', () async {
    wave('Sam', today);
    final reading = waves().refreshWaves();
    await waves().openWavesIn(crew.id);
    await reading;
    expect(shown().single.opened, isTrue);
  });

  test('no name reaches what is kept', () async {
    wave('Sam', today);
    await waves().refreshWaves();
    expect(s.notes.notes.noticed.keys, [friend('Sam')]);
    expect(
      s.notes.notes.noticed.values.single,
      NoticedWave(day: today, noticedOn: today),
    );
  });

  test("a read that fails leaves what's there", () async {
    wave('Sam', today);
    await waves().refreshWaves();
    s.weeks.failNext = const GroupsOfflineFailure();
    await waves().refreshWaves();
    expect(shown(), hasLength(1));
  });

  test('gone when consent is taken back', () async {
    wave('Sam', today);
    await s.container.read(groupsConsentGivenProvider.future);
    await waves().refreshWaves();
    await s.container
        .read(groupsConsentGivenProvider.notifier)
        .withdrawGroupsConsent();
    expect(shown(), isEmpty);
  });

  group('waving', () {
    SentWaves sent() => s.container.read(sentWavesProvider.notifier);
    Future<WavesSent> state() => s.container.read(sentWavesProvider.future);

    test('is once a day, still done after a relaunch, and new '
        'tomorrow', () async {
      await state();
      expect(await sent().waveAt(friend('Sam')), isA<Ok<Unit>>());
      expect(await sent().waveAt(friend('Sam')), isNull);
      expect(s.weeks.wavesFrom(me), 1);
      relaunch();
      expect((await state()).waved, {friend('Sam'): null});
      s.now = DateTime(2026, 12, 23, 9);
      s.container.invalidate(groupsTodayProvider);
      expect((await state()).waved, isEmpty);
      await sent().waveAt(friend('Sam'));
      expect(s.weeks.wavesFrom(me), 2);
    });

    test('what was sent with it is still known after a relaunch, and never '
        'the next day', () async {
      await state();
      await sent().waveAt(friend('Sam'), extra: WaveLine.thankYou);
      expect((await state()).waved, {friend('Sam'): WaveLine.thankYou});
      relaunch();
      expect((await state()).waved, {friend('Sam'): WaveLine.thankYou});
      s.now = DateTime(2026, 12, 23, 9);
      s.container.invalidate(groupsTodayProvider);
      await state();
      await sent().waveAt(friend('Sam'));
      relaunch();
      expect((await state()).waved, {friend('Sam'): null});
      expect(s.notes.notes.wavedWith, isEmpty);
    });

    test('two taps send one', () async {
      await state();
      s.weeks.holdWaves = Completer<void>();
      final first = sent().waveAt(friend('Sam'));
      expect((await state()).sending, {friend('Sam')});
      expect(await sent().waveAt(friend('Sam')), isNull);
      s.weeks.holdWaves!.complete();
      expect(await first, isA<Ok<Unit>>());
      expect(s.weeks.calls.where((c) => c == 'wave'), hasLength(1));
    });

    test('one that failed can be tried again', () async {
      await state();
      s.weeks.failNext = const GroupsOfflineFailure();
      expect(await sent().waveAt(friend('Sam')), isA<Err<Unit>>());
      final after = await state();
      expect([...after.waved.keys, ...after.sending], isEmpty);
      expect(await sent().waveAt(friend('Sam')), isA<Ok<Unit>>());
    });
  });
}
