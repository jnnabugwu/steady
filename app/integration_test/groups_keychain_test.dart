// The Groups member's secret in the real Keychain (#409), through
// `steady/groups_keychain`. iOS only:
// `flutter test integration_test/groups_keychain_test.dart -d <device>`.
//
// It uses a Keychain item of its own, never the person's. On a physical
// iPhone pass --no-uninstall: by default `flutter test` uninstalls Steady
// afterwards, with everything kept only on the phone (CLAUDE.md §8).
//
// Not covered: iCloud Keychain between two iPhones, and a reinstall.
import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groups_data/groups_data.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  GroupsCredentials member(String letter) => GroupsCredentials.tryParse(
    '3f2b8c1e-7d4a-4c9b-9e21-5a6f0d8b7c43',
    letter * 43,
  )!;

  testWidgets('the real Keychain adds, reads, replaces and deletes', (
    tester,
  ) async {
    final store = KeychainGroupsCredentialsStore(account: 'integration_test');
    Future<GroupsCredentials?> read() async => switch (await store.read()) {
      Ok(:final value) => value,
      Err(:final failure) => fail('$failure (${failure.cause})'),
    };
    Future<void> ok(ResultFuture<Unit> done) async =>
        expect(await done, isA<Ok<Unit>>());

    await ok(store.clear());
    expect(await read(), isNull);
    await ok(store.write(member('a')));
    expect(await read(), member('a'));
    await ok(store.write(member('b')));
    expect(
      await KeychainGroupsCredentialsStore(account: 'integration_test')
          .read()
          .then((r) => (r as Ok<GroupsCredentials?>).value),
      member('b'),
    );
    await ok(store.clear());
    expect(await read(), isNull);
    await ok(store.clear());
  });
}
