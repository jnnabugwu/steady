// These tests check the Dart side of the wire format against a fake of the
// iOS side. The fake encodes our reading of FoodEstimateChannel.swift, not
// a recording of it: a real background estimate and its notification still
// need a check on a physical iPhone (#231).
import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(foodEstimatesChannelName);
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

  group('MethodChannelFoodEstimateNotifications', () {
    test('permission decodes each status and whether Steady asked', () async {
      final notifications = MethodChannelFoodEstimateNotifications();
      for (final (wire, expected) in [
        ('allowed', EstimateNotificationPermission.allowed),
        ('denied', EstimateNotificationPermission.denied),
        ('notDetermined', EstimateNotificationPermission.notDetermined),
      ]) {
        for (final asked in [true, false]) {
          reply = (_) => {'status': wire, 'asked': asked};
          final result = await notifications.permission();
          expect(result, isA<Ok<EstimateNotificationStatus>>());
          final status = (result as Ok<EstimateNotificationStatus>).value;
          expect(status.permission, expected);
          expect(status.asked, asked);
        }
        reply = (_) => wire;
        expect(await notifications.requestPermission(), isOkWith(expected));
      }
      expect(calls.map((c) => c.method).toSet(), {
        'permission',
        'requestPermission',
      });
    });

    test('an unknown status is a failure, not a guess', () async {
      final notifications = MethodChannelFoodEstimateNotifications();
      reply = (_) => {'status': 'provisional', 'asked': false};
      expect(
        await notifications.permission(),
        isA<Err<EstimateNotificationStatus>>(),
      );
      reply = (_) => 'provisional';
      expect(
        await notifications.requestPermission(),
        isA<Err<EstimateNotificationPermission>>(),
      );
    });

    test('notifyReady sends the meal id and the copy', () async {
      final result = await MethodChannelFoodEstimateNotifications().notifyReady(
        'meal-1',
        title: 'T',
        body: 'B',
      );
      expect(result, isOkWith(unit));
      expect(calls.single.method, 'notifyReady');
      expect(calls.single.arguments, {
        'id': 'meal-1',
        'title': 'T',
        'body': 'B',
      });
    });

    test('withdraw and markAsked', () async {
      final notifications = MethodChannelFoodEstimateNotifications();
      await notifications.withdraw('meal-1');
      await notifications.markAsked();
      expect(calls.map((c) => c.method), ['withdraw', 'markAsked']);
      expect(calls.first.arguments, {'id': 'meal-1'});
      expect(calls.last.arguments, isNull);
    });

    test('takeOpenedMeals keeps the ids it can read', () async {
      reply = (_) => ['a', 3, '', 'b'];
      expect(
        await MethodChannelFoodEstimateNotifications().takeOpenedMeals(),
        isOkWith(['a', 'b']),
      );
      reply = (_) => null;
      expect(
        await MethodChannelFoodEstimateNotifications().takeOpenedMeals(),
        isOkWith(<String>[]),
      );
    });

    test('a refused post is a PlatformChannelFailure', () async {
      reply = (_) => throw PlatformException(code: 'notifyFailed');
      final result = await MethodChannelFoodEstimateNotifications().notifyReady(
        'meal-1',
        title: 'T',
        body: 'B',
      );
      expect(
        result,
        isA<Err<Unit>>().having(
          (e) => e.failure,
          'failure',
          isA<PlatformChannelFailure>().having(
            (f) => f.code,
            'code',
            'notifyFailed',
          ),
        ),
      );
    });

    test('mealsOpened fires when iOS says a notification was tapped', () async {
      final notifications = MethodChannelFoodEstimateNotifications();
      final opened = expectLater(notifications.mealsOpened, emits(null));
      await messenger.handlePlatformMessage(
        foodEstimatesChannelName,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('mealsOpened'),
        ),
        (_) {},
      );
      await opened;
    });
  });

  group('MethodChannelBackgroundWork', () {
    test('begins a task, runs the work, then ends that task', () async {
      reply = (call) => call.method == 'beginBackgroundTask' ? 42 : null;
      var ranInside = false;
      final value = await const MethodChannelBackgroundWork().run(
        'Food estimate',
        () async {
          ranInside = calls.length == 1;
          return 7;
        },
      );
      expect(value, 7);
      expect(ranInside, isTrue);
      expect(calls.map((c) => c.method), [
        'beginBackgroundTask',
        'endBackgroundTask',
      ]);
      expect(calls.first.arguments, {'name': 'Food estimate'});
      expect(calls.last.arguments, {'id': 42});
    });

    test('ends the task when the work throws', () async {
      reply = (call) => call.method == 'beginBackgroundTask' ? 1 : null;
      await expectLater(
        const MethodChannelBackgroundWork().run<int>(
          'x',
          () async => throw StateError('boom'),
        ),
        throwsStateError,
      );
      expect(calls.last.method, 'endBackgroundTask');
    });

    test('without a task (none given, or no channel), the work still '
        'runs', () async {
      reply = (_) => null;
      expect(
        await const MethodChannelBackgroundWork().run('x', () async => 1),
        1,
      );
      expect(calls.map((c) => c.method), ['beginBackgroundTask']);

      calls.clear();
      reply = (_) => throw PlatformException(code: 'nope');
      expect(
        await const MethodChannelBackgroundWork().run('x', () async => 2),
        2,
      );
      expect(calls.map((c) => c.method), ['beginBackgroundTask']);
    });
  });
}

Matcher isOkWith(Object? value) =>
    isA<Ok<Object?>>().having((ok) => ok.value, 'value', value);
