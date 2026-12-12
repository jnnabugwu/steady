// These tests drive a fake of the native side that follows the
// `steady/label_reader` contract (`LabelReaderChannel`). They check the
// mapping to `NutritionLabel` and to typed failures. They don't show that
// the camera or Vision behave the way the fake does: what Vision reads from
// real panels is in `nutrition_label_eval_test.dart`, and the camera only a
// device run shows.
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(LabelReaderChannel.name);
  late List<MethodCall> calls;

  void answer(Object? Function(MethodCall call) handler) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return handler(call);
          });

  setUp(() => calls = []);
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  Map<String, Object> piece(String text, double y) => {
    'text': text,
    'x': 0.05,
    'y': y,
    'w': 0.6,
    'h': 0.03,
  };

  test('reads what Vision found into a label', () async {
    answer(
      (_) => {
        'status': 'read',
        'text': [
          piece('Serving size 1 bar (40g)', 0.1),
          piece('Calories 190', 0.2),
          piece('Total Fat 7g', 0.3),
          piece('Total Carbohydrate 29g', 0.4),
          piece('Protein 4g', 0.5),
          {'text': 'malformed'},
        ],
      },
    );
    final result = await MethodChannelLabelReader().readLabel();
    expect(calls.single.method, LabelReaderChannel.readMethod);
    expect(
      (result as Ok<NutritionLabel?>).value,
      const NutritionLabel(
        kcal: 190,
        fatGrams: 7,
        carbsGrams: 29,
        proteinGrams: 4,
        servingSize: '1 bar (40g)',
      ),
    );
  });

  test('a closed camera is no label, not a failure', () async {
    answer((_) => {'status': 'cancelled'});
    final result = await MethodChannelLabelReader().readLabel();
    expect((result as Ok<NutritionLabel?>).value, isNull);
  });

  test('a photo with no panel is an empty label', () async {
    answer((_) => {'status': 'read', 'text': <Object>[]});
    final result = await MethodChannelLabelReader().readLabel();
    expect((result as Ok<NutritionLabel?>).value!.isEmpty, isTrue);
  });

  for (final (code, type) in [
    (LabelReaderChannel.cameraDeniedCode, FoodCameraDeniedFailure),
    (LabelReaderChannel.cameraUnavailableCode, FoodCameraUnavailableFailure),
    (LabelReaderChannel.recognitionFailedCode, FoodCameraFailedFailure),
    ('somethingNew', FoodCameraFailedFailure),
  ]) {
    test('maps $code to $type', () async {
      answer((_) => throw PlatformException(code: code));
      final result = await MethodChannelLabelReader().readLabel();
      expect((result as Err).failure.runtimeType, type);
    });
  }

  test('no native side (the Mac) is no camera', () async {
    final result = await MethodChannelLabelReader().readLabel();
    expect((result as Err).failure, isA<FoodCameraUnavailableFailure>());
  });

  test('an answer outside the contract fails', () async {
    answer((_) => {'status': 'what'});
    expect(
      ((await MethodChannelLabelReader().readLabel()) as Err).failure,
      isA<FoodCameraFailedFailure>(),
    );
    answer((_) => 'read');
    expect(
      ((await MethodChannelLabelReader().readLabel()) as Err).failure,
      isA<FoodCameraFailedFailure>(),
    );
  });
}
