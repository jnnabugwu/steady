import 'dart:convert';

import 'package:groups_data/groups_data.dart';
import 'package:http/http.dart' as http;

import 'fake_groups_server.dart';

/// The stones and waves endpoints for a [FakeGroupsServer], written from
/// steady-backend's README ("Stones, waves and reports", its PR #48). Our
/// reading of the contract, not recorded answers.
class FakeGroupsWeek {
  FakeGroupsWeek(this.server) {
    server.added.addAll({
      ('PUT', GroupsWeekWire.stonesPath): (id, _, body) =>
          _put(id, jsonDecode(body)),
      ('POST', GroupsWeekWire.weekPath): (id, _, body) =>
          _week(id, jsonDecode(body)),
      ('POST', GroupsWeekWire.wavesPath): (id, _, body) =>
          _wave(id, jsonDecode(body)),
      ('GET', GroupsWeekWire.wavesPath): _waves,
    });
  }

  final FakeGroupsServer server;

  /// Member ID to `yyyy-MM-dd` to `logged` or `partial`.
  final Map<String, Map<String, String>> stones = {};
  final Map<(String groupId, String memberId), String> joinedOn = {};

  /// Who has sent `wholeWeek`. Everyone else shows from the day they joined.
  final Set<String> wholeWeek = {};
  final Map<(String from, String to, String day), String?> waves = {};

  /// The IDs steady-backend's `src/groups/wave-extras.ts` takes, of those a
  /// test sends. Anything else is refused, as it is there.
  static const _known = {
    'line.thinking-of-you',
    'line.thank-you',
    'sticker.high-five',
  };

  static final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  http.StreamedResponse _put(String id, Object? json) {
    if (json
        case {
          'start': final String start,
          'days': final Map<String, Object?> days,
        }
        when json.length == 2 ||
            (json.length == 3 && json['wholeWeek'] == true)) {
      final week = _daysFrom(start);
      if (week == null ||
          days.entries.any(
            (e) =>
                !week.contains(e.key) ||
                (e.value != 'logged' && e.value != 'partial'),
          )) {
        return FakeGroupsServer.error(400, 'bad_request');
      }
      if (_groupsOf(id).isEmpty) {
        return FakeGroupsServer.error(404, 'group_not_found');
      }
      if (json.length == 3) wholeWeek.add(id);
      (stones[id] ??= {})
        ..removeWhere((day, _) => week.contains(day))
        ..addAll(days.cast());
      return FakeGroupsServer.answer(204);
    }
    return FakeGroupsServer.error(400, 'bad_request');
  }

  http.StreamedResponse _week(String id, Object? json) {
    if (json case {'groupId': final String groupId, 'start': final String start}
        when json.length == 2) {
      final week = _daysFrom(start);
      if (week == null) return FakeGroupsServer.error(400, 'bad_request');
      final group = _groupsOf(id).where((g) => g.id == groupId).firstOrNull;
      if (group == null) return FakeGroupsServer.error(404, 'group_not_found');
      return FakeGroupsServer.answer(200, {
        'start': start,
        'members': [
          for (final member in group.members)
            {
              'memberId': member,
              'name': server.names[member] ?? '',
              'days': {
                for (final day in week)
                  if (day.compareTo(_shownFrom(groupId, member)) >= 0)
                    day: ?stones[member]?[day],
              },
            },
        ],
      });
    }
    return FakeGroupsServer.error(400, 'bad_request');
  }

  http.StreamedResponse _wave(String id, Object? json) {
    if (json case {'memberId': final String to, 'day': final String day}
        when _day.hasMatch(day) &&
            (json.length == 2 ||
                (json.length == 3 && _known.contains(json['with'])))) {
      if (to == id || _shared(id, to).isEmpty) {
        return FakeGroupsServer.error(404, 'member_not_in_group');
      }
      waves.putIfAbsent((id, to, day), () => json['with'] as String?);
      return FakeGroupsServer.answer(204);
    }
    return FakeGroupsServer.error(400, 'bad_request');
  }

  http.StreamedResponse _waves(String id, http.BaseRequest request, String _) {
    final day = request.url.queryParameters['day'];
    if (day == null || !_day.hasMatch(day)) {
      return FakeGroupsServer.error(400, 'bad_request');
    }
    return FakeGroupsServer.answer(200, {
      'waves': [
        for (final MapEntry(key: (from, to, on), value: extra) in waves.entries)
          if (to == id && on == day && _shared(id, from).isNotEmpty)
            {
              'memberId': from,
              'name': server.names[from] ?? '',
              'groupIds': _shared(id, from),
              'with': ?extra,
            },
      ],
    });
  }

  String _shownFrom(String groupId, String member) {
    final joined = joinedOn[(groupId, member)];
    if (joined == null || !wholeWeek.contains(member)) return joined ?? '';
    final day = groupDayFromWire(joined)!;
    return groupsDay(
      DateTime(
        day.year,
        day.month,
        day.day - (day.weekday - DateTime.friday) % 7,
      ),
    );
  }

  Iterable<FakeGroup> _groupsOf(String id) =>
      server.allGroups.where((g) => g.members.contains(id));

  List<String> _shared(String a, String b) => [
    for (final group in _groupsOf(a))
      if (group.members.contains(b)) group.id,
  ];

  /// The seven days from [start], or `null` when it isn't a Friday.
  static List<String>? _daysFrom(String start) {
    final friday = groupDayFromWire(start);
    if (friday == null || friday.weekday != DateTime.friday) return null;
    return [
      for (var i = 0; i < 7; i++)
        groupsDay(DateTime(friday.year, friday.month, friday.day + i)),
    ];
  }
}
