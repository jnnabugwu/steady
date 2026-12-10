import 'dart:async';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [FoodEstimateNotifications] that behaves like iOS's notification
/// center, for tests:
///
/// - iOS shows its permission sheet once per install, whatever
///   [permission] reported before it (iOS 27 can report `denied` before it
///   ever asked). After that, asking again shows nothing and returns the
///   answer given.
/// - Posting while notifications aren't allowed fails, as iOS's
///   `UNErrorCodeNotificationsNotAllowed` does.
/// - A tap is queued until [takeOpenedMeals], and fires [mealsOpened].
class FakeFoodEstimateNotifications implements FoodEstimateNotifications {
  /// Creates the fake with iOS reporting [reported] and the person going
  /// to answer the sheet with [answer].
  FakeFoodEstimateNotifications({
    this.reported = EstimateNotificationPermission.notDetermined,
    this.answer = EstimateNotificationPermission.allowed,
    bool sheetAlreadyShown = false,
  }) : _sheetShown = sheetAlreadyShown;

  /// What iOS reports now. Set it for the person turning notifications on
  /// or off in Settings.
  EstimateNotificationPermission reported;
  bool _sheetShown;

  /// What the person taps on iOS's sheet, when it shows.
  EstimateNotificationPermission answer;

  /// Whether Steady recorded asking.
  bool asked = false;

  /// How many times iOS's sheet showed.
  int sheetsShown = 0;

  /// The notifications showing now, by meal id.
  final Map<String, ({String title, String body})> delivered = {};

  /// Every notification posted, in order (meal ids).
  final List<String> posted = [];

  /// Every meal whose notification was withdrawn, in order.
  final List<String> withdrawn = [];

  /// Called as each notification is posted.
  void Function()? onPost;

  final List<String> _opened = [];
  final _openedEvents = StreamController<void>.broadcast();

  @override
  ResultFuture<EstimateNotificationStatus> permission() async =>
      Ok((permission: reported, asked: asked));

  @override
  ResultFuture<EstimateNotificationPermission> requestPermission() async {
    asked = true;
    if (!_sheetShown) {
      _sheetShown = true;
      sheetsShown++;
      reported = answer;
    }
    return Ok(reported);
  }

  @override
  ResultFuture<Unit> markAsked() async {
    asked = true;
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> notifyReady(
    String mealId, {
    required String title,
    required String body,
  }) async {
    if (reported != EstimateNotificationPermission.allowed) {
      return const Err(
        PlatformChannelFailure(
          'Notifications are not allowed for this application',
          code: 'notifyFailed',
        ),
      );
    }
    onPost?.call();
    posted.add(mealId);
    delivered[mealId] = (title: title, body: body);
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> withdraw(String mealId) async {
    withdrawn.add(mealId);
    delivered.remove(mealId);
    return const Ok(unit);
  }

  /// The person taps the meal [mealId]'s notification.
  void tap(String mealId) {
    delivered.remove(mealId);
    _opened.add(mealId);
    _openedEvents.add(null);
  }

  @override
  ResultFuture<List<String>> takeOpenedMeals() async {
    final opened = [..._opened];
    _opened.clear();
    return Ok(opened);
  }

  @override
  Stream<void> get mealsOpened => _openedEvents.stream;
}

/// A [FoodBackgroundWork] that records each task, for tests: [names] in
/// the order begun, and [running] while one is open.
class FakeFoodBackgroundWork implements FoodBackgroundWork {
  /// Every task's name, in the order begun.
  final List<String> names = [];

  /// How many tasks are open now.
  int running = 0;

  @override
  Future<T> run<T>(String name, Future<T> Function() work) async {
    names.add(name);
    running++;
    try {
      return await work();
    } finally {
      running--;
    }
  }
}
