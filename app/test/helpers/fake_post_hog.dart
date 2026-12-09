import 'package:steady/usage_sharing.dart';

/// A [PostHogAnalytics] on an App Store install with sharing on, sending to
/// [client], so a test checks what would reach PostHog through the real
/// sink. Bind it with `postHogAnalyticsProvider.overrideWithValue`, and
/// await its `status` (in `tester.runAsync`) before checking.
PostHogAnalytics sharingPostHog(FakePostHogClient client) => PostHogAnalytics(
  client: client,
  installSource: const _AppStore(),
  store: _SharingOn(),
);

/// Records what would reach PostHog. It mirrors our reading of the SDK
/// (`capture` sends the name and properties as given, `screen` sends
/// `$screen`); the SDK itself isn't exercised.
final class FakePostHogClient implements PostHogClient {
  /// Every `capture`, in order.
  final captured = <(String, Map<String, Object>)>[];

  /// Every `screen`, in order.
  final screens = <String>[];

  /// The properties of every [captured] event named [name].
  List<Map<String, Object>> sent(String name) => [
    for (final (n, properties) in captured)
      if (n == name) properties,
  ];

  @override
  Future<void> setup({required bool optOut}) async {}

  @override
  Future<void> capture(String name, Map<String, Object> properties) async =>
      captured.add((name, properties));

  @override
  Future<void> screen(String name) async => screens.add(name);

  @override
  Future<void> optIn() async {}

  @override
  Future<void> optOut() async {}
}

final class _AppStore implements InstallSourceReader {
  const _AppStore();

  @override
  Future<InstallSource> read() async => InstallSource.appStore;
}

final class _SharingOn implements UsageSharingStore {
  @override
  Future<bool> isOff() async => false;

  @override
  Future<void> setOff({required bool off}) async {}
}
