import 'dart:async';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// On the first background estimate (#231), asks once whether Steady may
/// say when an estimate is ready while it isn't on screen: a line saying
/// what the notification is for, then iOS's own sheet ("Continue"), or
/// nothing more ("Not now"). Either answer is the one time: Steady doesn't
/// ask again.
///
/// Nothing is asked when notifications are already allowed (the check-in
/// reminder asked first, or the person turned them on), or when Steady has
/// asked before. Any other status asks, `denied` included: iOS 27 can
/// report `denied` before its sheet was ever shown, and asking when it
/// really was shows nothing. Returns iOS's answer, or `null` when nothing
/// was asked.
///
/// [context] must be under a `ShadcnApp` with a navigator (the app passes
/// the root navigator's).
Future<EstimateNotificationPermission?> askEstimateNotificationsOnce(
  BuildContext context,
  FoodEstimateNotifications notifications,
) async {
  final status = await notifications.permission();
  final (:permission, :asked) = switch (status) {
    Ok(:final value) => value,
    Err() => (permission: EstimateNotificationPermission.allowed, asked: true),
  };
  if (permission == EstimateNotificationPermission.allowed || asked) {
    return null;
  }
  if (!context.mounted) return null;
  final go = await showOverlay<bool>(
    context,
    const DialogConfiguration(),
    builder: (context) => SteadyAlertDialog(
      key: const Key('foodNotifyPrompt'),
      title: const Text(FoodLogCopy.notifyTitle),
      content: const Text(FoodLogCopy.notifyBody),
      actions: [
        OutlineButton(
          key: const Key('foodNotifyNotNow'),
          onPressed: () => unawaited(closeOverlay<bool>(context, false)),
          child: const Text(FoodLogCopy.notNow),
        ),
        PrimaryButton(
          key: const Key('foodNotifyContinue'),
          onPressed: () => unawaited(closeOverlay<bool>(context, true)),
          child: const Text(FoodLogCopy.notifyAllow),
        ),
      ],
    ),
  ).future;
  if (go != true) {
    await notifications.markAsked();
    return null;
  }
  return switch (await notifications.requestPermission()) {
    Ok(:final value) => value,
    Err() => null,
  };
}
