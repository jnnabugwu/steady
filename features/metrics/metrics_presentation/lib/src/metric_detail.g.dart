// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'metric_detail.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The stored `DailyMetric` rows from [start] to [end] (local midnights,
/// inclusive), for a detail screen. The screen merges Apple Health in
/// itself, live, as the Week tab does.
///
/// An auto-dispose family (CLAUDE.md §4). A repository error arrives as a
/// typed [Failure] in `AsyncError`, without retrying.

@ProviderFor(metricRows)
final metricRowsProvider = MetricRowsFamily._();

/// The stored `DailyMetric` rows from [start] to [end] (local midnights,
/// inclusive), for a detail screen. The screen merges Apple Health in
/// itself, live, as the Week tab does.
///
/// An auto-dispose family (CLAUDE.md §4). A repository error arrives as a
/// typed [Failure] in `AsyncError`, without retrying.

final class MetricRowsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DailyMetric>>,
          List<DailyMetric>,
          FutureOr<List<DailyMetric>>
        >
    with
        $FutureModifier<List<DailyMetric>>,
        $FutureProvider<List<DailyMetric>> {
  /// The stored `DailyMetric` rows from [start] to [end] (local midnights,
  /// inclusive), for a detail screen. The screen merges Apple Health in
  /// itself, live, as the Week tab does.
  ///
  /// An auto-dispose family (CLAUDE.md §4). A repository error arrives as a
  /// typed [Failure] in `AsyncError`, without retrying.
  MetricRowsProvider._({
    required MetricRowsFamily super.from,
    required (DateTime, DateTime) super.argument,
  }) : super(
         retry: _retryUnlessFailure,
         name: r'metricRowsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$metricRowsHash();

  @override
  String toString() {
    return r'metricRowsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<List<DailyMetric>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<DailyMetric>> create(Ref ref) {
    final argument = this.argument as (DateTime, DateTime);
    return metricRows(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is MetricRowsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$metricRowsHash() => r'610bdda462dde8ce0e4f2859a9692871ec443d89';

/// The stored `DailyMetric` rows from [start] to [end] (local midnights,
/// inclusive), for a detail screen. The screen merges Apple Health in
/// itself, live, as the Week tab does.
///
/// An auto-dispose family (CLAUDE.md §4). A repository error arrives as a
/// typed [Failure] in `AsyncError`, without retrying.

final class MetricRowsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<DailyMetric>>,
          (DateTime, DateTime)
        > {
  MetricRowsFamily._()
    : super(
        retry: _retryUnlessFailure,
        name: r'metricRowsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The stored `DailyMetric` rows from [start] to [end] (local midnights,
  /// inclusive), for a detail screen. The screen merges Apple Health in
  /// itself, live, as the Week tab does.
  ///
  /// An auto-dispose family (CLAUDE.md §4). A repository error arrives as a
  /// typed [Failure] in `AsyncError`, without retrying.

  MetricRowsProvider call(DateTime start, DateTime end) =>
      MetricRowsProvider._(argument: (start, end), from: this);

  @override
  String toString() => r'metricRowsProvider';
}
