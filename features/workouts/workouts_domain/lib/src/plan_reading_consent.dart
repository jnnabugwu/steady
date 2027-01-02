/// The consent screen before Steady first reads a workout plan: its copy and
/// the version of it the person agrees to (App Store 5.1.2: disclose what's
/// shared with a third-party AI, and ask first). Kept in one place, so the
/// version sits next to the words it numbers.
///
/// Its own consent, never the coach's or food estimates'
/// (docs/technical_decisions.md, "Workout plans: bring your own, and log
/// it"). The same facts as `docs/PRIVACY.md`, "Reading a workout plan":
/// change them together.
///
/// **[onPhone] holds only while pictures are read on the iPhone.** If that
/// doesn't work well enough (#560) and a picture is sent instead, these
/// words and `docs/PRIVACY.md` change first.
///
/// **Bump [currentVersion] when what's sent changes materially** (a new kind
/// of data, a different model provider), and change the copy to match.
/// Everyone who agreed to an earlier version is then asked again. A wording
/// fix that doesn't change what's sent, to whom or why doesn't need a bump.
abstract final class PlanReadingConsent {
  /// The version of the consent text below. Agreement is stored as this
  /// number.
  static const int currentVersion = 1;

  /// The screen's title.
  static const String title = 'Before Steady reads your plan';

  /// The heading over [sent], [onPhone] and [serverChecks].
  static const String sentTitle = 'What gets sent';

  /// What's sent, and to whom. The words go as written, so this never
  /// promises that something personal in the plan stays behind.
  static const String sent =
      "The words in your plan go through Steady's server, which keeps no "
      'copy, to Anthropic, whose AI (Claude) sorts them into days and '
      'exercises. They go as written, so a name or an injury in your plan '
      "goes too. Your iPhone's language and region go with them.";

  /// What stays on the iPhone.
  static const String onPhone =
      'Photos, PDFs and recordings are turned into words on your iPhone and '
      "aren't sent. Steady doesn't add your name, your Apple Health data, "
      'your check-ins or what you lift.';

  /// What Steady's server checks (App Attest, the subscription). Neither
  /// goes on to Anthropic.
  static const String serverChecks =
      "Steady's server also checks that the request comes from Steady on "
      'this iPhone, and your subscription. Neither check goes to Anthropic.';

  /// The heading over [retention].
  static const String retentionTitle = "How long it's kept";

  /// How long Anthropic keeps it: the same terms as the coach's and food
  /// estimates' (`docs/PRIVACY.md`, "Coach"; CLAUDE.md §7), in full.
  static const String retention =
      'Under its API terms, Anthropic deletes the words within 30 days and '
      "doesn't use them to train its models. It may keep them longer only if "
      'its automated safety systems flag them (up to two years) or the law '
      'requires it.';

  /// The heading over [notATrainer].
  static const String notATrainerTitle = "Steady isn't a trainer or a doctor";

  /// Steady copies a plan and never judges it.
  static const String notATrainer =
      "Steady copies your plan. It can't tell whether the plan is right for "
      'you. Stop if something hurts, and ask a doctor about injuries.';

  /// The box to tick before [agree] can be tapped. It starts empty.
  static const String acknowledgement =
      "I've read this, and I'm responsible for how I train";

  /// The button that gives consent.
  static const String agree = 'Agree and continue';

  /// The button that leaves plan reading off.
  static const String notNow = 'Not now';
}
