/// Fakes of App Attest and its key store, for tests of anything built on
/// `SteadyProxyClient`. They follow our reading of `DCAppAttestService`,
/// not recorded device output: `generateKey`, `attestKey` and
/// `generateAssertion` answer made-up strings.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:steady_proxy/steady_proxy.dart';

/// An App Attest that records every call. Keys are `key-1`, `key-2`, …;
/// assertions `assertion-1`, …. Set the `*Results` queues to script a
/// failure.
class FakeAppAttest implements AppAttest {
  /// A fake whose key ids are `key-1`, … unless [realKeyIds].
  FakeAppAttest({this.realKeyIds = false});

  /// Whether key ids look like App Attest's (standard base64 of 32 bytes,
  /// which `FileAppAttestKeyStore` insists on) rather than `key-1`, ….
  final bool realKeyIds;

  /// The key id the [n]th generated key gets, when [realKeyIds].
  static String realKeyId(int n) => base64Encode(List.filled(32, n));

  /// What [isSupported] answers.
  bool supported = true;
  var _keys = 0;
  var _assertions = 0;

  /// Every `attestKey` call: the key and its clientDataHash.
  final List<(String, Uint8List)> attested = [];

  /// Every `generateAssertion` call: the key and its clientDataHash.
  final List<(String, Uint8List)> asserted = [];

  /// The next `generateKey` results, before the default.
  final List<Result<String>> keyResults = [];

  /// The next `attestKey` results, before the default.
  final List<Result<String>> attestResults = [];

  /// The next `generateAssertion` results, before the default.
  final List<Result<String>> assertionResults = [];

  /// How many keys were generated, attested or asserted with.
  int get calls => _keys + attested.length + asserted.length;

  @override
  Future<bool> isSupported() async => supported;

  @override
  ResultFuture<String> generateKey() async {
    if (keyResults.isNotEmpty) return keyResults.removeAt(0);
    _keys++;
    return Ok(realKeyIds ? realKeyId(_keys) : 'key-$_keys');
  }

  @override
  ResultFuture<String> attestKey(String keyId, Uint8List clientDataHash) async {
    attested.add((keyId, clientDataHash));
    if (attestResults.isNotEmpty) return attestResults.removeAt(0);
    return Ok('attestation-of-$keyId');
  }

  @override
  ResultFuture<String> generateAssertion(
    String keyId,
    Uint8List clientDataHash,
  ) async {
    asserted.add((keyId, clientDataHash));
    if (assertionResults.isNotEmpty) return assertionResults.removeAt(0);
    return Ok('assertion-${++_assertions}');
  }
}

/// An [AppAttestKeyStore] in memory.
class MemoryAppAttestKeyStore implements AppAttestKeyStore {
  /// A store holding [keyId], or none.
  MemoryAppAttestKeyStore([this.keyId]);

  /// The stored key id.
  String? keyId;

  /// How many times [clear] ran.
  int clears = 0;

  @override
  ResultFuture<String?> read() async => Ok(keyId);

  @override
  ResultFuture<Unit> write(String keyId) async {
    this.keyId = keyId;
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> clear() async {
    keyId = null;
    clears++;
    return const Ok(unit);
  }
}
