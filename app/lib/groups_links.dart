/// Where the Groups screens send people outside Steady (#410).
library;

/// The address someone banned from Groups can write to: the one in
/// `docs/PRIVACY.md`, "Contact" (`groups_test.dart` checks they match).
const String groupsContactEmail = 'jordannnabugwu@gmail.com';

/// An email to [groupsContactEmail] that quotes [appealCode], the short code
/// that finds the ban, when there is one.
Uri groupsAppealEmail(String? appealCode) {
  final subject = ['Steady Groups', ?appealCode].join(': ');
  return Uri(
    scheme: 'mailto',
    path: groupsContactEmail,
    // Not `queryParameters`: it writes spaces as `+`, which Mail shows.
    query: 'subject=${Uri.encodeComponent(subject)}',
  );
}

/// Steady's page on the App Store, shared with an invite for the friend who
/// doesn't have it. No country in it, so it opens their own store.
final Uri steadyAppStoreUrl = Uri.https('apps.apple.com', '/app/id6826394186');
