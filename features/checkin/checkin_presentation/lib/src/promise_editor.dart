import 'dart:async';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// What the promise editor returns.
typedef PromiseDraft = ({String text, bool remind});

/// The words the promise screens share.
abstract final class PromiseCopy {
  /// The editor's title.
  static const title = 'One promise for this week';

  /// Under the title.
  static const subtitle = 'Pick something you can keep on a bad day.';

  /// The field's placeholder.
  static const hint = 'I will…';

  /// Saves the promise.
  static const save = 'Make this my promise';

  /// The reminder switch.
  static const remind = 'Remind me each evening';

  /// The card with no promise.
  static const make = 'Make this week’s promise';

  /// Under it.
  static const makeHint = 'Small enough to keep on a bad day.';

  /// Makes last week's promise this week's too.
  static String keep(String last) => 'Keep last week’s: $last';

  /// Promises to start from.
  static const suggestions = [
    'Walk for 10 minutes after dinner',
    'Drink a glass of water when I wake up',
    'Be in bed by 11',
    'Eat one meal sitting down',
  ];
}

/// Asks for this week's promise, or `null` if closed. With [offerReminder]
/// (the reminder is off) there's a switch for it, on to begin with. With
/// [previous], last week's promise can be kept in one tap.
Future<PromiseDraft?> showPromiseEditor(
  BuildContext context, {
  String? initial,
  String? previous,
  bool offerReminder = false,
}) => showOverlay<PromiseDraft>(
  context,
  const DialogConfiguration(),
  builder: (_) => _PromiseEditor(
    initial: initial,
    previous: previous,
    offerReminder: offerReminder,
  ),
).future;

class _PromiseEditor extends StatefulWidget {
  const _PromiseEditor({
    required this.initial,
    required this.previous,
    required this.offerReminder,
  });

  final String? initial;
  final String? previous;
  final bool offerReminder;

  @override
  State<_PromiseEditor> createState() => _PromiseEditorState();
}

class _PromiseEditorState extends State<_PromiseEditor> {
  late final _text = TextEditingController(text: widget.initial);
  bool _remind = true;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save([String? kept]) {
    final text = kept ?? _text.text.trim();
    if (text.isEmpty) return;
    unawaited(
      closeOverlay<PromiseDraft>(context, (
        text: text,
        // Keeping last week's says nothing about the reminder.
        remind: kept == null && widget.offerReminder && _remind,
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // Opaque behind and under the card: the Today screen must not show
    // through the words.
    return Container(
      color: context.steadyColors.scrim,
      padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + keyboard),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: context.steadyColors.bgCard,
              borderRadius: BorderRadius.circular(SteadyRadii.tile),
              border: Border.all(color: context.steadyColors.overlayTint(0.10)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Text(PromiseCopy.title, style: context.steadyType.cardTitle),
                  Text(PromiseCopy.subtitle, style: context.steadyType.body),
                  if (widget.previous case final previous?)
                    PrimaryButton(
                      key: const Key('promiseKeep'),
                      onPressed: () => _save(previous),
                      child: Text(PromiseCopy.keep(previous)),
                    ),
                  for (final suggestion in PromiseCopy.suggestions)
                    OutlineButton(
                      onPressed: () => setState(() => _text.text = suggestion),
                      child: Text(suggestion),
                    ),
                  TextField(
                    key: const Key('promiseField'),
                    controller: _text,
                    placeholder: const Text(PromiseCopy.hint),
                    maxLength: weekPromiseMaxLength,
                    maxLengthEnforcement: MaxLengthEnforcement.enforced,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _save(),
                  ),
                  if (widget.offerReminder)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            PromiseCopy.remind,
                            style: context.steadyType.body,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44),
                          child: Switch(
                            key: const Key('promiseRemindSwitch'),
                            value: _remind,
                            onChanged: (value) =>
                                setState(() => _remind = value),
                          ),
                        ),
                      ],
                    ),
                  PrimaryButton(
                    key: const Key('promiseSave'),
                    onPressed: _text.text.trim().isEmpty ? null : _save,
                    alignment: Alignment.center,
                    child: const Text(PromiseCopy.save),
                  ),
                  GhostButton(
                    key: const Key('promiseCancel'),
                    onPressed: () =>
                        unawaited(closeOverlay<PromiseDraft>(context)),
                    alignment: Alignment.center,
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
