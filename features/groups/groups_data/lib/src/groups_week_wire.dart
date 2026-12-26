import 'package:groups_data/src/groups_wire.dart';
import 'package:groups_domain/groups_domain.dart';

/// The stones and waves part of the server's wire format (steady-backend's
/// `README.md`, "Stones, waves and reports"). Days are the person's own
/// calendar days, `yyyy-MM-dd`. IDs go in the body, never the URL; the one
/// thing in a URL here is a day.
abstract final class GroupsWeekWire {
  /// `PUT {"start", "days", "wholeWeek"}`: `204`.
  static const String stonesPath = '/api/groups/stones';

  /// `POST {"groupId", "start"}`: `200 {"start", "members"}`.
  static const String weekPath = '/api/groups/week';

  /// `POST {"memberId", "day", "with"?}`: `204`. `GET ?day=`:
  /// `200 {"waves"}`. `with` is a [WaveExtra]'s ID, left out of a plain wave.
  static const String wavesPath = '/api/groups/waves';

  /// The query parameter of a `GET` on [wavesPath].
  static const String dayParameter = 'day';
}

/// A `yyyy-MM-dd` day at local midnight, or `null` when [json] isn't one.
DateTime? groupDayFromWire(Object? json) {
  if (json is! String) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(json);
  if (match == null) return null;
  final [year, month, date] = [
    for (var i = 1; i <= 3; i++) int.parse(match.group(i)!),
  ];
  final day = DateTime(year, month, date);
  // 2026-02-30 would roll over into March.
  return groupsDay(day) == json ? day : null;
}

/// The body that replaces a week. Only the two kinds of stone there are can
/// be in it.
///
/// `wholeWeek` tells the server the person agreed that friends see the whole
/// week they join in ([GroupsConsent], version 2). It's always there: nothing
/// is sent without the current consent.
Map<String, Object?> stoneWeekToJson(StoneWeek week) => {
  'start': groupsDay(week.start),
  'days': {
    for (final MapEntry(key: day, value: stone) in week.stones.entries)
      groupsDay(day): switch (stone) {
        GroupStone.logged => 'logged',
        GroupStone.partial => 'partial',
      },
  },
  'wholeWeek': true,
};

/// `{"start", "members"}`, or `null` when it isn't that.
GroupWeek? groupWeekFromJson(Map<String, Object?> json) {
  final start = groupDayFromWire(json['start']);
  final list = json['members'];
  if (start == null || list is! List<Object?>) return null;
  final people = <PersonWeek>[];
  for (final member in list) {
    if (member case {
      'memberId': final String id,
      'name': final String name,
      'days': final Map<String, Object?> days,
    }) {
      people.add(PersonWeek(memberId: id, name: name, stones: _stones(days)));
    } else {
      return null;
    }
  }
  return GroupWeek(start: start, people: people);
}

/// Anything but the two kinds of stone reads as no stone.
Map<DateTime, GroupStone> _stones(Map<String, Object?> days) => {
  for (final MapEntry(:key, :value) in days.entries)
    ?groupDayFromWire(key): ?switch (value) {
      'logged' => GroupStone.logged,
      'partial' => GroupStone.partial,
      _ => null,
    },
};

/// `{"waves"}` for [day], or `null` when it isn't that.
List<GroupWave>? groupWavesFromJson(Map<String, Object?> json, DateTime day) {
  final list = json['waves'];
  if (list is! List<Object?>) return null;
  final waves = <GroupWave>[];
  for (final wave in list) {
    if (wave case <String, Object?>{
      'memberId': final String id,
      'name': final String name,
      'groupIds': final List<Object?> groupIds,
    }) {
      waves.add(
        GroupWave(
          memberId: id,
          name: name,
          groupIds: [...groupIds.whereType<String>()],
          day: day,
          extra: WaveExtra.fromId(wave['with']),
        ),
      );
    } else {
      return null;
    }
  }
  return waves;
}
