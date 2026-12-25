import 'dart:async';
import 'dart:convert';

import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';
import 'package:groups_data/src/groups_credentials.dart';
import 'package:groups_data/src/groups_wire.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:http/http.dart' as http;
import 'package:steady_proxy/steady_proxy.dart';

/// Requests to the groups endpoints of Steady's server
/// (`jnnabugwu/steady-backend`). iPhone only.
///
/// - **Making a member** ([createMember]) goes through the app's one
///   [SteadyProxyClient], because it needs App Attest. The body is the name
///   and nothing else: the subscription and test-install proofs that client
///   offers are left out, so a purchase is never sent with a name (and the
///   server refuses unknown fields).
/// - **Everything else** ([send]) proves itself with the member's secret and
///   goes over an HTTP client of its own, so it never waits behind a coach
///   reply or a food estimate.
///
/// **Consent**: read before a request and again right before it leaves the
/// phone. Only a caller that says `needsConsent: false` skips it.
///
/// Failures are [GroupsFailure]s, returned, never thrown. Nothing here logs.
class GroupsClient {
  /// Creates the client.
  ///
  /// `proxy` is the app's one [SteadyProxyClient]; `config` is the same one
  /// it was built with. `consentGiven` must say `true` only for a settled
  /// yes. [client] is for tests; by default this owns one ([close]).
  GroupsClient({
    required this._proxy,
    required this._config,
    required this._consentGiven,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null;

  final SteadyProxyClient _proxy;
  final SteadyProxyConfig _config;
  final bool Function() _consentGiven;
  final http.Client _client;
  final bool _ownsClient;

  /// The longest wait for a whole answer.
  final Duration timeout;

  /// Whether the person has agreed, as of now. An error reading it is a no.
  bool get hasConsent {
    try {
      return _consentGiven();
    } on Object {
      return false;
    }
  }

  /// Closes the HTTP client this made.
  void close() {
    if (_ownsClient) _client.close();
  }

  /// Makes a member called [name] and returns their credentials, which the
  /// server sends this once.
  ResultFuture<GroupsCredentials> createMember(String name) => _guarded(
    () => _proxy.send<GroupsCredentials>(
      path: GroupsWire.membersPath,
      call: ProxyCall(),
      headers: const {'accept': 'application/json'},
      guard: _requireConsent,
      responseTimeout: timeout,
      body: (_, _) => utf8.encode(jsonEncode({'name': name})),
      onResponse: (streamed) async {
        final response = await http.Response.fromStream(streamed)
            .timeout(timeout);
        if (_isError(response)) {
          final error = ProxyErrorFailure.fromResponse(
            response.statusCode,
            response.bodyBytes,
          );
          if (error.code == SteadyProxyWire.attestationFailed) {
            return const ProxyOutcome.attestationRejected();
          }
          throw _failureFor(response);
        }
        final json = decodeProxyJsonObject(response.bodyBytes);
        final credentials = GroupsCredentials.tryParse(
          json?['memberId'],
          json?['secret'],
        );
        if (credentials == null) {
          throw const GroupsServerFailure(cause: 'malformed member');
        }
        return ProxyOutcome.done(credentials);
      },
    ),
  );

  /// Sends one request as the member with [credentials] and returns the
  /// answer's JSON object, empty for a `204`.
  ///
  /// [needsConsent] is `false` only for a request that sends nothing about
  /// the person: deleting their data.
  ///
  /// [query] is only for what may be in the server's request logs, such as a
  /// day: never an ID, a code or a name.
  ResultFuture<Map<String, Object?>> send(
    String method,
    String path, {
    required GroupsCredentials credentials,
    required bool needsConsent,
    Map<String, Object?>? json,
    Map<String, String>? query,
  }) => _guarded(() async {
    if (needsConsent) _requireConsent();
    final base = _config.baseUrl;
    if (base == null) throw const ProxyNotConfiguredFailure();
    final abort = Completer<void>();
    final request =
        http.AbortableRequest(
            method,
            base.replace(path: '${base.path}$path', queryParameters: query),
            abortTrigger: abort.future,
          )
          // The secret goes to Steady's server and nowhere it points to.
          ..followRedirects = false
          ..headers.addAll({
            'accept': 'application/json',
            GroupsWire.memberIdHeader: credentials.memberId,
            GroupsWire.memberSecretHeader: credentials.secret,
          });
    if (json != null) {
      request
        ..headers['content-type'] = 'application/json'
        ..bodyBytes = utf8.encode(jsonEncode(json));
    }
    if (kDebugMode) {
      final bypass = _config.vercelProtectionBypass;
      if (bypass != null) {
        request.headers[SteadyProxyWire.vercelBypassHeader] = bypass;
      }
    }
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on TimeoutException {
      abort.complete();
      rethrow;
    }
    if (_isError(response)) throw _failureFor(response);
    if (response.statusCode == 204) return const {};
    return decodeProxyJsonObject(response.bodyBytes) ??
        (throw const GroupsServerFailure(cause: 'malformed JSON answer'));
  });

  void _requireConsent() {
    if (!hasConsent) throw const GroupsConsentNotGivenFailure();
  }

  static bool _isError(http.Response response) =>
      response.statusCode < 200 || response.statusCode >= 300;

  static GroupsFailure _failureFor(http.Response response) =>
      groupsFailureForAnswer(
        response.statusCode,
        response.bodyBytes,
        headers: response.headers,
      );

  static Future<Result<T>> _guarded<T>(Future<T> Function() request) async {
    try {
      return Ok(await request());
    } on Object catch (error) {
      return Err(groupsFailureForError(error));
    }
  }
}
