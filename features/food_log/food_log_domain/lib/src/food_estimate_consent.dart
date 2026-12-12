import 'package:failures/failures.dart';

/// The food-estimate consent screen: its copy and the version of it the
/// person agrees to (App Store 5.1.2: disclose what's shared with a
/// third-party AI, and ask first). Kept in one place, so it's easy to edit,
/// and so the version sits next to the words it numbers.
///
/// Its own consent, not the coach's (docs/technical_decisions.md, "Voice
/// food logging writes to Apple Health, and is paid", item 9): an estimate
/// never sends the coach's week context, and folding food into the coach's
/// consent would ask every coach user again. **One consent covers photos and
/// descriptions** ("Steady is the food log", item 6): it hadn't shipped
/// before photos were decided, so version 1 includes them.
///
/// **Bump [currentVersion] when what's sent changes materially** (a new kind
/// of data, a different model provider), and change the copy to match.
/// Everyone who agreed to an earlier version is then asked again. A wording
/// fix that doesn't change what's sent, to whom or why doesn't need a bump.
abstract final class FoodEstimateConsent {
  /// The version of the consent text below. Agreement is stored as this
  /// number.
  static const int currentVersion = 1;

  /// The screen's title.
  static const String title = 'Food estimates';

  /// What's sent, to whom, and that nothing else is: from the decision
  /// ("Steady is the food log", item 6), plus the locale the request
  /// carries and what Steady's server checks (App Attest, the
  /// subscription), which go no further.
  static const String intro =
      'To estimate a meal, the photo you take, or the words you type or say, '
      "go to Steady's server and on to Anthropic (Claude), with your "
      "iPhone's language and region so the estimate uses your units. "
      'Nothing else is sent: no Apple Health data, no check-ins, no About '
      "me. Steady's server also checks that the request comes from Steady on "
      'this iPhone, and your subscription.';

  /// What stays on the iPhone, and for how long, one line each.
  static const List<String> staysOnPhone = [
    'Your voice stays on this iPhone.',
    _photoLine,
  ];

  static const String _photoLine =
      'A photo stays on this iPhone only while its estimate is waiting, a '
      "day at most, then it's deleted. Steady's server keeps no copy.";

  /// How long Anthropic keeps it: the same terms as the coach's
  /// (`docs/PRIVACY.md`, "Coach"; CLAUDE.md §7), in full, with the policy
  /// linked under it ([privacyPolicy]).
  static const String retention =
      "It's used only to estimate the meal. Under its API terms, Anthropic "
      "deletes it within 30 days and doesn't use it to train its models. It "
      'may keep it longer only if its automated safety systems flag it (up '
      'to two years) or the law requires it.';

  /// The link to Steady's privacy policy, under [retention].
  static const String privacyPolicy = 'Privacy policy';

  /// Nothing reaches Apple Health unchecked, and how to turn it off.
  static const String closing =
      'You check every number before anything is saved to Apple Health. You '
      'can turn estimates off any time in Settings → Food estimates.';

  /// What never sends anything.
  static const String byHand =
      "Adding by hand never sends anything to Steady's server or Anthropic.";

  /// The button that gives consent.
  static const String allow = 'Allow and continue';

  /// The button that leaves estimates off.
  static const String notNow = 'Not now';

  /// The one line under Settings → Food estimates' switch: what it sends,
  /// and that adding by hand works either way.
  static const String settingsLine =
      "Sends a meal's photo, or what you describe about it, to Anthropic for "
      'an estimate. Adding by hand works either way.';
}

/// Where the person's agreement to [FoodEstimateConsent] is kept: on this
/// iPhone only, never synced or put in iCloud storage (CLAUDE.md §7, like
/// the coach's consent). Only the agreed version's number is stored;
/// whether that's [FoodEstimateConsent.currentVersion] is the caller's
/// question.
abstract interface class FoodEstimateConsentRepository {
  /// The version of the consent text the person agreed to, or `null` if
  /// they haven't, or withdrew. A missing or unreadable store reads as
  /// `null` (not given), never as an error.
  ResultFuture<int?> readAgreedVersion();

  /// Records that the person agreed to [version] of the consent text,
  /// replacing any earlier agreement.
  ResultFuture<Unit> giveConsent(int version);

  /// Forgets any agreement: estimates are off until the person agrees
  /// again.
  ResultFuture<Unit> withdrawConsent();
}

/// The consent store couldn't be found, written or deleted (a file-system
/// error), or there's no store on this device. What's stored didn't change;
/// trying again may work.
class FoodEstimateConsentStorageFailure extends Failure {
  /// Creates a [FoodEstimateConsentStorageFailure].
  const FoodEstimateConsentStorageFailure(super.message, {super.cause});
}
