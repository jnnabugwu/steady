import 'package:announcements_domain/announcements_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// The announcements for this person, in order: the app's list, already
/// filtered by who each is for. None by default, so nothing shows and
/// [announcementRepositoryProvider] is never read unless the app binds
/// both (`app/lib/announcements.dart`).
@riverpod
Future<List<Announcement>> announcementCandidates(Ref ref) async => const [];

/// Which announcements this device has seen. Bound by the app to the
/// device-only `announcements.json`; throws unless bound.
///
/// `keepAlive`: cheap; the file is the state.
@Riverpod(keepAlive: true)
AnnouncementRepository announcementRepository(Ref ref) =>
    throw UnimplementedError('Override announcementRepositoryProvider in app/');
