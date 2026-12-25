import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_consent_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:metrics_domain/metrics_domain.dart' show weekStartFor;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'group_week_controller.g.dart';

/// A [Failure] was already mapped at the `_data` boundary: surface it at
/// once instead of retrying (CLAUDE.md §4).
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// A group's week, and when it was loaded.
@immutable
class LoadedGroupWeek {
  /// Creates it.
  const LoadedGroupWeek({required this.week, required this.loadedAt});

  /// Everyone's stones.
  final GroupWeek week;

  /// The local time they were read.
  final DateTime loadedAt;
}

/// [groupId]'s current Friday to Thursday week, as the server has it: the
/// person's own stones too, so they see what their friends see. Read when
/// it's opened, and again after their stones are sent (`GroupsWeekSync`).
///
/// An error is always a [GroupsFailure]. The last week that loaded stays in
/// [lastGroupWeeksProvider].
@Riverpod(retry: _retryUnlessFailure)
Future<LoadedGroupWeek> groupWeek(Ref ref, String groupId) async {
  final today = ref.watch(groupsTodayProvider);
  await readGroupsConsent(ref.watch(groupsConsentGivenProvider.future));
  final result = await ref
      .read(groupsWeekRepositoryProvider)
      .week(groupId, weekStartFor(today));
  switch (result) {
    case Ok(:final value):
      final loaded = LoadedGroupWeek(
        week: value,
        loadedAt: ref.read(groupsClockProvider)().toLocal(),
      );
      if (ref.mounted) {
        ref.read(lastGroupWeeksProvider.notifier).weekLoaded(groupId, loaded);
      }
      return loaded;
    case Err(:final failure):
      if (ref.mounted && !canShowLastGroupWeek(failure)) {
        ref.read(lastGroupWeeksProvider.notifier).weekGone(groupId);
      }
      throw failure;
  }
}

/// Whether the last loaded week may stay on screen after [error]: when the
/// server can't be asked, never when it said no.
bool canShowLastGroupWeek(Object? error) => switch (error) {
  GroupsOfflineFailure() ||
  GroupsServerFailure() ||
  GroupsRateLimitedFailure() ||
  GroupsTurnedOffFailure() => true,
  _ => false,
};

/// The last week that loaded for each group, for when the server can't be
/// reached. **In memory only:** it's friends' names and check-ins, so it's
/// never written to this iPhone, and a relaunch offline has nothing to show.
/// Forgotten when consent changes and when a new week starts.
///
/// `keepAlive`: it outlives the group's screen.
@Riverpod(keepAlive: true)
class LastGroupWeeks extends _$LastGroupWeeks {
  @override
  Map<String, LoadedGroupWeek> build() {
    ref
      ..watch(groupsConsentGivenProvider)
      ..watch(groupsTodayProvider.select(weekStartFor));
    return const {};
  }

  /// Domain event: GroupWeekLoaded.
  void weekLoaded(String groupId, LoadedGroupWeek loaded) =>
      state = {...state, groupId: loaded};

  /// Domain event: GroupWeekGone. They aren't in [groupId] any more.
  void weekGone(String groupId) => state = {...state}..remove(groupId);
}
