import 'package:failures/failures.dart';

/// Whether Steady may show notifications on this iPhone. One permission
/// for the whole app: the check-in reminder's (#211) and a ready
/// estimate's (#231) are the same answer, so a person who allowed the
/// reminder is never asked again.
enum EstimateNotificationPermission {
  /// iOS hasn't asked yet.
  notDetermined,

  /// Notifications are off for Steady. Usually the person said no, and only
  /// Settings → Notifications → Steady turns them back on. iOS 27 can also
  /// say this before it ever asked, so a request is still made once
  /// ([FoodEstimateNotifications.requestPermission]).
  denied,

  /// Steady may notify (iOS's provisional and ephemeral answers count).
  allowed,
}

/// What [FoodEstimateNotifications.permission] says: iOS's answer, and
/// whether Steady already asked for estimates (its line and then iOS's
/// sheet, or "Not now" to the line), so it asks once at most.
typedef EstimateNotificationStatus = ({
  EstimateNotificationPermission permission,
  bool asked,
});

/// The local notification that says an estimate is ready while Steady
/// isn't on screen (#231), and the taps on it. iPhone only
/// (`MethodChannelFoodEstimateNotifications` in `food_log_data`, over the
/// `steady/food_estimates` channel). No server sends anything: the app
/// posts it itself, from the background task the estimate ran under.
///
/// One notification per meal, named by the meal's id: silent, not
/// time-sensitive. iOS's own Show Previews setting decides whether its
/// text shows on the Lock Screen.
///
/// Failures: `PlatformChannelFailure` when iOS refused (notifications off
/// included) or the channel failed. Nothing here throws.
abstract class FoodEstimateNotifications {
  /// iOS's answer, and whether Steady already asked. Never shows anything.
  ResultFuture<EstimateNotificationStatus> permission();

  /// Shows iOS's permission sheet if it hasn't been shown (alerts only, no
  /// sound or badge), then returns iOS's answer. Records that Steady asked,
  /// so [permission]'s `asked` is `true` from now on.
  ResultFuture<EstimateNotificationPermission> requestPermission();

  /// Records that Steady asked (the person said "Not now" to the line
  /// before iOS's sheet), without showing anything.
  ResultFuture<Unit> markAsked();

  /// Shows a notification for the meal [mealId] now, with [title] and
  /// [body]. Posting again for the same meal replaces it.
  ResultFuture<Unit> notifyReady(
    String mealId, {
    required String title,
    required String body,
  });

  /// Removes the meal [mealId]'s notification, shown or not (it was
  /// reviewed or discarded). Nothing for a meal with none.
  ResultFuture<Unit> withdraw(String mealId);

  /// The meals whose notification was tapped since the last call, oldest
  /// first, and forgets them: a tap that launched Steady waits here until
  /// the app asks.
  ResultFuture<List<String>> takeOpenedMeals();

  /// Fires when a notification is tapped while Steady is running; then
  /// call [takeOpenedMeals].
  Stream<void> get mealsOpened;
}

/// Keeps Steady running for a short while after it leaves the screen, so
/// an estimate already sent can come back (#231): iOS's background task,
/// about 30 seconds (`MethodChannelBackgroundWork` in `food_log_data`). If
/// iOS stops it first, the meal is still waiting (`pending_estimates.json`)
/// and is sent again the next time Steady opens.
abstract class FoodBackgroundWork {
  /// Runs [work] inside a background task named [name], ending the task
  /// when [work] finishes (or throws). If no task can be begun, [work] runs
  /// anyway: the task only buys time.
  Future<T> run<T>(String name, Future<T> Function() work);
}
