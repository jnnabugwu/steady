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
/// `keepAlive`: app-scoped. Once dismissed it stays gone for the session
/// even if the seen record couldn't be written
/// ([AnnouncementsSeenThisSession]); a relaunch re-reads the record.

@ProviderFor(CurrentAnnouncement)
final currentAnnouncementProvider = CurrentAnnouncementProvider._();

/// The announcement Today shows now, or `null` for none: the first of
/// [announcementCandidatesProvider] this device hasn't seen.
///
/// Anything that fails (the candidates, the seen record) is no
/// announcement: it's never worth an error on Today.
///
/// `keepAlive`: app-scoped. Once dismissed it stays gone for the session
/// even if the seen record couldn't be written
/// ([AnnouncementsSeenThisSession]); a relaunch re-reads the record.
final class CurrentAnnouncementProvider
    extends $AsyncNotifierProvider<CurrentAnnouncement, Announcement?> {
  /// The announcement Today shows now, or `null` for none: the first of
  /// [announcementCandidatesProvider] this device hasn't seen.
  ///
  /// Anything that fails (the candidates, the seen record) is no
  /// announcement: it's never worth an error on Today.
  ///
  /// `keepAlive`: app-scoped. Once dismissed it stays gone for the session
  /// even if the seen record couldn't be written
  /// ([AnnouncementsSeenThisSession]); a relaunch re-reads the record.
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
    r'14fab0bdff08072c5759cddd8a8ad39240783d4f';

/// The announcement Today shows now, or `null` for none: the first of
/// [announcementCandidatesProvider] this device hasn't seen.
///
/// Anything that fails (the candidates, the seen record) is no
/// announcement: it's never worth an error on Today.
///
/// `keepAlive`: app-scoped. Once dismissed it stays gone for the session
/// even if the seen record couldn't be written
/// ([AnnouncementsSeenThisSession]); a relaunch re-reads the record.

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

/// The announcements for this person that were already shown on Today, in
/// the app's order: the notification center keeps them readable (#480).
/// None when either can't be read.

@ProviderFor(seenAnnouncements)
final seenAnnouncementsProvider = SeenAnnouncementsProvider._();

/// The announcements for this person that were already shown on Today, in
/// the app's order: the notification center keeps them readable (#480).
/// None when either can't be read.

final class SeenAnnouncementsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Announcement>>,
          List<Announcement>,
          FutureOr<List<Announcement>>
        >
    with
        $FutureModifier<List<Announcement>>,
        $FutureProvider<List<Announcement>> {
  /// The announcements for this person that were already shown on Today, in
  /// the app's order: the notification center keeps them readable (#480).
  /// None when either can't be read.
  SeenAnnouncementsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'seenAnnouncementsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$seenAnnouncementsHash();

  @$internal
  @override
  $FutureProviderElement<List<Announcement>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Announcement>> create(Ref ref) {
    return seenAnnouncements(ref);
  }
}

String _$seenAnnouncementsHash() => r'497784d3f552a0e099d981e03d4b1530a291289d';

/// Announcements dismissed or opened this session, so one whose seen
/// record couldn't be written doesn't come back when the candidates are
/// read again (on resume, after onboarding, after a reminder change).
///
/// `keepAlive`: for the session; in memory only.

@ProviderFor(AnnouncementsSeenThisSession)
final announcementsSeenThisSessionProvider =
    AnnouncementsSeenThisSessionProvider._();

/// Announcements dismissed or opened this session, so one whose seen
/// record couldn't be written doesn't come back when the candidates are
/// read again (on resume, after onboarding, after a reminder change).
///
/// `keepAlive`: for the session; in memory only.
final class AnnouncementsSeenThisSessionProvider
    extends $NotifierProvider<AnnouncementsSeenThisSession, Set<String>> {
  /// Announcements dismissed or opened this session, so one whose seen
  /// record couldn't be written doesn't come back when the candidates are
  /// read again (on resume, after onboarding, after a reminder change).
  ///
  /// `keepAlive`: for the session; in memory only.
  AnnouncementsSeenThisSessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'announcementsSeenThisSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$announcementsSeenThisSessionHash();

  @$internal
  @override
  AnnouncementsSeenThisSession create() => AnnouncementsSeenThisSession();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$announcementsSeenThisSessionHash() =>
    r'2cae0334c5dd80bc5e4c2b00745fa0e8ecadb4ba';

/// Announcements dismissed or opened this session, so one whose seen
/// record couldn't be written doesn't come back when the candidates are
/// read again (on resume, after onboarding, after a reminder change).
///
/// `keepAlive`: for the session; in memory only.

abstract class _$AnnouncementsSeenThisSession extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
