# golden_testing

How Steady's golden (picture-comparison) tests compare pictures: faint
differences at the edges of text and icons, which change with each macOS
version, are allowed; anything more fails. Tests only.

A package with goldens dev-depends on this and has a
`test/flutter_test_config.dart`:

```dart
Future<void> testExecutable(FutureOr<void> Function() testMain) =>
    withSteadyGoldens(testMain);
```

`scripts/test-goldens.sh` runs every golden test. Goldens compare on macOS
only.
