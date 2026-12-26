import 'package:failures/failures.dart';
import 'package:groups_domain/src/group_week.dart';
import 'package:groups_domain/src/groups_consent.dart';
import 'package:groups_domain/src/groups_failures.dart';
import 'package:groups_domain/src/wave_extra.dart';

/// Stones and waves (#411): sending the person's week, reading a group's,
/// and waving. Done as the member `GroupsMemberRepository` keeps.
///
/// Every failure is a [GroupsFailure], returned, never thrown. **Without
/// consent ([GroupsConsent]) nothing is sent**
/// ([GroupsConsentNotGivenFailure]), and nothing without a member either
/// ([GroupsNotAMemberFailure]). Everything here is safe to repeat.
abstract interface class GroupsWeekRepository {
  /// Replaces the person's stored week with [week], for every group they're
  /// in. In none, [GroupsNotInGroupFailure].
  ResultFuture<Unit> sendWeek(StoneWeek week);

  /// Everyone's stones in [groupId] for the week that starts on the Friday
  /// [start]. The server leaves out days from before someone joined it.
  ResultFuture<GroupWeek> week(String groupId, DateTime start);

  /// Waves at [memberId], on the person's own [day], with [extra] if they
  /// picked something. A second one that day does nothing.
  ResultFuture<Unit> wave(String memberId, DateTime day, {WaveExtra? extra});

  /// Who waved at the person on [day], by the friend's own calendar, of
  /// those still in a group with them.
  ResultFuture<List<GroupWave>> waves(DateTime day);
}
