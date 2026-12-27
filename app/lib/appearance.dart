/// Light by day and dark from 6 PM (#489), or whichever the person picked in
/// Settings → Appearance ([AppearanceSettings]).
///
/// **While "Change with the day" is on, the time decides**, even on an iPhone
/// set to dark all day: light from 6:00 AM, dark from 6:00 PM, on the clock
/// where the person is. [AppLook] keeps the time and says whether a change
/// fades. The choice is kept on this device only.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:analytics/analytics.dart' show AnalyticsScreen;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'appearance.g.dart';

/// The hour the app turns light.
const lightFromHour = 6;

/// The hour the app turns dark.
const darkFromHour = 18;

/// The longest [AppLook] waits before looking at the clock again. A new time
/// zone or a changed clock moves 6 PM without telling the app.
const maxLookWait = Duration(minutes: 15);

/// The look while "Change with the day" is off.
enum AppearanceChoice {
  /// The iPhone's own light or dark setting.
  matchIPhone,

  /// Always light.
  light,

  /// Always dark.
  dark,
}

/// What Settings → Appearance holds.
@immutable
class AppearanceSettings {
  /// Creates the settings.
  const AppearanceSettings({
    required this.changesWithDay,
    this.choice = AppearanceChoice.matchIPhone,
  });

  /// Before the person has chosen anything.
  static const initial = AppearanceSettings(changesWithDay: true);

  /// Whether the time decides.
  final bool changesWithDay;

  /// The look when it doesn't.
  final AppearanceChoice choice;

  /// The look at [now], on an iPhone set to [iPhone].
  Brightness lookAt(DateTime now, {required Brightness iPhone}) {
    if (changesWithDay) {
      return now.hour >= lightFromHour && now.hour < darkFromHour
          ? Brightness.light
          : Brightness.dark;
    }
    return switch (choice) {
      AppearanceChoice.matchIPhone => iPhone,
      AppearanceChoice.light => Brightness.light,
      AppearanceChoice.dark => Brightness.dark,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is AppearanceSettings &&
      other.changesWithDay == changesWithDay &&
      other.choice == choice;

  @override
  int get hashCode => Object.hash(changesWithDay, choice);
}

/// The first 6 AM or 6 PM after [now], in [now]'s time zone. Built from the
/// calendar, so it's right on the days the clocks change.
DateTime nextLookChange(DateTime now) {
  DateTime at(int day, int hour) => now.isUtc
      ? DateTime.utc(now.year, now.month, day, hour)
      : DateTime(now.year, now.month, day, hour);
  return [
    at(now.day, lightFromHour),
    at(now.day, darkFromHour),
    at(now.day + 1, lightFromHour),
  ].firstWhere((change) => change.isAfter(now));
}

/// Whether [screen] keeps its look while it's up: a camera, or a video being
/// made. The change waits until it closes.
bool keepsLook(AnalyticsScreen screen) => switch (screen) {
  AnalyticsScreen.danceCamera || AnalyticsScreen.foodPhoto => true,
  _ => false,
};

/// Where the settings are kept.
abstract interface class AppearanceStore {
  /// The settings, [AppearanceSettings.initial] when missing or unreadable.
  /// Never throws.
  Future<AppearanceSettings> read();

  /// Keeps [settings]. Throws if it can't.
  Future<void> write(AppearanceSettings settings);
}

/// [AppearanceStore] in memory.
class InMemoryAppearanceStore implements AppearanceStore {
  /// Creates the store, holding [settings].
  InMemoryAppearanceStore([this.settings = AppearanceSettings.initial]);

  /// What's kept.
  AppearanceSettings settings;

  @override
  Future<AppearanceSettings> read() async => settings;

  @override
  Future<void> write(AppearanceSettings settings) async =>
      this.settings = settings;
}

/// `appearance.json` in the application support directory.
Future<File> appearanceFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/appearance.json');

/// `{"version": 1, "changesWithDay": bool, "choice": name}`, on this device
/// only, never in iCloud.
class FileAppearanceStore implements AppearanceStore {
  /// Creates the store over the file [locate] returns.
  const FileAppearanceStore(this.locate);

  /// Finds the file.
  final Future<File> Function() locate;

  @override
  Future<AppearanceSettings> read() async {
    try {
      final file = await locate();
      if (!file.existsSync()) return AppearanceSettings.initial;
      if (jsonDecode(await file.readAsString()) case {
        'changesWithDay': final bool changesWithDay,
        'choice': final String choice,
      }) {
        return AppearanceSettings(
          changesWithDay: changesWithDay,
          choice:
              AppearanceChoice.values.asNameMap()[choice] ??
              AppearanceChoice.matchIPhone,
        );
      }
    } on Object catch (error) {
      developer.log(
        'Reading the appearance failed',
        name: 'steady',
        error: error,
      );
    }
    return AppearanceSettings.initial;
  }

  @override
  Future<void> write(AppearanceSettings settings) async {
    final file = await locate();
    final partial = File('${file.path}.tmp');
    await partial.writeAsString(
      jsonEncode({
        'version': 1,
        'changesWithDay': settings.changesWithDay,
        'choice': settings.choice.name,
      }),
      flush: true,
    );
    await partial.rename(file.path);
  }
}

/// The settings' store: in memory until `main.dart` binds
/// [FileAppearanceStore].
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
AppearanceStore appearanceStore(Ref ref) => InMemoryAppearanceStore();

/// The settings the app opened with. `main.dart` reads them before the first
/// frame. Always dark unless bound, so a test looks the same at any hour.
///
/// `keepAlive`: a constant for the app's lifetime.
@Riverpod(keepAlive: true)
AppearanceSettings launchAppearance(Ref ref) => const AppearanceSettings(
  changesWithDay: false,
  choice: AppearanceChoice.dark,
);

/// The time, for tests to pin.
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
DateTime Function() appearanceClock(Ref ref) => DateTime.now;

/// The iPhone's own light or dark setting, for tests to pin.
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
Brightness Function() iPhoneBrightness(Ref ref) =>
    () => WidgetsBinding.instance.platformDispatcher.platformBrightness;

/// Settings → Appearance.
///
/// `keepAlive`: the app root follows it.
@Riverpod(keepAlive: true)
class AppearanceController extends _$AppearanceController {
  @override
  AppearanceSettings build() => ref.watch(launchAppearanceProvider);

  /// Domain event: AppearanceChanged. The app changes at once. A choice that
  /// can't be kept lasts until Steady closes.
  Future<void> changeAppearance(AppearanceSettings settings) async {
    state = settings;
    try {
      await ref.read(appearanceStoreProvider).write(settings);
    } on Object catch (error) {
      developer.log(
        'Saving the appearance failed',
        name: 'steady',
        error: error,
      );
    }
  }
}

/// The look on screen, and whether the change to it fades.
typedef Look = ({Brightness brightness, bool fades});

/// Follows the settings, the clock and the iPhone.
///
/// `keepAlive`: it owns the timer for the next change.
@Riverpod(keepAlive: true)
class AppLook extends _$AppLook {
  Timer? _next;
  bool _held = false;

  @override
  Look build() {
    ref
      ..onDispose(() => _next?.cancel())
      ..listen(appearanceControllerProvider, (_, _) => checkLook());
    _wait();
    return (brightness: _due(), fades: false);
  }

  Brightness _due() => ref
      .read(appearanceControllerProvider)
      .lookAt(
        ref.read(appearanceClockProvider)(),
        iPhone: ref.read(iPhoneBrightnessProvider)(),
      );

  /// Changes to the look that's due now, unless it's held. [fade] is `false`
  /// when nobody was looking: the app was away.
  void checkLook({bool fade = true}) {
    _wait();
    if (_held) return;
    final due = _due();
    if (due != state.brightness) state = (brightness: due, fades: fade);
  }

  /// Keeps the look as it is until [releaseLook] ([keepsLook]).
  void holdLook() => _held = true;

  /// Lets the look change again, now if it's due.
  void releaseLook() {
    if (!_held) return;
    _held = false;
    checkLook();
  }

  void _wait() {
    _next?.cancel();
    _next = null;
    if (!ref.read(appearanceControllerProvider).changesWithDay) return;
    final now = ref.read(appearanceClockProvider)();
    final left = nextLookChange(now).difference(now);
    final wait = left < maxLookWait ? left : maxLookWait;
    final due = now.add(wait);
    _next = Timer(wait, () => checkLook(fade: _watched(due)));
  }

  /// Whether the app was on screen at [due]. iOS stops an app that's away,
  /// and a timer that ran out meanwhile fires as it comes back.
  bool _watched(DateTime due) {
    final late = ref.read(appearanceClockProvider)().difference(due);
    return late < const Duration(seconds: 5) &&
        switch (WidgetsBinding.instance.lifecycleState) {
          AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached => false,
          _ => true,
        };
  }
}

/// Whether the app shows its light or dark colors (#488).
///
/// `keepAlive`: app-scoped, read by the app root.
@Riverpod(keepAlive: true)
Brightness appBrightness(Ref ref) =>
    ref.watch(appLookProvider.select((look) => look.brightness));
