import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/pending_meals.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'food_photo_flow.g.dart';

/// Where the Snap a photo screen is (#230).
///
/// ```text
/// checking ──► askingCamera ──allowFoodCamera──► camera ─┐
///     │              │                              ▲    │ useFoodPhoto /
///     └──────────────┴────────► cameraOff ──────────┤    │ pickFoodPhoto
///                                                   │    ▼
///                                  retakeFoodPhoto ─┴─ preparing ─► chosen
///                                                                     │
///                                               estimateFoodPhoto ──► sent
/// ```
sealed class FoodPhotoState {
  const FoodPhotoState();
}

/// Reading whether Steady may use the camera.
final class FoodPhotoChecking extends FoodPhotoState {
  /// Creates the state.
  const FoodPhotoChecking();
}

/// Not asked yet: the line saying the photo is deleted once it's
/// estimated, then Continue asks iOS.
final class FoodPhotoAskingCamera extends FoodPhotoState {
  /// Creates the state.
  const FoodPhotoAskingCamera({this.problem});

  /// Why the last picture couldn't be used, if it couldn't.
  final FoodPhotoFailure? problem;
}

/// The camera is off for Steady ([restricted]: not allowed on this iPhone
/// at all). The screen says where to turn it on; Photos still works.
final class FoodPhotoCameraOff extends FoodPhotoState {
  /// Creates the state.
  const FoodPhotoCameraOff({this.restricted = false, this.problem});

  /// Whether Settings can't change it (Screen Time, a profile).
  final bool restricted;

  /// Why the last picture couldn't be used, if it couldn't.
  final FoodPhotoFailure? problem;
}

/// The camera's preview, the shutter and Photos.
final class FoodPhotoCamera extends FoodPhotoState {
  /// Creates the state.
  const FoodPhotoCamera({this.problem});

  /// Why the camera or the last picture failed, if it did.
  final FoodPhotoFailure? problem;
}

/// Shrinking the picture.
final class FoodPhotoPreparing extends FoodPhotoState {
  /// Creates the state.
  const FoodPhotoPreparing();
}

/// The shrunk photo, with an optional line of text, before Estimate.
final class FoodPhotoChosen extends FoodPhotoState {
  /// Creates the state.
  const FoodPhotoChosen(
    this.jpeg, {
    this.sending = false,
    this.notRecorded = false,
  });

  /// The photo as it would be sent: shrunk, no metadata.
  final Uint8List jpeg;

  /// Estimate was tapped and the meal is being recorded.
  final bool sending;

  /// The meal (or its photo) couldn't be kept on this iPhone.
  final bool notRecorded;
}

/// Recorded and sent for its estimate in the background: the app closes
/// the screen (Today shows the meal's row).
final class FoodPhotoSent extends FoodPhotoState {
  /// Creates the state.
  const FoodPhotoSent(this.mealId);

  /// The waiting meal's id.
  final String mealId;
}

/// Snap a photo's flow (#230): the camera permission (asked on the first
/// open, after a line saying the photo is deleted once it's estimated, and
/// whenever iOS doesn't say allowed), a picture from the camera or Photos,
/// shrunk on the phone, then sent in the background like a described meal
/// (`PendingMeals`). The camera itself lives in the screen
/// (`FoodPhotoModule`), which hands its pictures here.
///
/// One public method per domain event (CLAUDE.md §4). Auto-dispose: one
/// per opening of the screen.
@riverpod
class FoodPhotoFlow extends _$FoodPhotoFlow {
  /// Where a retake goes back to: the camera, or the camera-off screen.
  FoodPhotoState _base = const FoodPhotoCamera();

  /// Whether Steady asked iOS for the camera during this opening: a quiet
  /// re-ask happens at most once per opening, so coming back from iOS's
  /// sheet (a resume) can't ask again, and again.
  bool _askedThisOpening = false;

  /// A request to iOS is in flight.
  bool _asking = false;

  @override
  FoodPhotoState build() => const FoodPhotoChecking();

  /// Domain event: FoodCameraChecked. Reads the camera's permission: the
  /// camera when allowed; the line before iOS's sheet when Steady hasn't
  /// asked; otherwise asks again quietly, once per opening (iOS can say
  /// denied before it ever asked, and then shows its sheet), and shows
  /// where to turn it on if it's still off. Called on open and when Steady
  /// comes back.
  Future<void> checkFoodCamera() async {
    final source = ref.read(foodPhotoSourceProvider);
    if (!ref.mounted || source == null || _asking) return;
    if (state is FoodPhotoPreparing ||
        state is FoodPhotoChosen ||
        state is FoodPhotoSent) {
      return;
    }
    final status = await source.cameraPermission();
    if (!ref.mounted || _asking) return;
    switch (status) {
      case Ok(value: (permission: CameraPermission.allowed, asked: _)):
        _show(const FoodPhotoCamera());
      case Ok(value: (permission: CameraPermission.restricted, asked: _)):
        _show(const FoodPhotoCameraOff(restricted: true));
      case Ok(value: (permission: CameraPermission.notDetermined, asked: _)) ||
          Ok(value: (permission: CameraPermission.denied, asked: false)):
        _show(const FoodPhotoAskingCamera());
      case Ok(value: (permission: CameraPermission.denied, asked: true))
          when _askedThisOpening:
        _show(const FoodPhotoCameraOff());
      case Ok(value: (permission: CameraPermission.denied, asked: true)):
        await _ask(source);
      case Err():
        _show(const FoodPhotoCameraOff());
    }
  }

  /// Domain event: CameraAccessAsked. Continue on the line before iOS's
  /// sheet: asks for the camera.
  Future<void> allowFoodCamera() async {
    final source = ref.read(foodPhotoSourceProvider);
    if (!ref.mounted ||
        source == null ||
        _asking ||
        state is! FoodPhotoAskingCamera) {
      return;
    }
    await _ask(source);
  }

  Future<void> _ask(FoodPhotoSource source) async {
    _asking = true;
    _askedThisOpening = true;
    final asked = await source.requestCameraAccess();
    _asking = false;
    if (!ref.mounted) return;
    _show(switch (asked) {
      Ok(value: CameraPermission.allowed) => const FoodPhotoCamera(),
      Ok(value: CameraPermission.restricted) => const FoodPhotoCameraOff(
        restricted: true,
      ),
      _ => const FoodPhotoCameraOff(),
    });
  }

  /// Domain event: FoodCameraFailed. The camera couldn't start or take the
  /// picture: the camera screen says so (Photos still works).
  void foodCameraFailed(FoodPhotoCameraFailure failure) {
    if (!ref.mounted || state is! FoodPhotoCamera) return;
    state = FoodPhotoCamera(problem: failure);
  }

  /// Domain event: FoodPhotoPicked. Photos: the system picker, no
  /// photo-library permission. A cancel changes nothing.
  Future<void> pickFoodPhoto() async {
    final source = ref.read(foodPhotoSourceProvider);
    if (!ref.mounted || source == null || !_canTakeAPicture) return;
    final picked = await source.pickPhoto();
    if (!ref.mounted) return;
    switch (picked) {
      case Ok(value: final bytes?):
        await useFoodPhoto(bytes);
      case Ok(value: null):
        break;
      case Err(:final failure):
        _problem(
          failure is FoodPhotoFailure
              ? failure
              : FoodPhotoUnreadableFailure(cause: failure),
        );
    }
  }

  /// Domain event: FoodPhotoTaken. A picture (from the shutter, or
  /// Photos): shrunk to about 1.15 MP with no metadata, then shown with an
  /// optional line of text.
  Future<void> useFoodPhoto(Uint8List original) async {
    final shrinker = ref.read(foodPhotoShrinkerProvider);
    if (!ref.mounted || shrinker == null || !_canTakeAPicture) return;
    state = const FoodPhotoPreparing();
    final shrunk = await shrinker.shrink(original);
    if (!ref.mounted) return;
    switch (shrunk) {
      case Ok(value: final jpeg):
        state = FoodPhotoChosen(jpeg);
      case Err(:final failure):
        state = _base;
        _problem(
          failure is FoodPhotoFailure
              ? failure
              : FoodPhotoUnreadableFailure(cause: failure),
        );
    }
  }

  /// Domain event: FoodPhotoRetaken. Back to the camera (or the
  /// camera-off screen); the photo, which was only in memory, is dropped.
  void retakeFoodPhoto() {
    if (!ref.mounted) return;
    if (state case FoodPhotoChosen(sending: false)) state = _base;
  }

  /// Domain event: MealEstimateStarted (a photo). Records the meal and its
  /// photo on this iPhone and sends them for an estimate in the
  /// background, with [note] if there's one ("I ate half").
  Future<void> estimateFoodPhoto(String note, {required String locale}) async {
    final chosen = state;
    if (!ref.mounted || chosen is! FoodPhotoChosen || chosen.sending) return;
    state = FoodPhotoChosen(chosen.jpeg, sending: true);
    final text = note.trim();
    final started = await ref
        .read(pendingMealsProvider.notifier)
        .estimateMealInBackground(
          kind: FoodEstimateKind.photo,
          locale: locale,
          text: text.isEmpty ? null : text,
          jpeg: chosen.jpeg,
        );
    if (!ref.mounted) return;
    state = switch (started) {
      Ok(value: final meal) => FoodPhotoSent(meal.id),
      Err() => FoodPhotoChosen(chosen.jpeg, notRecorded: true),
    };
  }

  bool get _canTakeAPicture =>
      state is FoodPhotoCamera ||
      state is FoodPhotoCameraOff ||
      state is FoodPhotoAskingCamera;

  void _show(FoodPhotoState next) {
    state = next;
    _base = next;
  }

  void _problem(FoodPhotoFailure failure) {
    state = switch (state) {
      FoodPhotoCamera() => FoodPhotoCamera(problem: failure),
      FoodPhotoCameraOff(:final restricted) => FoodPhotoCameraOff(
        restricted: restricted,
        problem: failure,
      ),
      FoodPhotoAskingCamera() => FoodPhotoAskingCamera(problem: failure),
      final other => other,
    };
  }
}
