import 'dart:convert';
import 'dart:io';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:reminder_domain/reminder_domain.dart';
import 'package:reminder_domain/testing.dart';
import 'package:reminder_presentation/reminder_presentation.dart';
import 'package:steady/providers.dart';
import 'package:steady_proxy/steady_proxy.dart';

const _me = '00000000-0000-4000-8000-000000000001';
const _sam = '00000000-0000-4000-8000-000000000002';
const _crew = '00000000-0000-4000-8000-0000000000aa';

/// #411's "Done when": from a check-in to the bytes of the request, over the
/// app's own iOS bindings and real HTTP to a stand-in server on this
/// computer, written from steady-backend's README.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final monday = DateTime(2026, 12, 21);
  final tuesday = DateTime(2026, 12, 22);
  final now = DateTime(2026, 12, 22, 21);

  late Directory support;
  late _Server server;
  late FakeReminderScheduler reminders;
  late ProviderContainer app;

  setUp(() async {
    // The test binding answers every request with a 400 otherwise.
    final before = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = before);
    support = Directory.systemTemp.createTempSync('steady_groups');
    addTearDown(() => support.deleteSync(recursive: true));
    server = await _Server.start();
    addTearDown(server.close);
    reminders = FakeReminderScheduler();

    const paths = MethodChannel('plugins.flutter.io/path_provider');
    const keychain = MethodChannel(KeychainGroupsCredentialsStore.channelName);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(paths, (_) async => support.path)
          ..setMockMethodCallHandler(
            keychain,
            (call) async => (call.arguments as Map)['account'] == 'member'
                ? jsonEncode({'memberId': _me, 'secret': 's' * 43})
                : null,
          );
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(paths, null)
        ..setMockMethodCallHandler(keychain, null);
    });

    // The iPhone's own list, with only the server's address, the clock and
    // the notifications swapped.
    final swapped = ['$groupsClientProvider.', '$reminderSchedulerProvider.'];
    app = ProviderContainer(
      overrides: [
        for (final override in appProviderOverridesFor(isIOS: true))
          if (!swapped.any('$override'.startsWith)) override,
        groupsClientProvider.overrideWith((ref) {
          final client = GroupsClient(
            proxy: ref.watch(steadyProxyClientProvider),
            config: SteadyProxyConfig(baseUrl: server.url),
            consentGiven: () =>
                isGroupsConsentGiven(ref.read(groupsConsentGivenProvider)),
          );
          ref.onDispose(client.close);
          return client;
        }),
        reminderSchedulerProvider.overrideWithValue(reminders),
        checkInClockProvider.overrideWithValue(() => now),
        reminderClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(app.dispose);
    await app.read(groupsConsentGivenProvider.future);
    await app.read(groupsConsentGivenProvider.notifier).giveGroupsConsent();
  });

  /// Checks in as the screens do, and waits for the week it sends.
  Future<void> checkIn(DateTime day, CheckInStatus status) async {
    final before = server.weeksPut;
    await app.read(checkInRepositoryProvider).logCheckIn(day, status);
    await _until(() => server.weeksPut > before);
  }

  /// The person's stones as the server gives them to a friend.
  Future<Map<DateTime, GroupStone>> friendsSee() async {
    final week = await app
        .read(groupsWeekRepositoryProvider)
        .week(_crew, DateTime(2026, 12, 18));
    return (week as Ok<GroupWeek>).value.byId(_me)!.stones;
  }

  test('a check-in sends its stone; changed to skipped, the stone is gone '
      'for friends; a skipped day is in no request', () async {
    await checkIn(monday, CheckInStatus.skipped);
    expect(server.days, isEmpty);
    await checkIn(tuesday, CheckInStatus.logged);
    expect(server.days, {'2026-12-22': 'logged'});
    expect(await friendsSee(), {tuesday: GroupStone.logged});

    await checkIn(tuesday, CheckInStatus.skipped);
    expect(server.days, isEmpty);
    expect(await friendsSee(), isEmpty);

    final stones = server.received.where((r) => r.startsWith('PUT')).toList();
    expect(stones, hasLength(greaterThanOrEqualTo(3)));
    expect(stones.join(), isNot(contains('2026-12-21')));
    expect(stones, everyElement(contains('"wholeWeek":true')));
    expect(server.received.join().toLowerCase(), isNot(contains('skip')));
  });

  test('an answer given on the lock screen is sent too', () async {
    reminders.answers.add(
      ReminderAnswer(
        date: tuesday,
        choice: ReminderChoice.partial,
        answeredAt: now,
      ),
    );
    await app.read(reminderSyncProvider.notifier).syncCheckInReminders();
    await _until(() => server.weeksPut > 0);
    expect(server.days, {'2026-12-22': 'partial'});
  });

  test('without consent, a check-in sends nothing', () async {
    await app.read(groupsConsentGivenProvider.notifier).withdrawGroupsConsent();
    await app
        .read(checkInRepositoryProvider)
        .logCheckIn(tuesday, CheckInStatus.logged);
    await app.read(groupsWeekSyncProvider.notifier).syncGroupsWeek();
    expect(server.received, isEmpty);
  });

  test("the seventh stone since the server's day brings a sticker, kept in "
      'stickers.json (#474)', () async {
    for (var day = 14; day < 22; day++) {
      await checkIn(DateTime(2026, 12, day), CheckInStatus.partial);
    }
    // The 14th is from before Groups; the 15th counts (a US evening).
    await app.read(groupsWeekSyncProvider.notifier).syncGroupsWeek();
    final kept = File('${support.path}/stickers.json').readAsStringSync();
    expect(kept, contains('"unlocked":["sticker.hi-there"]'));
    expect(server.received.join(), isNot(contains('sticker')));
  });

  test("groups_week.json has IDs and days, never a friend's name or a "
      'stone', () async {
    server.waves = [
      {
        'memberId': _sam,
        'name': 'Sam',
        'groupIds': [_crew],
      },
    ];
    await checkIn(tuesday, CheckInStatus.logged);
    await app.read(groupsWeekSyncProvider.notifier).syncGroupsWeek();
    expect(app.read(groupWavesProvider).single.wave.name, 'Sam');
    final kept = File('${support.path}/groups_week.json').readAsStringSync();
    expect(kept, contains(_sam));
    for (final word in ['"Sam"', 'Crew', 'logged']) {
      expect(kept, isNot(contains(word)));
    }
  });
}

Future<void> _until(bool Function() done) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (!done()) {
    if (DateTime.now().isAfter(deadline)) fail('nothing was sent');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

/// The endpoints a week goes through, for one member in one group with one
/// friend.
class _Server {
  _Server._(this._http) {
    _http.listen(_answer);
  }

  static Future<_Server> start() async =>
      _Server._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _http;

  /// Every request: its method, URL and body.
  final List<String> received = [];
  int weeksPut = 0;

  /// The stones it has for the person.
  Map<String, Object?> days = {};
  List<Object?> waves = [];

  Uri get url => Uri.parse('http://127.0.0.1:${_http.port}');

  Future<void> close() => _http.close(force: true);

  Future<void> _answer(HttpRequest request) async {
    final body = await utf8.decodeStream(request);
    received.add('${request.method} ${request.uri} $body\n');
    final Object? json;
    switch ((request.method, request.uri.path)) {
      case ('GET', '/api/groups'):
        json = {
          'groupLimit': 3,
          'memberSince': '2026-12-16',
          'groups': [
            {
              'groupId': _crew,
              'name': 'Crew',
              'youRunIt': false,
              'inactiveMonths': 2,
              'members': [
                {'memberId': _sam, 'name': 'Sam', 'runsGroup': true},
                {'memberId': _me, 'name': 'Maya', 'runsGroup': false},
              ],
            },
          ],
        };
      case ('PUT', '/api/groups/stones'):
        days = _object(body)['days']! as Map<String, Object?>;
        weeksPut++;
        json = null;
      case ('POST', '/api/groups/week'):
        json = {
          'start': _object(body)['start'],
          'members': [
            {'memberId': _sam, 'name': 'Sam', 'days': <String, Object?>{}},
            {'memberId': _me, 'name': 'Maya', 'days': days},
          ],
        };
      case ('GET', '/api/groups/waves'):
        json = {'waves': waves};
      case final other:
        throw StateError('unexpected request: $other');
    }
    if (json == null) {
      request.response.statusCode = HttpStatus.noContent;
    } else {
      request.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(json));
    }
    await request.response.close();
  }

  static Map<String, Object?> _object(String body) =>
      jsonDecode(body) as Map<String, Object?>;
}
