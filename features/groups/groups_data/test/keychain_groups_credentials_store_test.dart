import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_domain/groups_domain.dart';

/// The Dart side over a stand-in for the channel. The real Keychain is
/// checked by `app/integration_test/groups_keychain_test.dart`.
void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel(KeychainGroupsCredentialsStore.channelName);
  final credentials = GroupsCredentials.tryParse(
    '3f2b8c1e-7d4a-4c9b-9e21-5a6f0d8b7c43',
    'S' * 43,
  )!;

  late Map<String, String> keychain;
  late KeychainGroupsCredentialsStore store;

  setUp(() {
    keychain = {};
    store = KeychainGroupsCredentialsStore();
    messenger.setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments as Map<Object?, Object?>;
      final account = args['account']! as String;
      switch (call.method) {
        case 'read':
          return keychain[account];
        case 'write':
          keychain[account] = args['value']! as String;
        case 'delete':
          keychain.remove(account);
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  });

  Object? value(Result<Object?> result) => (result as Ok<Object?>).value;

  test('nothing stored is null; write, read, clear', () async {
    expect(value(await store.read()), isNull);
    await store.write(credentials);
    expect(value(await store.read()), credentials);
    expect(keychain.keys, ['member']);
    await store.clear();
    expect(value(await store.read()), isNull);
    expect(keychain, isEmpty);
  });

  test('contents that are no member read as none', () async {
    for (final stored in [
      '',
      'not json',
      '[]',
      '{}',
      '{"memberId":"x","secret":"y"}',
      '{"memberId":1,"secret":2}',
    ]) {
      keychain['member'] = stored;
      expect(value(await store.read()), isNull, reason: stored);
    }
  });

  test('a Keychain error is a failure, never "none"', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'keychain', details: -25308),
    );
    for (final result in <Result<Object?>>[
      await store.read(),
      await store.write(credentials),
      await store.clear(),
    ]) {
      expect(
        result,
        isA<Err<Object?>>().having(
          (e) => e.failure,
          'failure',
          isA<GroupsStorageFailure>(),
        ),
      );
    }
  });

  test('the secret is never in toString', () {
    expect('$credentials', isNot(contains(credentials.secret)));
  });
}
