/// Today's "Nothing from Apple Health this week" card (#342), iPhone only.
///
/// Most of Today comes from Apple Health: steps, burned calories, calories
/// eaten from other apps, weight and recorded workouts. Someone who answered
/// Health's sheet with everything off sees empty tiles, and before this card
/// nothing said why: the "Connect Apple Health" pill shows only before the
/// sheet (`notDetermined`).
///
/// **HealthKit never says whether read access was denied**, so the card goes
/// by what comes back ([healthLooksOff]): the sheet was shown, and the last
/// [healthNudgeDays] days have no steps and no active energy at all. An
/// iPhone counts steps by itself, so a whole week of none almost always
/// means reading is off.
///
/// It says where to turn reading on (the Health app, which keeps those
/// switches) and opens Health. **It never shows the sheet again**: iOS shows
/// it once per type, and asking at launch is out (CLAUDE.md §1). "Not now"
/// hides it for [healthNudgeSnooze], remembered on this device only, with the
/// same kind of store as the Cal AI card ([CalAiCardSnoozeStore]).
///
/// **One Health prompt on Today, never two:** [todayHealthPromptProvider]
/// picks this card ([TodayHealthPrompt.reconnectHealth]) ahead of the Cal AI
/// card, since turning reading on is the first step for both.
library;

import 'dart:async';
import 'dart:io';

import 'package:analytics/analytics.dart'
    show AnalyticsButton, AnalyticsEvent, analyticsProvider;
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/cal_ai_health_card.dart';
import 'package:steady/providers.dart';
import 'package:ui_kit/ui_kit.dart';

part 'health_nudge.g.dart';

/// How many days, ending today, with no steps and no active energy make
/// Health look switched off.
const healthNudgeDays = 7;

/// How long "Not now" hides the card.
const healthNudgeSnooze = Duration(days: 14);

/// Where the reading switches are. Shared with Settings → Apple Health.
const healthReadSwitchesStep =
    'In the Health app, tap your profile picture, then Apps, then Steady, '
    'and turn on what you’d like Steady to read.';

/// Where recorded workouts come from. Shared with Settings → Apple Health.
const healthWorkoutsSourceLine =
    'Workouts are recorded by Apple Watch, or by an app that saves them to '
    'Apple Health.';

/// Opens the Health app. A link, not a channel: iOS has no link to Steady's
/// own page in Health.
final Uri healthAppUri = Uri.parse('x-apple-health://');

/// Whether [days] (Health's live read, keyed by local midnight) has no steps
/// and no active energy in the [healthNudgeDays] days ending on [day]: what
/// Health looks like with reading turned off. Other types don't count either
/// way: weight and calories eaten are often missing for people who allowed
/// everything.
bool healthLooksOff(Map<DateTime, HealthDayTotals> days, DateTime day) {
  final from = DateTime(day.year, day.month, day.day - (healthNudgeDays - 1));
  final to = DateTime(day.year, day.month, day.day);
  return !days.entries.any(
    (e) =>
        !e.key.isBefore(from) &&
        !e.key.isAfter(to) &&
        ((e.value.steps ?? 0) > 0 || (e.value.caloriesBurnedActive ?? 0) > 0),
  );
}

/// The device-only file the card's "Not now" is kept in:
/// `health_nudge_snooze.txt` in the application support directory.
Future<File> healthNudgeSnoozeFile() async => File(
  '${(await getApplicationSupportDirectory()).path}/health_nudge_snooze.txt',
);

/// Where the card's "Not now" is remembered. In memory by default;
/// `main.dart` binds a [FileCalAiCardSnoozeStore] on [healthNudgeSnoozeFile].
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
CalAiCardSnoozeStore healthNudgeSnoozeStore(Ref ref) =>
    InMemoryCalAiCardSnoozeStore();

/// When the card's "Not now" was last tapped, or `null`.
///
/// `keepAlive`: it has to outlive Today's rebuilds, and it's one value.
@Riverpod(keepAlive: true)
class HealthNudgeSnooze extends _$HealthNudgeSnooze {
  @override
  Future<DateTime?> build() => ref.watch(healthNudgeSnoozeStoreProvider).read();

  /// Domain event: HealthNudgeSnoozed.
  ///
  /// "Not now": hides the card for [healthNudgeSnooze].
  Future<void> snoozeHealthNudge() async {
    final now = ref.read(checkInClockProvider)();
    state = AsyncData(now);
    await ref.read(healthNudgeSnoozeStoreProvider).write(now);
  }
}

/// Whether "Not now" is in force at [now] for a tap at [snoozedAt].
bool healthNudgeSnoozed(DateTime? snoozedAt, DateTime now) =>
    snoozedAt != null && now.difference(snoozedAt) < healthNudgeSnooze;

/// Today's card for [date], shown only when [todayHealthPromptProvider]
/// picks [TodayHealthPrompt.reconnectHealth] (see the library comment).
class HealthNudgeCard extends ConsumerWidget {
  /// Creates the card for the day [date].
  const HealthNudgeCard({required this.date, super.key});

  /// The day it's for, normally today.
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = DateTime(date.year, date.month, date.day);
    if (ref.watch(todayHealthPromptProvider(day)) !=
        TodayHealthPrompt.reconnectHealth) {
      return const SizedBox.shrink();
    }
    void tapped(AnalyticsButton button) =>
        ref.read(analyticsProvider).record(AnalyticsEvent.buttonTapped(button));

    return GlassCard(
      key: const Key('healthNudgeCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Text(
                'Apple Health'.toUpperCase(),
                style: context.steadyType.eyebrow,
              ),
              Semantics(
                header: true,
                child: Text(
                  'Nothing from Apple Health this week',
                  style: context.steadyType.cardTitle,
                ),
              ),
            ],
          ),
          Text(
            'Steps, burned calories and workouts come from Apple Health. '
            'None have come through for $healthNudgeDays days, which usually '
            'means reading them is turned off.',
            style: context.steadyType.body,
          ),
          Text(healthReadSwitchesStep, style: context.steadyType.body),
          Text(
            healthWorkoutsSourceLine,
            style: context.steadyType.body.copyWith(
              fontSize: 13,
              color: context.steadyColors.textMuted,
            ),
          ),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: PrimaryButton(
                    key: const Key('healthNudgeCard_openHealth'),
                    onPressed: () {
                      tapped(AnalyticsButton.healthNudgeOpenHealth);
                      unawaited(ref.read(appLinkOpenerProvider)(healthAppUri));
                    },
                    child: const Center(child: Text('Open Health')),
                  ),
                ),
              ),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlineButton(
                    key: const Key('healthNudgeCard_notNow'),
                    onPressed: () {
                      tapped(AnalyticsButton.healthNudgeNotNow);
                      unawaited(
                        ref
                            .read(healthNudgeSnoozeProvider.notifier)
                            .snoozeHealthNudge(),
                      );
                    },
                    child: const Center(child: Text('Not now')),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
