/// User-facing coach copy the screens show, kept in one place (#80, #82).
///
/// The coach's instructions and guardrails live on the proxy now
/// (`jnnabugwu/steady-backend`, `src/coach/instructions.ts`, with a test per
/// constraint), so a fix ships without App Review. [helpLine]'s numbers are
/// the ones the proxy's instructions point to, and the proxy's tests check
/// its copy of this line word for word.
abstract final class CoachCopy {
  /// The "not medical advice" note for the coach screens (App Store 1.4.1;
  /// `docs/PRIVACY.md`): on Talk to Charles and at the top of every live
  /// session. It says he's an AI first (#433), in every state: locked, off
  /// or ready.
  static const String notMedicalAdvice =
      "Charles is an AI coach, not a person. This isn't medical advice, and "
      "he can't diagnose or treat anything. For questions about your health, "
      'talk to a doctor.';

  /// The line under the message box in a live session (#433).
  static const String canBeWrong =
      'Charles is AI and can be wrong. Not medical advice.';

  /// The button that opens the consent screen, wherever the coach is off.
  static const String turnOn = 'Turn on your AI coach';

  /// Charles's greeting on Talk to Charles when a chat can start.
  static const String greeting = "Hey, good to see you. What's on your mind?";

  /// His greeting when one can't yet (not subscribed, off or unavailable).
  static const String introduction = "Hey, I'm Charles, Steady's AI coach.";

  /// Where the coach points someone who mentions disordered eating,
  /// feeling out of control with food, or a crisis. Shown when the model
  /// refuses a reply (`CoachRefusalFailure`). The same numbers as the
  /// proxy's instructions and the cravings Settings card.
  static const String helpLine =
      "If food ever feels out of control, you don't have to sort it out "
      "alone. ANAD's free eating disorders helpline is open on weekdays at "
      '1-888-375-7767. In a crisis, call or text 988.';
}
