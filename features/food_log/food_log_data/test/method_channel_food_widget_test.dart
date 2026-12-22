// These tests check the Dart side of the wire format against a fake of the
// iOS side, our reading of FoodWidgetChannel.swift, not a recording. The
// widget itself still needs a check on a physical iPhone (#234).
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(foodWidgetChannelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> calls;
  late Object? Function(MethodCall call) reply;

  setUp(() {
    calls = [];
    reply = (_) => null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return reply(call);
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  final widget = MethodChannelFoodWidget();

  test(
    'save sends the day and totals, leaving out macros it has none of',
    () async {
      final result = await widget.save(
        FoodWidgetTotals(
          day: DateTime(2026, 3, 7),
          kcal: 1240,
          meals: 3,
          proteinGrams: 62,
        ),
      );
      expect(result, isA<Ok<Unit>>());
      expect(calls.single.method, 'save');
      expect(calls.single.arguments, {
        'day': '2026-03-07',
        'kcal': 1240,
        'meals': 3,
        'protein': 62.0,
      });
    },
  );

  test('clear calls clear', () async {
    await widget.clear();
    expect(calls.single.method, 'clear');
  });

  test('a platform error is a PlatformChannelFailure', () async {
    reply = (_) => throw PlatformException(code: 'write', message: 'full');
    final result = await widget.clear();
    expect((result as Err).failure, isA<PlatformChannelFailure>());
  });

  test('a missing plugin (the Mac) is a failure, not a throw', () async {
    messenger.setMockMethodCallHandler(channel, null);
    expect(await widget.clear(), isA<Err<Unit>>());
  });
}
