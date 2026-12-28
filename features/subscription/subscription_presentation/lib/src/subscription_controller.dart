import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:subscription_domain/subscription_domain.dart';
import 'package:subscription_presentation/src/providers.dart';

part 'subscription_controller.g.dart';

Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// Where this Apple Account stands with the coach's subscription, as every
/// screen reads it: the paywall, the Coach tab, the nudge's way in and
/// Settings.
///
/// `AsyncError` carries a typed `Failure` (`SubscriptionNotConfiguredFailure`,
/// `SubscriptionStoreUnavailableFailure`): the store couldn't say, which is
/// never read as "not subscribed" ([coachNeedsSubscriptionProvider]).
///
/// **A failed purchase or restore doesn't change the state.** Unlike
/// `CheckInController` (CLAUDE.md §4), [purchaseSubscription] and
/// [restoreSubscription] return their `Result` instead of putting a failure
/// in the state: a cancelled purchase sheet says nothing about the
/// subscription, and the paywall shows each failure its own way. Only an
/// `Ok` replaces the state.
///
/// It records `purchase_not_finished` for each one that didn't leave the
/// subscription active, wherever it was tapped, even if its screen has
/// closed since.
///
/// `keepAlive`: app-scoped, like the consent answer; the app re-reads it on
/// every return to the foreground ([refreshSubscription]), since a renewal,
/// a cancellation or a refund happens outside the app.
@Riverpod(keepAlive: true, retry: _retryUnlessFailure)
class SubscriptionStatusController extends _$SubscriptionStatusController {
  @override
  Future<SubscriptionStatus> build() async =>
      switch (await ref.watch(subscriptionRepositoryProvider).status()) {
        Ok(:final value) => value,
        Err(:final failure) => throw failure,
      };

  Future<Result<SubscriptionStatus>>? _inFlight;

  /// Counts purchases and restores that replaced the state, so a refresh
  /// that started before one can't overwrite it with an older answer.
  int _writes = 0;

  /// Domain event: SubscriptionPurchased. Buys [plan] through the store's
  /// sheet. Only one purchase or restore runs at a time; a second call
  /// while one is in flight gets the same result.
  Future<Result<SubscriptionStatus>> purchaseSubscription(
    SubscriptionPlan plan,
  ) => _once(
    PurchaseAttempt.buy,
    () => ref.read(subscriptionRepositoryProvider).purchase(plan),
  );

  /// Domain event: SubscriptionRestored. Asks the store for what this Apple
  /// Account already bought. Finding nothing is `Ok`, not a failure.
  Future<Result<SubscriptionStatus>> restoreSubscription() => _once(
    PurchaseAttempt.restore,
    () => ref.read(subscriptionRepositoryProvider).restore(),
  );

  /// Domain event: OfferCodeRedemptionRequested (#188). Opens Apple's offer
  /// code sheet, then reads the status again. Apple redeems the code on
  /// its own time, so the status may only change on a later read (the
  /// paywall's "Check again", or the next return to the app).
  Future<Result<Unit>> redeemOfferCode() async {
    final result = await ref
        .read(subscriptionRepositoryProvider)
        .presentOfferCodeRedemption();
    if (!ref.mounted) return result;
    switch (result) {
      case Ok():
        await refreshSubscription();
      case Err(:final failure):
        _notFinished(PurchaseAttempt.code, _reasonOf(failure));
    }
    return result;
  }

  /// Reads the status again, keeping what's shown until the answer comes.
  /// Not a domain event: nothing changed in the app, the store may have.
  /// A purchase or restore that finishes while this read is out wins: the
  /// read's answer is dropped.
  Future<void> refreshSubscription() async {
    final writes = _writes;
    final result = await ref.read(subscriptionRepositoryProvider).status();
    if (!ref.mounted || writes != _writes || _inFlight != null) return;
    switch (result) {
      case Ok(:final value):
        state = AsyncData(value);
      case Err(:final failure):
        // Keep a known answer over a passing outage.
        if (!state.hasValue) state = AsyncError(failure, StackTrace.current);
    }
  }

  Future<Result<SubscriptionStatus>> _once(
    PurchaseAttempt what,
    Future<Result<SubscriptionStatus>> Function() call,
  ) {
    final running = _inFlight;
    if (running != null) return running;
    return _inFlight = () async {
      try {
        final result = await call();
        if (result case Ok(:final value) when ref.mounted) {
          _writes++;
          state = AsyncData(value);
        }
        if (ref.mounted) {
          switch (result) {
            case Ok(:final value) when value.isActive:
              break;
            case Ok():
              _notFinished(what, PurchaseNotFinishedReason.notActive);
            case Err(:final failure):
              _notFinished(what, _reasonOf(failure));
          }
        }
        return result;
      } finally {
        _inFlight = null;
      }
    }();
  }

  void _notFinished(PurchaseAttempt what, PurchaseNotFinishedReason why) => ref
      .read(analyticsProvider)
      .record(AnalyticsEvent.purchaseNotFinished(what: what, why: why));

  static PurchaseNotFinishedReason _reasonOf(Failure failure) =>
      switch (failure) {
        SubscriptionCancelledFailure() => PurchaseNotFinishedReason.cancelled,
        SubscriptionPendingFailure() => PurchaseNotFinishedReason.pending,
        SubscriptionNotAllowedFailure() => PurchaseNotFinishedReason.notAllowed,
        SubscriptionStoreUnavailableFailure() =>
          PurchaseNotFinishedReason.storeUnavailable,
        SubscriptionNotConfiguredFailure() =>
          PurchaseNotFinishedReason.notConfigured,
        _ => PurchaseNotFinishedReason.other,
      };
}

/// Whether "Continue free (test build)" was tapped on the paywall: the coach
/// and food estimates then count as unlocked until the app is closed
/// (steady#308). The proxy still decides.
@Riverpod(keepAlive: true)
class TestBuildUnlock extends _$TestBuildUnlock {
  @override
  bool build() => false;

  /// Domain event: TestBuildContinuedFree.
  void continueFreeOnTestBuild() => state = true;
}

/// Whether the coach has to be bought before it can be used here: `true`
/// only once the store has said this Apple Account has no active
/// subscription (never subscribed, or lapsed).
///
/// `false` while it's being read, and when the store couldn't say (a build
/// with no store key, an outage): the client check is a convenience, and
/// the proxy checks Apple's signed transaction itself (#182), so an
/// unknown answer never locks the coach. `false` where there's no
/// subscription at all ([subscriptionSupportAvailableProvider], the Mac).
@riverpod
bool coachNeedsSubscription(Ref ref) {
  if (!ref.watch(subscriptionSupportAvailableProvider)) return false;
  if (ref.watch(testBuildUnlockProvider)) return false;
  final status = ref.watch(subscriptionStatusControllerProvider).value;
  return status != null && !status.isActive;
}

/// [coachNeedsSubscriptionProvider] once the status has been read, for an
/// action (a tap) that has to wait for the answer. An error reads as
/// `false`, like the provider.
Future<bool> readCoachNeedsSubscription({
  required bool supported,
  required Future<SubscriptionStatus> status,
}) async {
  if (!supported) return false;
  try {
    return !(await status).isActive;
  } on Object {
    return false;
  }
}

/// The offer code to show on the paywall (#188), or `null`: only for a
/// person who used the coach on 1.0 ([earlyCoachUserRepositoryProvider]
/// says so) in a build that has a code ([earlyCoachOfferCodeProvider]). A
/// failed read is no offer.
@riverpod
Future<String?> earlyCoachOffer(Ref ref) async {
  final code = ref.watch(earlyCoachOfferCodeProvider).trim();
  final repository = ref.watch(earlyCoachUserRepositoryProvider);
  if (code.isEmpty || repository == null) return null;
  return switch (await repository.read()) {
    Ok(value: true) => code,
    _ => null,
  };
}

/// The plans on sale now, for the paywall. Auto-disposed with it, so every
/// opening asks the store again (prices and trial eligibility can change).
@Riverpod(retry: _retryUnlessFailure)
Future<SubscriptionOffer> subscriptionOffer(Ref ref) async =>
    switch (await ref.watch(subscriptionRepositoryProvider).offer()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
