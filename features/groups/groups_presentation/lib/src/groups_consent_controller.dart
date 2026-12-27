import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'groups_consent_controller.g.dart';

/// A [Failure] was already mapped at the `_data` boundary: surface it at
/// once instead of retrying (CLAUDE.md §4).
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// Whether the person has agreed to what Groups shares, in the **current**
/// version of the consent text ([GroupsConsent.currentVersion]). An
/// agreement to an earlier version doesn't count, so a bumped version asks
/// again. A separate answer from the coach's and food estimates'.
///
/// **Nothing about the person goes to a group unless this is a settled
/// `true`** ([isGroupsConsentGiven]): the groups client reads it before
/// every request and again right before it leaves the phone
/// (`app/lib/providers.dart`). Deleting group data is the one request that
/// doesn't need it.
///
/// Read from [groupsConsentRepositoryProvider], the device-only store; with
/// none bound (the Mac, a test), not given.
///
/// `keepAlive`: the one answer for the whole app.
@Riverpod(keepAlive: true, retry: _retryUnlessFailure)
class GroupsConsentGiven extends _$GroupsConsentGiven {
  @override
  Future<bool> build() async {
    final repository = ref.watch(groupsConsentRepositoryProvider);
    if (repository == null) return false;
    return switch (await repository.readAgreedVersion()) {
      Ok(:final value) => value == GroupsConsent.currentVersion,
      Err(:final failure) => throw failure,
    };
  }

  /// Domain event: GroupsConsentGiven.
  ///
  /// "Agree and continue" on the consent screen: records agreement to
  /// [GroupsConsent.currentVersion]. Ignored while loading or once disposed.
  Future<void> giveGroupsConsent() => _write(
    (repository) => repository.giveConsent(GroupsConsent.currentVersion),
    given: true,
  );

  /// Domain event: GroupsConsentWithdrawn.
  ///
  /// Requests stop at once: the state is loading (so not given,
  /// [isGroupsConsentGiven]) from this method's first line, before the store
  /// is written. Ignored while loading or once disposed.
  Future<void> withdrawGroupsConsent() =>
      _write((repository) => repository.withdrawConsent(), given: false);

  Future<void> _write(
    ResultFuture<Unit> Function(GroupsConsentRepository repository) write, {
    required bool given,
  }) async {
    if (!ref.mounted || state.isLoading) return;
    final repository = ref.read(groupsConsentRepositoryProvider);
    state = const AsyncLoading();
    final result = repository == null
        ? const Err<Unit>(
            GroupsStorageFailure('No groups consent store on this device'),
          )
        : await write(repository);
    if (!ref.mounted) return;
    state = switch (result) {
      Ok() => AsyncData(given),
      Err(:final failure) => AsyncError(failure, StackTrace.current),
    };
  }
}

/// Whether they agreed to an earlier version of what's shared, and not yet
/// to this one ([GroupsConsent.isOutdated]): their groups are paused, and the
/// Groups tab says what changed instead of that Groups are off (#470).
@riverpod
Future<bool> groupsConsentOutdated(Ref ref) async {
  final given = await readGroupsConsent(
    ref.watch(groupsConsentGivenProvider.future),
  );
  if (given || !ref.mounted) return false;
  final repository = ref.read(groupsConsentRepositoryProvider);
  return switch (await repository?.readAgreedVersion()) {
    Ok(:final value) => GroupsConsent.isOutdated(value),
    _ => false,
  };
}

/// Whether [consent] (`groupsConsentGivenProvider`'s state) lets a request
/// send anything: only a settled `true`. Loading (including a withdrawal
/// being written) and an error are both "no".
bool isGroupsConsentGiven(AsyncValue<bool> consent) => switch (consent) {
  AsyncData(value: true) => true,
  _ => false,
};

/// The consent answer once it's read: `true` only for a yes. A store that
/// can't be read is "no".
Future<bool> readGroupsConsent(Future<bool> consent) async {
  try {
    return await consent;
  } on Object {
    return false;
  }
}
