import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_consent_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'my_groups_controller.g.dart';

/// A [Failure] was already mapped at the `_data` boundary: surface it at
/// once instead of retrying (CLAUDE.md §4).
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// The groups the person is in, and the server's limit. Read again when
/// their consent changes, after they start or join one, and whenever
/// Start or Join opens (`ref.invalidate`).
///
/// With no member yet it's empty, without a request. An error is always a
/// [GroupsFailure]: without consent, a [GroupsConsentNotGivenFailure]
/// (someone who agreed before, then reinstalled Steady).
@Riverpod(retry: _retryUnlessFailure)
Future<MyGroups> myGroups(Ref ref) async {
  // Settled first: a yes still being read isn't a no.
  await readGroupsConsent(ref.watch(groupsConsentGivenProvider.future));
  return switch (await ref.read(groupsRepositoryProvider).myGroups()) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}
