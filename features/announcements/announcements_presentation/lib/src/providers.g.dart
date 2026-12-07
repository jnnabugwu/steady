// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The announcements for this person, in order: the app's list, already
/// filtered by who each is for. None by default, so nothing shows and
/// [announcementRepositoryProvider] is never read unless the app binds
/// both (`app/lib/announcements.dart`).

@ProviderFor(announcementCandidates)
final announcementCandidatesProvider = AnnouncementCandidatesProvider._();

/// The announcements for this person, in order: the app's list, already
/// filtered by who each is for. None by default, so nothing shows and
/// [announcementRepositoryProvider] is never read unless the app binds
/// both (`app/lib/announcements.dart`).

final class AnnouncementCandidatesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Announcement>>,
          List<Announcement>,
          FutureOr<List<Announcement>>
        >
    with
        $FutureModifier<List<Announcement>>,
        $FutureProvider<List<Announcement>> {
  /// The announcements for this person, in order: the app's list, already
  /// filtered by who each is for. None by default, so nothing shows and
  /// [announcementRepositoryProvider] is never read unless the app binds
  /// both (`app/lib/announcements.dart`).
  AnnouncementCandidatesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'announcementCandidatesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$announcementCandidatesHash();

  @$internal
  @override
  $FutureProviderElement<List<Announcement>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Announcement>> create(Ref ref) {
    return announcementCandidates(ref);
  }
}

String _$announcementCandidatesHash() =>
    r'35951d716fef296c884173445d4f3e111d36c794';

/// Which announcements this device has seen. Bound by the app to the
/// device-only `announcements.json`; throws unless bound.
///
/// `keepAlive`: cheap; the file is the state.

@ProviderFor(announcementRepository)
final announcementRepositoryProvider = AnnouncementRepositoryProvider._();

/// Which announcements this device has seen. Bound by the app to the
/// device-only `announcements.json`; throws unless bound.
///
/// `keepAlive`: cheap; the file is the state.

final class AnnouncementRepositoryProvider
    extends
        $FunctionalProvider<
          AnnouncementRepository,
          AnnouncementRepository,
          AnnouncementRepository
        >
    with $Provider<AnnouncementRepository> {
  /// Which announcements this device has seen. Bound by the app to the
  /// device-only `announcements.json`; throws unless bound.
  ///
  /// `keepAlive`: cheap; the file is the state.
  AnnouncementRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'announcementRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$announcementRepositoryHash();

  @$internal
  @override
  $ProviderElement<AnnouncementRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AnnouncementRepository create(Ref ref) {
    return announcementRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnnouncementRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnnouncementRepository>(value),
    );
  }
}

String _$announcementRepositoryHash() =>
    r'ead2a8499074392a7a014f9251b75c8a5a424c3c';
