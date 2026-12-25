/// Where the Groups screens send people outside Steady (#410).
library;

/// The address someone banned from Groups can write to: the one in
/// `docs/PRIVACY.md`, "Contact" (`groups_test.dart` checks they match).
const String groupsContactEmail = 'jordannnabugwu@gmail.com';

/// An email to [groupsContactEmail] that quotes [appealCode], the short code
/// that finds the ban, when there is one.
Uri groupsAppealEmail(String? appealCode) {
  final subject = [
    'Steady Groups',
    if (appealCode != null) appealCode,
  ].join(': ');
  return Uri(
    scheme: 'mailto',
    path: groupsContactEmail,
    // Not `queryParameters`: it writes spaces as `+`, which Mail shows.
    query: 'subject=${Uri.encodeComponent(subject)}',
  );
}

/// Steady's page on the App Store, shared with an invite.
///
/// **Not filled in yet:** its address isn't written down anywhere in this
/// repository. Until it is, an invite is shared without a link. Set it
/// (`https://apps.apple.com/app/id<number>`) before Groups is released.
const Uri? steadyAppStoreUrl = null;
