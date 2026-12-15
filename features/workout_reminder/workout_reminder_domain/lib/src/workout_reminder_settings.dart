import 'package:freezed_annotation/freezed_annotation.dart';

part 'workout_reminder_settings.freezed.dart';

/// The workout reminders' settings on this iPhone (#295): each of the two is
/// on or off, at its own local time. Changed in Settings, and offered when a
/// plan is first saved.
///
/// Device-only: a reminder belongs to one phone, so nothing here is synced
/// (`docs/technical_decisions.md`, "A workout week", point 5).
@freezed
abstract class WorkoutReminderSettings with _$WorkoutReminderSettings {
  /// Creates the settings.
  @Assert('morningHour >= 0 && morningHour < 24', 'morning hour is 0 to 23')
  @Assert(
    'morningMinute >= 0 && morningMinute < 60',
    'morning minute is 0 to 59',
  )
  @Assert('eveningHour >= 0 && eveningHour < 24', 'evening hour is 0 to 23')
  @Assert(
    'eveningMinute >= 0 && eveningMinute < 60',
    'evening minute is 0 to 59',
  )
  const factory WorkoutReminderSettings({
    required bool morningEnabled,
    required int morningHour,
    required int morningMinute,
    required bool eveningEnabled,
    required int eveningHour,
    required int eveningMinute,
  }) = _WorkoutReminderSettings;

  const WorkoutReminderSettings._();

  /// Before the person has touched anything: both off, the morning at 8:00
  /// AM and the evening at 7:30 PM (an hour before the check-in reminder's
  /// 8:30 PM). Nothing turns either on for them.
  static const initial = WorkoutReminderSettings(
    morningEnabled: false,
    morningHour: 8,
    morningMinute: 0,
    eveningEnabled: false,
    eveningHour: 19,
    eveningMinute: 30,
  );

  /// Whether either reminder is on.
  bool get anyEnabled => morningEnabled || eveningEnabled;
}
