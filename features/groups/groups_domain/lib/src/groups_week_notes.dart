import 'package:failures/failures.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:groups_domain/src/groups_failures.dart';
import 'package:groups_domain/src/wave_extra.dart';

part 'groups_week_notes.freezed.dart';

/// A wave this iPhone has noticed.
@freezed
abstract class NoticedWave with _$NoticedWave {
  /// Creates it.
  const factory NoticedWave({
    /// The wave's own day (`GroupWave.day`).
    required DateTime day,

    /// The day it was here when this iPhone first read about it. Today's
    /// line shows it on that day only.
    required DateTime noticedOn,

    /// Whether the person has opened a group they share since.
    @Default(false) bool opened,
  }) = _NoticedWave;
}

/// What this iPhone remembers about the group's week, by random ID and day,
/// with what they picked to send: never a name or a stone.
@freezed
abstract class GroupsWeekNotes with _$GroupsWeekNotes {
  /// Creates it.
  const factory GroupsWeekNotes({
    /// Member ID to the last day the person waved at them from here. The
    /// server never says which waves someone sent.
    @Default(<String, DateTime>{}) Map<String, DateTime> wavedOn,

    /// Member ID to what that wave carried. Nobody in it: a plain wave.
    @Default(<String, WaveExtra>{}) Map<String, WaveExtra> wavedWith,

    /// Member ID to the last wave noticed from them.
    @Default(<String, NoticedWave>{}) Map<String, NoticedWave> noticed,
  }) = _GroupsWeekNotes;
}

/// Where the [GroupsWeekNotes] are kept: on this iPhone only.
///
/// Missing or unreadable is an empty [GroupsWeekNotes]. A failure is a
/// [GroupsStorageFailure].
abstract interface class GroupsWeekNotesStore {
  /// The notes.
  ResultFuture<GroupsWeekNotes> read();

  /// Changes the notes with [change] and returns them, one change at a time,
  /// so two never overwrite each other.
  ResultFuture<GroupsWeekNotes> update(
    GroupsWeekNotes Function(GroupsWeekNotes notes) change,
  );

  /// Forgets everything. Nothing kept is fine.
  ResultFuture<Unit> clear();
}
