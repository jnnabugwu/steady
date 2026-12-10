import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:steady_proxy/steady_proxy.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(
    MethodChannelProxySubscriptionProof.channelName,
  );
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  MethodChannelProxySubscriptionProof reader() =>
      MethodChannelProxySubscriptionProof(
        products: const ['steady_monthly', 'steady_yearly'],
        timeout: const Duration(milliseconds: 100),
      );

  void answer(FutureOr<Object?> Function(MethodCall call) handler) => messenger
      .setMockMethodCallHandler(channel, (call) async => await handler(call));

  test("asks for the products' signed transaction and returns it", () async {
    MethodCall? asked;
    answer((call) {
      asked = call;
      return 'header.payload.signature';
    });
    expect(await reader().signedTransaction(), 'header.payload.signature');
    expect(asked?.method, 'signedTransaction');
    expect(asked?.arguments, {
      'products': ['steady_monthly', 'steady_yearly'],
    });
  });

  test('none is null', () async {
    answer((_) => null);
    expect(await reader().signedTransaction(), isNull);
  });

  test("anything that isn't a non-empty string is null", () async {
    for (final reply in <Object?>['', 42, <String, Object?>{}]) {
      answer((_) => reply);
      expect(await reader().signedTransaction(), isNull);
    }
  });

  test('no handler (macOS, a widget test) is null, not an error', () async {
    expect(await reader().signedTransaction(), isNull);
  });

  test('a native error is null', () async {
    answer((_) => throw PlatformException(code: 'storekit'));
    expect(await reader().signedTransaction(), isNull);
  });

  test('no answer in time is null', () async {
    answer((_) => Completer<Object?>().future);
    expect(await reader().signedTransaction(), isNull);
  });
}
