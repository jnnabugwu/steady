import 'dart:async';
import 'dart:developer' as developer;

import 'package:analytics/analytics.dart'
    show AnalyticsButton, AnalyticsEvent, analyticsProvider;
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/cal_ai_health_card.dart';
import 'package:steady/health_access.dart';
import 'package:steady/health_nudge.dart';
import 'package:steady/providers.dart';
import 'package:ui_kit/ui_kit.dart';

/// The "Apple Health" section of Settings (#75).
///
/// On iOS: a status line and a "Connect Apple Health" (later "Refresh")
/// button. Before Health's permission sheet has been shown, it asks
/// (`requestHealthAccess`: Steady no longer asks at launch); after, it
/// re-reads Health. The
/// status can never be "allowed" or "denied" outright, because HealthKit
/// doesn't tell apps what the user chose for read access; when Health
/// returns nothing at all for the history's window, it says so and where to
/// check the permission.
///
/// Below that, a "Calories eaten" line (#138) saying where that number comes
/// from: Apple Health once Cal AI (or another app) writes it there, the Cal
/// AI PDF imports until then, with the two steps to connect Cal AI. It
/// outlasts Today's how-to card (`CalAiHealthCard`) being dismissed.
///
/// Health values are read live and never stored or synced (App Store
/// 5.1.3(ii); `health_access.dart`), so nothing here claims they reach other
/// devices. Where Health isn't bound (macOS), it says the numbers stay on
/// the iPhone.
///
/// In the app layer, not a feature package: `health_sync` is headless, and
/// the settings screen takes it as one of its `sections`.
class AppleHealthCard extends ConsumerWidget {
  /// Creates the card.
  const AppleHealthCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bound = ref.watch(healthKitRepositoryProvider) != null;
    if (!bound) {
      return SteadyCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Apple Health', style: context.steadyType.cardTitle),
            const SizedBox(height: 8),
            Text(
              'Steps, burned calories, weight and calories eaten from Apple '
              "Health stay on your iPhone; they don't sync to this Mac. "
              'Here, calories eaten come from your Cal AI PDF imports.',
              key: const Key('appleHealthStatus'),
              style: context.steadyType.body,
            ),
          ],
        ),
      );
    }

    final access = ref.watch(healthAccessControllerProvider);
    final authorization = access.value;
    final AsyncValue<Map<DateTime, HealthDayTotals>>? totals;
    if (authorization == HealthAuthorizationStatus.requested) {
      final window = healthHistoryWindow(DateTime.now());
      final provider = healthDayTotalsProvider(window.start, window.end);
      // The card shows fixed copy for a failed read; the detail goes to
      // the log, once per failure. (Access failures are logged by
      // HealthAccessController.)
      ref.listen(provider, (_, next) {
        if (next case AsyncError(:final error, :final stackTrace)) {
          developer.log(
            'Apple Health read failed',
            name: 'steady.health',
            error: error is Failure ? (error.cause ?? error) : error,
            stackTrace: stackTrace,
          );
        }
      });
      totals = ref.watch(provider);
    } else {
      totals = null;
    }
    final (status, detail) = _describe(access, totals);
    final eaten = _caloriesEaten(authorization, totals?.value);
    final busy = access.isLoading || (totals?.isLoading ?? false);
    // The button stays (disabled) while busy, so the card keeps its size;
    // only "unavailable" has none.
    final hasButton = authorization != HealthAuthorizationStatus.unavailable;
    final buttonLabel = authorization == HealthAuthorizationStatus.requested
        ? 'Refresh'
        : 'Connect Apple Health';
    // Asked, but no steps or active energy for a week: reading is probably
    // off, and its switches are in the Health app (#342).
    final offerOpenHealth =
        authorization == HealthAuthorizationStatus.requested &&
        switch (totals?.value) {
          final days? => healthLooksOff(days, DateTime.now()),
          null => false,
        };

    return SteadyCard(
      // A read or refresh: the status line says what's happening, so the
      // bar runs on the card over what's there (docs/ux_practices.md).
      child: SteadyLoading(
        loading: busy,
        label: 'Loading Apple Health',
        barOffset: SteadyLoading.barOffsetInPadding(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Apple Health', style: context.steadyType.cardTitle),
            const SizedBox(height: 8),
            Text(
              status,
              key: const Key('appleHealthStatus'),
              style: context.steadyType.body.copyWith(
                color: context.steadyColors.textPrimary,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: 8),
              Text(detail, style: context.steadyType.body),
            ],
            if (eaten != null) ...[
              const SizedBox(height: 8),
              Text(
                eaten,
                key: const Key('appleHealthCaloriesEaten'),
                style: context.steadyType.body,
              ),
            ],
            if (authorization != HealthAuthorizationStatus.requested)
              const SizedBox(height: 16),
            if (hasButton)
              if (authorization == HealthAuthorizationStatus.requested)
                SteadyLink(
                  buttonLabel,
                  key: const Key('connectAppleHealthButton'),
                  onPressed: busy
                      ? null
                      : () {
                          final access = ref.read(
                            healthAccessControllerProvider.notifier,
                          );
                          unawaited(
                            authorization == HealthAuthorizationStatus.requested
                                ? access.refreshHealthData()
                                : access.requestHealthAccess(),
                          );
                        },
                )
              else
                PrimaryButton(
                  key: const Key('connectAppleHealthButton'),
                  onPressed: busy
                      ? null
                      : () {
                          final access = ref.read(
                            healthAccessControllerProvider.notifier,
                          );
                          unawaited(
                            authorization == HealthAuthorizationStatus.requested
                                ? access.refreshHealthData()
                                : access.requestHealthAccess(),
                          );
                        },
                  child: Text(buttonLabel),
                ),
            if (offerOpenHealth) ...[
              SteadyLink(
                'Open Health',
                key: const Key('appleHealthOpenHealthButton'),
                onPressed: () {
                  ref
                      .read(analyticsProvider)
                      .record(
                        AnalyticsEvent.buttonTapped(
                          AnalyticsButton.settingsOpenHealth,
                        ),
                      );
                  unawaited(ref.read(appLinkOpenerProvider)(healthAppUri));
                },
                chevron: true,
              ),
              const SizedBox(height: 8),
              Text(healthWorkoutsSourceLine, style: context.steadyType.body),
            ],
          ],
        ),
      ),
    );
  }

  static const _checking = 'Checking Apple Health…';

  /// The status line and an optional explanation. [totals] is the live
  /// read for the history's window, once permission has been asked.
  static (String, String?) _describe(
    AsyncValue<HealthAuthorizationStatus> access,
    AsyncValue<Map<DateTime, HealthDayTotals>>? totals,
  ) {
    // Fixed copy, never the raw Failure message (logged instead).
    for (final value in [access, ?totals]) {
      if (value case AsyncError()) {
        return ("Couldn't read Apple Health right now. Try Refresh.", null);
      }
    }
    return switch (access.value) {
      null => (_checking, null),
      HealthAuthorizationStatus.unavailable => (
        'Unavailable',
        "Apple Health isn't available on this device.",
      ),
      HealthAuthorizationStatus.notDetermined => (
        'Not connected',
        'Show your daily steps, burned calories and weight next to what '
            'you ate, and calories eaten from Cal AI without a PDF. Steady '
            'reads them on this iPhone and never stores them in iCloud. The '
            'only thing it writes to Apple Health is a weight you log.',
      ),
      HealthAuthorizationStatus.requested => switch (totals?.value) {
        // Still reading: the same copy as the access check, not a status
        // the read hasn't confirmed yet.
        null => (_checking, null),
        final days when days.isEmpty => (
          'Not allowed, or no data yet',
          'Apple Health returned no steps, energy, weight or calories eaten '
              "for the last $healthHistoryDays days. If you didn't allow "
              'access, open the Health app, tap your profile picture, then '
              'Apps, then Steady, and turn on Steps, Active Energy, Resting '
              'Energy, Weight, Dietary Energy and Workouts.',
        ),
        _ => (
          'Connected',
          'Steady reads your last $healthHistoryDays days each time you open '
              'it and doesn’t store them.',
        ),
      },
    };
  }

  /// The "Calories eaten" line, or `null` until there's something to say
  /// (Health unavailable, or still reading). [days] is the live read for
  /// the history's window.
  static String? _caloriesEaten(
    HealthAuthorizationStatus? authorization,
    Map<DateTime, HealthDayTotals>? days,
  ) => switch (authorization) {
    HealthAuthorizationStatus.notDetermined =>
      'From your Cal AI PDF imports. To get them without a PDF: '
          '$calAiConnectStep Then tap Connect Apple Health above and turn '
          'on Dietary Energy.',
    HealthAuthorizationStatus.requested => switch (days) {
      null => null,
      final days when days.values.any((d) => d.caloriesEatenOther != null) =>
        'Calories other apps log there replace that day’s Cal AI import.',
      _ =>
        'From your Cal AI PDF imports. To get them without a PDF: '
            '$calAiConnectStep $calAiAllowStep',
    },
    _ => null,
  };
}
