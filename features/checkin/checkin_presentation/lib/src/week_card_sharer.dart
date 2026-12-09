import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/services.dart' show PlatformException;
import 'package:share_plus/share_plus.dart';

/// What happened in the share sheet.
enum ShareStatus {
  /// The person picked an app or action, and it finished. On iOS this is a
  /// completed share: share_plus answers with the activity type only when
  /// `UIActivityViewController`'s completion handler reports `completed`
  /// (and with an empty string otherwise, as when the person cancels inside
  /// Instagram's own composer). On Android it would only mean an app was
  /// picked; Steady ships on the iPhone only, so revisit if that changes.
  shared,

  /// The person closed the sheet without picking anything.
  dismissed,

  /// The platform doesn't say.
  unknown,
}

/// The share sheet's answer: its [status] and, when [ShareStatus.shared],
/// the [app] the person picked, as the platform names it (on iOS the
/// activity type, e.g. `com.apple.UIKit.activity.Message` or an app's
/// share extension such as Instagram's). A raw platform name: map it to a
/// fixed label before it goes anywhere (CLAUDE.md §1, usage events).
@immutable
final class ShareOutcome {
  /// Creates an outcome.
  const ShareOutcome(this.status, {this.app});

  /// What happened.
  final ShareStatus status;

  /// The app or action picked, or `null` when not [ShareStatus.shared] or
  /// unnamed.
  final String? app;

  @override
  bool operator ==(Object other) =>
      other is ShareOutcome && other.status == status && other.app == app;

  @override
  int get hashCode => Object.hash(status, app);

  @override
  String toString() => 'ShareOutcome($status, app: $app)';
}

/// Hands a rendered week-card PNG to the system share sheet.
///
/// [fileName] is what the recipient sees (without it share_plus names the
/// file with a random UUID). [origin] is the global rect of the control
/// that started the share: iPad anchors the share popover to it and
/// ignores it elsewhere.
///
/// The seam tests override (via `weekCardSharerProvider`) so they never
/// reach the share_plus plugin. Returns what happened in the sheet
/// ([ShareOutcome]), or a typed [Failure] instead of throwing, so the UI
/// never sees a raw `PlatformException` (CLAUDE.md §9).
typedef WeekCardSharer = ResultFuture<ShareOutcome> Function({
  required Uint8List png,
  required String fileName,
  Rect? origin,
});

/// The real [WeekCardSharer]: `share_plus`'s system share sheet (Messages,
/// Instagram, WhatsApp, Photos, ...).
///
/// A dismissed sheet is still `Ok`, as [ShareStatus.dismissed]: the user
/// chose not to share, which is not an error. On iOS, share_plus answers
/// with the activity type the person picked, or an empty string when they
/// closed the sheet.
ResultFuture<ShareOutcome> shareViaSystemSheet({
  required Uint8List png,
  required String fileName,
  Rect? origin,
}) async {
  try {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(png, mimeType: 'image/png')],
        fileNameOverrides: [fileName],
        sharePositionOrigin: origin,
      ),
    );
    return Ok(switch (result.status) {
      ShareResultStatus.success => ShareOutcome(
        ShareStatus.shared,
        app: result.raw.isEmpty ? null : result.raw,
      ),
      ShareResultStatus.dismissed => const ShareOutcome(ShareStatus.dismissed),
      ShareResultStatus.unavailable => const ShareOutcome(ShareStatus.unknown),
    });
  } on PlatformException catch (e) {
    return Err(
      PlatformChannelFailure(
        e.message ?? 'The share sheet failed to open.',
        code: e.code,
        cause: e,
      ),
    );
  } on Exception catch (e) {
    return Err(UnknownFailure('The share sheet failed to open.', cause: e));
  }
}
