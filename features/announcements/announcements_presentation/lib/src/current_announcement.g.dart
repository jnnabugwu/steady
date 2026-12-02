// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'current_announcement.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The announcement Today shows now, or `null` for none: the first of
/// [announcementCandidatesProvider] this device hasn't seen.
///
/// Anything that fails (the candidates, the seen record) is no
/// announcement: it's never worth an error on Today.
///
/// `keepAlive`: once dismissed it stays gone for the session even if the
/// seen record couldn't be written; it's re-read on the next launch.

@ProviderFor(CurrentAnnouncement)
final currentAnnouncementProvider = CurrentAnnouncementProvider._();

/// The announcement Today shows now, or `null` for none: the first of
/// [announcementCandidatesProvider] this device hasn't seen.
///
/// Anything that fails (the candidates, the seen record) is no
/// announcement: it's never worth an error on Today.
///
/// `keepAlive`: once dismissed it stays gone for the session even if the
/// seen record couldn't be written; it's re-read on the next launch.
final class CurrentAnnouncementProvider
    extends $AsyncNotifierProvider<CurrentAnnouncement, Announcement?> {
  /// The announcement Today shows now, or `null` for none: the first of
  /// [announcementCandidatesProvider] this device hasn't seen.
  ///
  /// Anything that fails (the candidates, the seen record) is no
  /// announcement: it's never worth an error on Today.
  ///
  /// `keepAlive`: once dismissed it stays gone for the session even if the
  /// seen record couldn't be written; it's re-read on the next launch.
  CurrentAnnouncementProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentAnnouncementProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentAnnouncementHash();

  @$internal
  @override
  CurrentAnnouncement create() => CurrentAnnouncement();
}

String _$currentAnnouncementHash() =>
    r'5588fbcfec99b15032135f709905d68d9ee4f73c';

/// The announcement Today shows now, or `null` for none: the first of
/// [announcementCandidatesProvider] this device hasn't seen.
///
/// Anything that fails (the candidates, the seen record) is no
/// announcement: it's never worth an error on Today.
///
/// `keepAlive`: once dismissed it stays gone for the session even if the
/// seen record couldn't be written; it's re-read on the next launch.

abstract class _$CurrentAnnouncement extends $AsyncNotifier<Announcement?> {
  FutureOr<Announcement?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Announcement?>, Announcement?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Announcement?>, Announcement?>,
              AsyncValue<Announcement?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
