import 'package:flutter/services.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The Save switch and its name field (#237), on the review screen and Add
/// by hand: whatever the numbers came from, the person can keep the food
/// to log again in one tap from the +.
///
/// Calls [onChanged] with `null` while the switch is off, else the name
/// (trimmed; empty while it's blank, which the screen treats as "can't
/// save yet"). The name starts as [suggestedName] and follows it until the
/// person types their own. Off, and can't be turned on, while
/// [unavailableReason] is set, which it says instead.
class SaveFoodField extends StatefulWidget {
  /// Creates the field.
  const SaveFoodField({
    required this.suggestedName,
    required this.onChanged,
    this.enabled = true,
    this.unavailableReason,
    super.key,
  });

  /// The name to start from: the item's, or the items' joined.
  final String suggestedName;

  /// The name to save as, or `null` while off.
  final ValueChanged<String?> onChanged;

  /// Whether it can be changed (not while saving).
  final bool enabled;

  /// Why this can't be saved as one food, or `null` when it can.
  final String? unavailableReason;

  @override
  State<SaveFoodField> createState() => _SaveFoodFieldState();
}

class _SaveFoodFieldState extends State<SaveFoodField> {
  var _on = false;
  var _typed = false;
  late final _name = TextEditingController(text: widget.suggestedName);

  @override
  void initState() {
    super.initState();
    // A new field starts off, so the screen's answer starts as `null` too:
    // one left over from a field that was taken away (the review's items
    // all removed, then one added back) mustn't save a food nobody asked
    // for. After this frame, since this runs inside the parent's build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_on) widget.onChanged(null);
    });
  }

  @override
  void didUpdateWidget(SaveFoodField old) {
    super.didUpdateWidget(old);
    final follow = !_typed && widget.suggestedName != _name.text;
    final turnOff = widget.unavailableReason != null && _on;
    if (!follow && !turnOff) return;
    // After this frame: this runs inside the parent's build, where the
    // text field mustn't be told to rebuild, nor the parent's state set.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        if (follow) _name.text = widget.suggestedName;
        if (turnOff) _on = false;
      });
      widget.onChanged(_on ? _name.text.trim() : null);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reason = widget.unavailableReason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Switch(
            key: const Key('foodLogSaveFood'),
            value: _on,
            onChanged: widget.enabled && reason == null
                ? (on) {
                    setState(() => _on = on);
                    widget.onChanged(on ? _name.text.trim() : null);
                  }
                : null,
            trailing: const Text(
              FoodLogCopy.saveForNextTime,
              style: SteadyType.body,
            ),
          ),
        ),
        if (reason != null)
          Text(
            reason,
            key: const Key('foodLogSaveFoodUnavailable'),
            style: _caption,
          )
        else if (_on) ...[
          const Text(FoodLogCopy.savedNameLabel, style: _caption),
          TextField(
            key: const Key('foodLogSaveFoodName'),
            controller: _name,
            enabled: widget.enabled,
            // Counted in code points, as validateSavedFood counts, not in
            // grapheme clusters as maxLength would.
            inputFormatters: const [_CodePointLimit(savedFoodMaxTextChars)],
            textCapitalization: TextCapitalization.sentences,
            onChanged: (text) {
              _typed = true;
              setState(() {});
              widget.onChanged(text.trim());
            },
          ),
          Text(
            _name.text.trim().isEmpty
                ? FoodLogCopy.savedNameNeeded
                : FoodLogCopy.savedFoodsStayHere,
            key: const Key('foodLogSaveFoodNote'),
            style: _caption,
          ),
        ],
      ],
    );
  }

  static const _caption = TextStyle(
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    color: SteadyColors.textMuted,
  );
}

/// Keeps a field's text to at most [max] Unicode code points (Dart runes):
/// an edit that would go past it is refused, keeping the text as it was.
class _CodePointLimit extends TextInputFormatter {
  const _CodePointLimit(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.text.runes.length <= max ? newValue : oldValue;
}
