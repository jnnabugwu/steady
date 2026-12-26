import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:groups_domain/src/wave_extra.dart';

part 'group_week.freezed.dart';

/// A stone as friends see it. **There is no "skipped" here on purpose:** a
/// skipped day can't be put in a [StoneWeek], so it can't be sent. It's a
/// day with no stone, the same as one nobody answered.
enum GroupStone {
  /// The day was checked in fully.
  logged,

  /// The day was checked in partly.
  partial,
}

/// The person's own Friday to Thursday week, as it's sent to the server,
/// which replaces the stored week with exactly [stones]: a day left out
/// loses its stone.
@freezed
abstract class StoneWeek with _$StoneWeek {
  /// Creates a week.
  const factory StoneWeek({
    /// The week's Friday, at local midnight (`weekStartFor`).
    required DateTime start,

    /// The days with a stone, each at local midnight.
    required Map<DateTime, GroupStone> stones,
  }) = _StoneWeek;
}

/// One person's stones in a [GroupWeek].
@freezed
abstract class PersonWeek with _$PersonWeek {
  /// Creates it.
  const factory PersonWeek({
    /// Their random member ID. Never shown, logged or recorded.
    required String memberId,

    /// The name they chose.
    required String name,

    /// Their days with a stone, at local midnight. A day that isn't here has
    /// none, and the server never says why.
    required Map<DateTime, GroupStone> stones,
  }) = _PersonWeek;
}

/// One group's Friday to Thursday week.
@freezed
abstract class GroupWeek with _$GroupWeek {
  /// Creates it.
  const factory GroupWeek({
    /// The week's Friday, at local midnight.
    required DateTime start,

    /// Everyone in the group, longest-standing first, the person included.
    required List<PersonWeek> people,
  }) = _GroupWeek;

  const GroupWeek._();

  /// The person called [memberId], or `null` when they aren't in it.
  PersonWeek? byId(String? memberId) {
    for (final person in people) {
      if (person.memberId == memberId) return person;
    }
    return null;
  }

  /// Everyone, [memberId] first and the rest as they joined. Never by how
  /// many stones anyone has.
  List<PersonWeek> startingWith(String? memberId) => [
    for (final person in people)
      if (person.memberId == memberId) person,
    for (final person in people)
      if (person.memberId != memberId) person,
  ];
}

/// A friend waved at the person.
@freezed
abstract class GroupWave with _$GroupWave {
  /// Creates it.
  const factory GroupWave({
    /// Who waved.
    required String memberId,

    /// Their name.
    required String name,

    /// The groups the two of them share.
    required List<String> groupIds,

    /// The day it was where **they** are, which can be the person's
    /// yesterday or tomorrow.
    required DateTime day,

    /// What came with it. `null` for a plain wave, and for something this
    /// version of Steady doesn't know.
    WaveExtra? extra,
  }) = _GroupWave;
}
