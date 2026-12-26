/// In-memory fakes of the groups repositories, for tests here and in
/// `app/`. `groups_data` runs the shared contracts against
/// `InMemoryGroupsMemberRepository` and `InMemoryGroupsRepository`.
library;

export 'testing/fake_wave_notifications.dart';
export 'testing/in_memory_groups_consent_repository.dart';
export 'testing/in_memory_groups_manage_repository.dart';
export 'testing/in_memory_groups_member_repository.dart';
export 'testing/in_memory_groups_push_repository.dart';
export 'testing/in_memory_groups_repository.dart';
export 'testing/in_memory_groups_week_repository.dart';
export 'testing/in_memory_unlocked_stickers_store.dart';
