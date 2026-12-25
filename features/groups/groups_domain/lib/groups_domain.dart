/// Groups (#416), iPhone only: a few friends who see each other's stones
/// for the week. This is the foundation (#409): who the person is to
/// Steady's server (`GroupsMemberRepository`), what they agreed to share
/// (`GroupsConsent`) and everything that can go wrong (`GroupsFailure`).
///
/// `package:groups_domain/testing.dart` has in-memory fakes of both
/// repositories.
library;

export 'src/groups_consent.dart';
export 'src/groups_failures.dart';
export 'src/groups_member_repository.dart';
