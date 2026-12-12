import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [FoodPhotoSource] that behaves like iOS's camera permission and photo
/// picker:
///
/// - iOS shows the camera's sheet once per install. Until then it may
///   report [reported] (even `denied`, as iOS 27 can before anyone was
///   asked), and [requestCameraAccess] shows the sheet, answered with
///   [answer]. After that, asking again shows nothing and returns what it
///   says now.
/// - `restricted` can't be changed by asking.
/// - [pickPhoto] answers from [picks] (then `null`, a cancel).
class FakeFoodPhotoSource implements FoodPhotoSource {
  /// A fake reporting [reported] before the sheet, answered with [answer].
  FakeFoodPhotoSource({
    this.reported = CameraPermission.notDetermined,
    this.answer = CameraPermission.allowed,
    bool sheetAlreadyShown = false,
  }) : _sheetShown = sheetAlreadyShown,
       asked = sheetAlreadyShown;

  /// What iOS reports now.
  CameraPermission reported;

  /// What the person taps on the sheet.
  CameraPermission answer;

  bool _sheetShown;

  /// Whether Steady asked on this install.
  bool asked;

  /// How many times iOS's sheet showed.
  int sheetsShown = 0;

  /// How many times Steady asked ([requestCameraAccess]), sheet or not.
  int requests = 0;

  /// The next pictures the picker returns, in order.
  final List<Uint8List> picks = [];

  /// How many times the picker opened.
  int pickerOpened = 0;

  /// When set, every call fails with it.
  Failure? failure;

  @override
  ResultFuture<CameraPermissionStatus> cameraPermission() async {
    if (failure case final failure?) return Err(failure);
    return Ok((permission: reported, asked: asked));
  }

  @override
  ResultFuture<CameraPermission> requestCameraAccess() async {
    if (failure case final failure?) return Err(failure);
    requests++;
    asked = true;
    if (reported == CameraPermission.restricted ||
        reported == CameraPermission.allowed) {
      return Ok(reported);
    }
    if (!_sheetShown) {
      _sheetShown = true;
      sheetsShown++;
      reported = answer;
    }
    return Ok(reported);
  }

  @override
  ResultFuture<Uint8List?> pickPhoto() async {
    if (failure case final failure?) return Err(failure);
    pickerOpened++;
    return Ok(picks.isEmpty ? null : picks.removeAt(0));
  }
}
