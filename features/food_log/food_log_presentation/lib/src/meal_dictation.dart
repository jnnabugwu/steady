import 'dart:async';

import 'package:failures/failures.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:speech_domain/speech_domain.dart';
import 'package:ui_kit/ui_kit.dart';

/// The mic under Log food's text box: on-device speech-to-text (#201).
/// Free: it runs on the iPhone and sends nothing.
///
/// Renders nothing until [recognizer] says on-device recognition works
/// here, and nothing where it doesn't (the decision's item 4: the mic is
/// hidden and typing works the same).
///
/// - **The first tap, before iOS has asked,** shows a line saying the
///   voice stays on the iPhone ([FoodLogCopy.voiceStaysHere]) and a
///   Continue button; only Continue starts listening, which is when iOS
///   asks for the microphone and speech recognition.
/// - **Listening:** each transcript replaces the words said so far, after
///   whatever was typed before the tap ([onText] gets the whole text).
///   Tapping again stops and keeps it; it also stops by itself.
/// - **Turned off in Settings,** or interrupted: a line says what to do,
///   and typing still works.
class MealDictation extends StatefulWidget {
  /// Creates the mic, which adds to [currentText].
  const MealDictation({
    required this.recognizer,
    required this.currentText,
    required this.onText,
    required this.onListeningChanged,
    this.enabled = true,
    super.key,
  });

  /// On-device speech-to-text.
  final SpeechRecognizer recognizer;

  /// What's in the text box when listening starts.
  final String Function() currentText;

  /// The text box's new contents while listening.
  final ValueChanged<String> onText;

  /// Whether listening started or stopped.
  final ValueChanged<bool> onListeningChanged;

  /// Whether the mic can be tapped.
  final bool enabled;

  @override
  State<MealDictation> createState() => _MealDictationState();
}

class _MealDictationState extends State<MealDictation> {
  bool? _available;
  var _explaining = false;
  var _starting = false;
  SpeechSession? _session;
  StreamSubscription<SpeechEvent>? _events;
  String? _note;
  var _prefix = '';

  bool get _listening => _session != null;

  @override
  void initState() {
    super.initState();
    unawaited(_checkAvailable());
  }

  Future<void> _checkAvailable() async {
    final result = await widget.recognizer.isAvailable();
    if (!mounted) return;
    setState(() => _available = result.fold((_) => false, (ok) => ok));
  }

  Future<void> _tap() async {
    if (_listening) {
      await _session?.stop();
      return;
    }
    if (_starting) return;
    final permission = await widget.recognizer.permission();
    if (!mounted) return;
    switch (permission) {
      case Ok(value: SpeechPermission.notDetermined):
        setState(() {
          _explaining = true;
          _note = null;
        });
      case Ok(value: SpeechPermission.microphoneDenied):
        setState(() => _note = FoodLogCopy.microphoneOff);
      case Ok(value: SpeechPermission.speechRecognitionDenied):
        setState(() => _note = FoodLogCopy.speechRecognitionOff);
      case Ok(value: SpeechPermission.granted) || Err():
        await _start();
    }
  }

  Future<void> _start() async {
    setState(() {
      _explaining = false;
      _starting = true;
      _note = null;
    });
    final typed = widget.currentText().trim();
    _prefix = typed.isEmpty ? '' : '$typed ';
    final started = await widget.recognizer.start();
    if (!mounted) {
      if (started case Ok(:final value)) unawaited(value.cancel());
      return;
    }
    switch (started) {
      case Ok(value: final session):
        setState(() {
          _starting = false;
          _session = session;
        });
        widget.onListeningChanged(true);
        _events = session.events.listen(_onEvent, onDone: _ended);
      case Err(:final failure):
        setState(() {
          _starting = false;
          _note = _copyFor(failure);
          if (failure is SpeechNotAvailableFailure) _available = false;
        });
    }
  }

  void _onEvent(SpeechEvent event) {
    switch (event) {
      case SpeechTranscript(:final text) || SpeechFinished(:final text):
        if (text.isNotEmpty) widget.onText('$_prefix$text');
      case SpeechFailed(:final failure, :final text):
        if (text.isNotEmpty) widget.onText('$_prefix$text');
        if (mounted) setState(() => _note = _copyFor(failure));
      case SpeechLevel():
        break;
    }
  }

  void _ended() {
    _events = null;
    if (!mounted || _session == null) return;
    setState(() => _session = null);
    widget.onListeningChanged(false);
  }

  static String _copyFor(Failure failure) => switch (failure) {
    SpeechPermissionDeniedFailure(
      permission: SpeechPermissionKind.microphone,
    ) =>
      FoodLogCopy.microphoneOff,
    SpeechPermissionDeniedFailure() => FoodLogCopy.speechRecognitionOff,
    SpeechInterruptedFailure() => FoodLogCopy.listeningStopped,
    _ => FoodLogCopy.speechFailed,
  };

  @override
  void dispose() {
    unawaited(_events?.cancel());
    unawaited(_session?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_available != true) return const SizedBox.shrink();
    return Column(
      key: const Key('mealDictation'),
      spacing: 8,
      children: [
        _MicButton(
          listening: _listening,
          onPressed: widget.enabled && !_starting
              ? () => unawaited(_tap())
              : null,
        ),
        Text(
          _listening ? FoodLogCopy.listening : FoodLogCopy.tapToSpeak,
          key: const Key('mealDictationCaption'),
          style: _captionStyle(context),
        ),
        if (_explaining) ...[
          Text(
            FoodLogCopy.voiceStaysHere,
            key: const Key('mealDictationExplainer'),
            textAlign: TextAlign.center,
            style: context.steadyType.body,
          ),
          OutlineButton(
            key: const Key('mealDictationContinue'),
            onPressed: () => unawaited(_start()),
            child: const Text(FoodLogCopy.voiceContinue),
          ),
        ],
        if (_note case final note?)
          Text(
            note,
            key: const Key('mealDictationNote'),
            textAlign: TextAlign.center,
            style: context.steadyType.body,
          ),
      ],
    );
  }

  static TextStyle _captionStyle(BuildContext context) => TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: context.steadyColors.textMuted,
  );
}

/// The round mic: teal while listening, glass otherwise. 64 pt, well over
/// the 44 pt touch target.
class _MicButton extends StatelessWidget {
  const _MicButton({required this.listening, required this.onPressed});

  final bool listening;
  final VoidCallback? onPressed;

  static const double size = 64;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: listening ? 'Stop listening' : 'Speak',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Clickable(
          key: const Key('mealDictationMic'),
          onPressed: onPressed,
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          decoration: WidgetStatePropertyAll(
            BoxDecoration(
              shape: BoxShape.circle,
              color: listening
                  ? context.steadyColors.accentTeal
                  : context.steadyColors.glassControlFill,
              border: Border.all(
                color: context.steadyColors.glassControlBorder,
              ),
            ),
          ),
          child: Center(
            child: Icon(
              listening ? LucideIcons.square : LucideIcons.mic,
              size: 26,
              color: listening
                  ? context.steadyColors.onAccent
                  : context.steadyColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
