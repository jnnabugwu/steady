import 'dart:ui' show Rect;

import 'package:failures/failures.dart';
import 'package:share_plus/share_plus.dart';

/// Hands an invite's [text] to the system share sheet. [origin] is the
/// global rect of the button that opened it, where iPad anchors the sheet.
///
/// The seam tests override (`groupInviteSharerProvider`). Closing the sheet
/// without sharing is `Ok`: it's not an error.
typedef GroupInviteSharer = ResultFuture<Unit> Function(
  String text, {
  Rect? origin,
});

/// The real [GroupInviteSharer]: `share_plus`'s system share sheet.
ResultFuture<Unit> shareInviteViaSystemSheet(
  String text, {
  Rect? origin,
}) async {
  try {
    await SharePlus.instance.share(
      ShareParams(text: text, sharePositionOrigin: origin),
    );
    return const Ok(unit);
  } on Exception catch (e) {
    return Err(UnknownFailure('The share sheet failed to open.', cause: e));
  }
}
