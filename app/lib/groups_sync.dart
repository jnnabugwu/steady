/// Sending stones, from the app root and the check-in (#411), iPhone only.
library;

import 'dart:async';
import 'dart:developer' as developer;

import 'package:groups_presentation/groups_presentation.dart';

/// Runs [sync] without waiting: at launch, on every return to Steady, after
/// every check-in, and with [joined] after they start or join that group.
/// Does nothing where Groups aren't bound, without consent and for someone
/// in no group (`GroupsWeekSync`).
///
/// Failures are dropped inside it. An unexpected throw is logged by its type
/// alone: its message could hold an ID.
void startGroupsWeekSync(GroupsWeekSync sync, {String? joined}) => unawaited(
  (joined == null ? sync.syncGroupsWeek() : sync.groupJoined(joined))
      .then<void>(
        (_) {},
        onError: (Object error) => developer.log(
          'Groups week sync failed: ${error.runtimeType}',
          name: 'steady',
        ),
      ),
);
