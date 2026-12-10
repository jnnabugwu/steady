import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:food_log_data/food_log_data.dart';
import 'package:http/http.dart' as http;
import 'package:steady_proxy/steady_proxy.dart';

/// A request the fake proxy received.
class SentRequest {
  SentRequest(this.request, this.body);

  final http.BaseRequest request;
  final Uint8List body;

  String get path => request.url.path;
  Map<String, String> get headers => request.headers;
  Map<String, Object?> get json =>
      jsonDecode(utf8.decode(body)) as Map<String, Object?>;
}

/// Steady's proxy, in memory, as its README for steady-backend#22
/// (unmerged when this was written) describes `POST /api/food/estimate`:
/// challenges `challenge-1`, …; registrations 204; estimates answered from
/// [answers] (then a one-item estimate). Our reading of the contract, not
/// recorded proxy responses.
class FakeProxy extends http.BaseClient {
  final List<SentRequest> sent = [];
  var _challenges = 0;

  /// The next estimate answers, in order.
  final List<FutureOr<http.StreamedResponse> Function()> answers = [];

  /// When set, every request throws this instead.
  Exception? throwOnSend;

  /// Called with every request as it arrives.
  void Function(http.BaseRequest request)? onSend;

  List<SentRequest> get estimates =>
      sent.where((r) => r.path == FoodProxyWire.estimatePath).toList();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = await request.finalize().toBytes();
    sent.add(SentRequest(request, body));
    onSend?.call(request);
    if (throwOnSend case final error?) throw error;
    switch (request.url.path) {
      case SteadyProxyWire.challengePath:
        return json(200, {'challenge': 'challenge-${++_challenges}'});
      case SteadyProxyWire.registerPath:
        return http.StreamedResponse(Stream.value([]), 204);
      case FoodProxyWire.estimatePath:
        if (answers.isNotEmpty) return await answers.removeAt(0)();
        return json(200, {
          'items': [
            {
              'name': 'Scrambled eggs',
              'amount': '2 large',
              'kcal': 180,
              'proteinG': 12,
              'carbsG': 2,
              'fatG': 14,
              'confidence': 'high',
            },
          ],
          'notFood': false,
        });
    }
    return json(404, {});
  }

  /// A JSON answer.
  static http.StreamedResponse json(
    int status,
    Object body, {
    Map<String, String> headers = const {},
  }) => http.StreamedResponse(
    Stream.value(utf8.encode(jsonEncode(body))),
    status,
    headers: {'content-type': 'application/json', ...headers},
  );

  /// The proxy's error body, `{"error": {...}}`.
  static http.StreamedResponse error(
    int status,
    Map<String, Object?> error, {
    Map<String, String> headers = const {},
  }) => json(status, {'error': error}, headers: headers);
}

/// A [ProxySubscriptionProof] answering [jws].
class FakeSubscriptionProof implements ProxySubscriptionProof {
  FakeSubscriptionProof(this.jws);

  final String? jws;

  @override
  Future<String?> signedTransaction() async => jws;
}
