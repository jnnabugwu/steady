/// Where the Groups screens send people outside Steady (#410), and the
/// links that bring them in (#413).
///
/// **An invite link** is `https://jnnabugwu.dev/steady/join#K7QM-4XRD`. The
/// code is the fragment, which a browser never sends, so no web server
/// gets it. It never reaches the router either: `SteadyApp` takes the link
/// before go_router sees it ([isGroupInviteLink]) and opens Join with only
/// the code, as the route's extra (`openGroupInvite`). So it can't be in a
/// location, a screen name, go_router's logs or its error page.
library;

import 'package:groups_domain/groups_domain.dart' show readGroupInviteCode;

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

/// The site whose `apple-app-site-association` names Steady. The app's
/// entitlement has the same one (`Runner.entitlements`).
const String groupInviteHost = 'jnnabugwu.dev';

/// The only path the association covers.
const String groupInvitePath = '/steady/join';

/// The link for the invite [code], as people read it (`K7QM-4XRD`).
Uri groupInviteLink(String code) => Uri(
  scheme: 'https',
  host: groupInviteHost,
  path: groupInvitePath,
  fragment: code,
);

/// Whether [link] is an invite, whatever its code: one that's missing or
/// malformed still opens Join, with an empty field.
bool isGroupInviteLink(Uri link) =>
    link.path == groupInvitePath || link.path == '$groupInvitePath/';

/// An invite's code on its way to Join, as a route's extra.
///
/// Its own type rather than a `String`, which go_router would write into
/// the navigation state it reports to the platform.
final class InvitedCode {
  /// Wraps [code], as people read it.
  const InvitedCode(this.code);

  /// The code. Not in [toString].
  final String code;
}

/// The code in an invite [link], as people read it, or `null` without one
/// that could work.
String? groupInviteCodeFrom(Uri link) {
  final String typed;
  try {
    typed = Uri.decodeComponent(link.fragment);
  } on Object {
    return null; // Broken percent-encoding.
  }
  final code = readGroupInviteCode(typed);
  return code == null ? null : '${code.substring(0, 4)}-${code.substring(4)}';
}
