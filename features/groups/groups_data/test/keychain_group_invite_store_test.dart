import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_domain/groups_domain.dart';

/// The Dart side over a stand-in for the channel (#410).
void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel(GroupsKeychainItem.channelName);
  final invite = GroupInvite(
    groupId: 'group-1',
    code: 'K7QM4XRD',
    expiresAt: DateTime.utc(2026, 12, 31, 9, 30, 15, 250),
  );

  late Map<String, String> keychain;
  late KeychainGroupInviteStore store;

  setUp(() {
    keychain = {'member': 'the secret'};
    store = KeychainGroupInviteStore();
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

  test("nothing stored is none; write, read, clear, and the member's item "
      'is never touched', () async {
    expect(value(await store.read()), isEmpty);
    await store.write([invite]);
    expect(value(await store.read()), [invite]);
    expect(keychain.keys, ['member', 'invites']);
    await store.clear();
    expect(value(await store.read()), isEmpty);
    expect(keychain, {'member': 'the secret'});
  });

  test("contents that aren't codes read as none, entry by entry", () async {
    for (final stored in ['', 'not json', '{}', '[1, {"groupId": "a"}]']) {
      keychain['invites'] = stored;
      expect(value(await store.read()), isEmpty, reason: stored);
    }
    keychain['invites'] =
        '[{"groupId":7},{"groupId":"group-1","code":"K7QM4XRD",'
        '"expiresAt":"2026-12-31T09:30:15.250Z"}]';
    expect(value(await store.read()), [invite]);
  });

  test('a Keychain error is a failure, never "none", and names no '
      'code', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'keychain', details: -25308),
    );
    for (final result in <Result<Object?>>[
      await store.read(),
      await store.write([invite]),
      await store.clear(),
    ]) {
      expect(
        result,
        isA<Err<Object?>>().having(
          (e) => e.failure,
          'failure',
          isA<GroupsStorageFailure>().having(
            (f) => f.message,
            'message',
            isNot(contains('K7QM')),
          ),
        ),
      );
    }
  });
}
