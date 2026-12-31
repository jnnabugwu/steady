import 'package:coach_domain/coach_domain.dart' show CoachCopy;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_domain/metrics_domain.dart';
import 'package:metrics_presentation/src/live_health.dart';
import 'package:metrics_presentation/src/log_weight.dart'
    show weightUnitForRegion;
import 'package:metrics_presentation/src/metric_detail_parts.dart';
import 'package:metrics_presentation/src/metric_format.dart';
import 'package:metrics_presentation/src/weight_detail.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

const double _cmPerInch = 2.54;

/// The calorie calculator (#532): a caution, a few questions, and roughly how
/// many calories a day keep someone around their weight.
///
/// The one place Steady gives a calorie number, so it has rules of its own
/// (`docs/technical_decisions.md`, "A calorie calculator"):
/// - **Nothing entered is kept.** The answers and the range live in this
///   widget's state and go when it closes: no repository, no provider, nothing
///   sent. [onAnswered] says only that there was an answer.
/// - The range shows here and nowhere else, never beside what someone ate.
/// - No range for some answers ([whyNoRange]): under 18, pregnant or
///   breastfeeding, or underweight.
///
/// The weight starts from Apple Health's latest reading, read live.
class CalorieCalculatorModule extends ConsumerStatefulWidget {
  /// Creates the screen.
  const CalorieCalculatorModule({
    required this.today,
    required this.onClosed,
    required this.onLinkRequested,
    this.onAnswered,
    super.key,
  });

  /// Today, at local midnight.
  final DateTime today;

  /// Back was tapped.
  final VoidCallback onClosed;

  /// A study was tapped: open it in the browser.
  final void Function(Uri link) onLinkRequested;

  /// "Show the range" gave an answer. Never says which: not what was entered,
  /// the range, or whether there was one.
  final VoidCallback? onAnswered;

  /// The study the formula comes from (Mifflin and others, 1990).
  static final Uri formulaStudy = Uri.parse(
    'https://pubmed.ncbi.nlm.nih.gov/2305711/',
  );

  /// How close the formula gets (Frankenfield, 2013).
  static final Uri accuracyStudy = Uri.parse(
    'https://pubmed.ncbi.nlm.nih.gov/23631843/',
  );

  @override
  ConsumerState<CalorieCalculatorModule> createState() =>
      _CalorieCalculatorModuleState();
}

class _CalorieCalculatorModuleState
    extends ConsumerState<CalorieCalculatorModule> {
  final _weight = TextEditingController();
  final _feet = TextEditingController();
  final _inches = TextEditingController();
  final _cm = TextEditingController();
  final _age = TextEditingController();

  /// Kilograms and centimeters, or pounds and feet.
  bool _metric = false;

  /// The person chose the units, so Health's no longer do.
  bool _unitsPicked = false;

  /// The day of the Health reading in the weight field, until it's edited.
  DateTime? _weightFrom;
  bool _weightEdited = false;

  /// What this screen last put in the weight field. The field reports that
  /// as a change too, so it's how a real edit is told apart.
  String? _weightFilled;

  FormulaSex? _sex;
  UsualWeek? _week;
  bool _pregnant = false;

  /// What to check, after "Show the range" with a number that can't be right.
  String? _problem;
  _Answer? _answer;
  bool _showSource = false;

  @override
  void initState() {
    super.initState();
    final window = healthHistoryWindow(widget.today);
    // didChangeDependencies fills in what's already known.
    ref
      ..listenManual(healthWeightUnitProvider, (_, _) => _fillFromHealth())
      ..listenManual(
        healthDayTotalsProvider(window.start, window.end),
        (_, _) => _fillFromHealth(),
      );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fillFromHealth();
  }

  @override
  void dispose() {
    for (final field in [_weight, _feet, _inches, _cm, _age]) {
      field.dispose();
    }
    super.dispose();
  }

  /// Starts the weight from Health's latest reading, in Health's unit (the
  /// phone's region's until Health can say). Stones show in pounds. Never
  /// changes what the person typed or picked.
  void _fillFromHealth() {
    if (!mounted || _weightEdited || _answer != null) return;
    final window = healthHistoryWindow(widget.today);
    final unit =
        ref.read(healthWeightUnitProvider).value ??
        weightUnitForRegion(
          View.of(context).platformDispatcher.locale.countryCode,
        );
    final latest = weightReadings(
      ref.read(healthDayTotalsProvider(window.start, window.end)).value ??
          const <DateTime, HealthDayTotals>{},
    ).lastOrNull;
    setState(() {
      if (!_unitsPicked) _useMetric(unit == WeightUnit.kilograms);
      if (latest == null) return;
      _fillWeight(latest.kg);
      _weightFrom = latest.day;
    });
  }

  void _fillWeight(double kg) =>
      _weight.text = _weightFilled = _number(kg * _perKg);

  double get _perKg => _metric ? 1 : poundsPerKilogram;

  double? get _weightKg => switch (_read(_weight)) {
    final value? => value / _perKg,
    null => null,
  };

  double? get _heightCm {
    if (_metric) return _read(_cm);
    final feet = _read(_feet);
    final inches = _inches.text.trim().isEmpty ? 0.0 : _read(_inches);
    if (feet == null || inches == null || inches >= 12) return null;
    return (feet * 12 + inches) * _cmPerInch;
  }

  static double? _read(TextEditingController field) =>
      double.tryParse(field.text.trim().replaceAll(',', '.'));

  /// One decimal, and none when it's a whole number.
  static String _number(double value) {
    final text = value.toStringAsFixed(1);
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  /// Switches units, keeping what was entered.
  void _useMetric(bool metric) {
    if (metric == _metric) return;
    final kg = _weightKg;
    final cm = _heightCm;
    _metric = metric;
    if (kg != null) _fillWeight(kg);
    if (cm == null) return;
    if (metric) {
      _cm.text = _number(cm);
    } else {
      final inches = (cm / _cmPerInch).round();
      _feet.text = '${inches ~/ 12}';
      _inches.text = '${inches % 12}';
    }
  }

  bool get _filledIn =>
      _weight.text.trim().isNotEmpty &&
      (_metric ? _cm : _feet).text.trim().isNotEmpty &&
      _age.text.trim().isNotEmpty &&
      _sex != null &&
      _week != null;

  void _showRange() {
    FocusManager.instance.primaryFocus?.unfocus();
    final kg = _weightKg;
    final cm = _heightCm;
    final age = int.tryParse(_age.text.trim());
    final problem = kg == null || kg < 25 || kg > 350
        ? 'Check your weight. It doesn’t look right.'
        : cm == null || cm < 100 || cm > 250
        ? 'Check your height. It doesn’t look right.'
        : age == null || age < 1 || age > 110
        ? 'Check your age. It doesn’t look right.'
        : null;
    setState(() {
      _problem = problem;
      if (problem != null) return;
      final reason = whyNoRange(
        weightKg: kg!,
        heightCm: cm!,
        age: age!,
        pregnantOrBreastfeeding: _pregnant,
      );
      _answer = reason != null
          ? (range: null, reason: reason)
          : (
              range: maintainRange(
                weightKg: kg,
                heightCm: cm,
                age: age,
                sex: _sex!,
                week: _week!,
              ),
              reason: null,
            );
    });
    if (problem == null) widget.onAnswered?.call();
  }

  @override
  Widget build(BuildContext context) {
    final answer = _answer;
    return SteadyFlatSections(
      child: Scaffold(
        headers: [
          AppBar(
            backgroundColor: context.steadyColors.bgScreen,
            title: const Text('Calorie calculator'),
            leading: [
              Semantics(
                label: 'Back',
                button: true,
                child: IconButton.ghost(
                  key: const Key('calculatorBack'),
                  icon: const Icon(LucideIcons.chevronLeft),
                  onPressed: widget.onClosed,
                ),
              ),
            ],
          ),
        ],
        child: ListView(
          key: Key(answer == null ? 'calculatorForm' : 'calculatorAnswer'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            SteadyFlatSections.margin,
            8,
            SteadyFlatSections.margin,
            MediaQuery.paddingOf(context).bottom + 24,
          ),
          children: answer == null ? _form() : _result(answer),
        ),
      ),
    );
  }

  List<Widget> _form() {
    final from = _weightFrom;
    return [
      const _Caution(),
      const SizedBox(height: 20),
      _FieldRow(
        label: 'Weight',
        detail: from == null || _weightEdited
            ? null
            : from == widget.today
            ? 'From Apple Health, today'
            : 'From Apple Health, ${dayWithYear(from, widget.today)}',
        fields: [_field('Weight', _weight, _metric ? 'kg' : 'lb')],
      ),
      _FieldRow(
        label: 'Height',
        fields: _metric
            ? [_field('Height', _cm, 'cm')]
            : [
                _field('Height, feet', _feet, 'ft', width: 76),
                _field('Height, inches', _inches, 'in', width: 76),
              ],
      ),
      _FieldRow(label: 'Age', fields: [_field('Age', _age, 'years')]),
      Align(
        alignment: Alignment.centerLeft,
        child: SteadyLink(
          _metric ? 'Use pounds and feet' : 'Use kilograms and centimeters',
          key: const Key('calculatorUnits'),
          onPressed: () => setState(() {
            _unitsPicked = true;
            _useMetric(!_metric);
          }),
        ),
      ),
      const SizedBox(height: 16),
      const SteadySectionTitle('Sex, for the formula'),
      const SizedBox(height: 8),
      _Choices(
        labels: const {FormulaSex.female: 'Female', FormulaSex.male: 'Male'},
        picked: _sex,
        onPicked: (sex) => setState(() => _sex = sex),
      ),
      const SizedBox(height: 20),
      const SteadySectionTitle('A usual week'),
      const SizedBox(height: 8),
      _Choices(
        labels: const {
          UsualWeek.mostlySitting: 'Mostly sitting',
          UsualWeek.someWalking: 'Some walking',
          UsualWeek.activeMostDays: 'Active most days',
          UsualWeek.veryActive: 'Very active',
        },
        picked: _week,
        onPicked: (week) => setState(() => _week = week),
      ),
      const SizedBox(height: 20),
      Checkbox(
        key: const Key('calculatorPregnant'),
        state: _pregnant ? CheckboxState.checked : CheckboxState.unchecked,
        onChanged: (state) =>
            setState(() => _pregnant = state == CheckboxState.checked),
        trailing: Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'I’m pregnant or breastfeeding',
              style: context.steadyType.body,
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (_problem case final problem?) ...[
        Semantics(
          liveRegion: true,
          child: Text(
            problem,
            key: const Key('calculatorProblem'),
            style: context.steadyType.body,
          ),
        ),
        const SizedBox(height: 12),
      ],
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: PrimaryButton(
          key: const Key('calculatorShow'),
          alignment: Alignment.center,
          onPressed: _filledIn ? _showRange : null,
          child: const Text('Show the range'),
        ),
      ),
      const SizedBox(height: 12),
      const _Small('Nothing you enter here is saved or sent.'),
    ];
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String unit, {
    double width = 124,
  }) => SizedBox(
    width: width * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.6),
    child: Semantics(
      label: label,
      child: TextField(
        key: Key('calculator_$label'),
        controller: controller,
        borderRadius: BorderRadius.circular(SteadyRadii.sm),
        textAlign: TextAlign.end,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
          LengthLimitingTextInputFormatter(5),
        ],
        features: [InputFeature.trailing(Text(unit))],
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        onChanged: (_) => setState(() {
          _problem = null;
          if (controller == _weight && _weight.text != _weightFilled) {
            _weightEdited = true;
          }
        }),
      ),
    ),
  );

  List<Widget> _result(_Answer answer) => [
    if (answer.range case final range?) ...[
      Semantics(
        liveRegion: true,
        label:
            'To stay around your weight, ${formatThousands(range.low)} to '
            '${formatThousands(range.high)} calories on most days',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SteadySectionTitle('To stay around your weight'),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${formatThousands(range.low)} – '
                '${formatThousands(range.high)}',
                key: const Key('calculatorRange'),
                style: context.steadyType.metricValue.copyWith(fontSize: 34),
              ),
            ),
            Text(
              'calories on most days',
              style: context.steadyType.body.copyWith(
                color: context.steadyColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      const _Small(
        'Worked out from what you entered. Your real number could be outside '
        'this range.',
      ),
    ] else
      Semantics(
        liveRegion: true,
        child: Column(
          key: const Key('calculatorNoRange'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SteadySectionTitle('No range for this one'),
            const SizedBox(height: 6),
            Text(switch (answer.reason!) {
              NoRangeReason.notAnAdult =>
                'This only works for adults. You need different amounts '
                    'while you’re growing, so a doctor or dietitian is the '
                    'one to ask.',
              NoRangeReason.pregnantOrBreastfeeding =>
                'The formula doesn’t cover pregnancy or breastfeeding. Your '
                    'doctor or midwife can tell you what you need.',
              NoRangeReason.lowWeight =>
                'The formula isn’t a good guide for this height and weight. '
                    'A doctor or dietitian can help you work out what you '
                    'need.',
            }, style: context.steadyType.body),
          ],
        ),
      ),
    const SizedBox(height: 20),
    SteadyRow(
      key: const Key('calculatorSource'),
      label: 'Where this comes from',
      detail: 'The formula and its limits',
      onPressed: () => setState(() => _showSource = !_showSource),
    ),
    if (_showSource) _Source(onLinkRequested: widget.onLinkRequested),
    SteadyRow(
      key: const Key('calculatorChange'),
      label: 'Change my answers',
      divider: false,
      onPressed: () => setState(() {
        _answer = null;
        _showSource = false;
      }),
    ),
    const SizedBox(height: 20),
    if (answer.range != null) ...[
      Text(
        'Steady won’t save this, compare your days with it, or tell you that '
        'you went over.',
        style: context.steadyType.body,
      ),
      const SizedBox(height: 16),
      const _Small(
        'This isn’t medical advice. Talk to a doctor before changing how you '
        'eat if you have a health condition, take medicine for diabetes, or '
        'have had an eating disorder.',
      ),
      const SizedBox(height: 12),
    ],
    const _Small(CoachCopy.helpLine),
  ];
}

/// A range, or why there isn't one.
typedef _Answer = ({({int low, int high})? range, NoRangeReason? reason});

class _Caution extends StatelessWidget {
  const _Caution();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: const Key('calculatorCaution'),
    decoration: BoxDecoration(
      color: context.steadyColors.bgChip,
      borderRadius: BorderRadius.circular(SteadyRadii.md),
      border: Border.all(color: context.steadyColors.borderSubtle),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: CharlesFace(size: 40)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Go easy with this one',
                  style: context.steadyType.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Calorie numbers are rough, and they can take over. This '
                  'gives a range, not a rule, and it isn’t medical advice. '
                  'If counting has ever been hard on you, it’s fine to skip '
                  'it.',
                  style: context.steadyType.body.copyWith(
                    color: context.steadyColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// The formula, how far off it can be, and the studies (App Store 1.4.1 asks
/// calculators to say).
class _Source extends StatelessWidget {
  const _Source({required this.onLinkRequested});

  final void Function(Uri link) onLinkRequested;

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('calculatorSourceText'),
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'The Mifflin-St Jeor equation, from a 1990 study of 498 healthy '
          'adults, estimates what your body uses at rest. Steady multiplies '
          'that by how active your usual week is, then shows 10% either '
          'side.\n\n'
          'In a 2013 study of 337 adults, the resting number was within 10% '
          'for about 8 in 10 people, and for fewer people with obesity. How '
          'active a week is adds more guesswork.',
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        SteadyLink(
          'Read the 1990 study',
          key: const Key('calculatorFormulaStudy'),
          onPressed: () =>
              onLinkRequested(CalorieCalculatorModule.formulaStudy),
        ),
        SteadyLink(
          'Read the 2013 study',
          key: const Key('calculatorAccuracyStudy'),
          onPressed: () =>
              onLinkRequested(CalorieCalculatorModule.accuracyStudy),
        ),
      ],
    ),
  );
}

/// A label with its fields on the right.
class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.label, required this.fields, this.detail});

  final String label;
  final String? detail;
  final List<Widget> fields;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Each field says its own label.
            ExcludeSemantics(
              child: Text(label, style: context.steadyType.body),
            ),
            if (detail case final detail?) _Small(detail),
          ],
        ),
        Wrap(spacing: 8, runSpacing: 8, children: fields),
      ],
    ),
  );
}

/// One answer out of a few.
class _Choices<T extends Enum> extends StatelessWidget {
  const _Choices({
    required this.labels,
    required this.picked,
    required this.onPicked,
  });

  final Map<T, String> labels;
  final T? picked;
  final ValueChanged<T> onPicked;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final MapEntry(key: value, value: label) in labels.entries)
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Semantics(
            selected: value == picked,
            child: Button(
              key: Key('calculator_${value.name}'),
              style: value == picked
                  ? const ButtonStyle.primary()
                  : const ButtonStyle.secondary(),
              alignment: Alignment.center,
              onPressed: () => onPicked(value),
              child: Text(label),
            ),
          ),
        ),
    ],
  );
}

class _Small extends StatelessWidget {
  const _Small(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.steadyType.body.copyWith(
      fontSize: 13,
      color: context.steadyColors.textSecondary,
    ),
  );
}
