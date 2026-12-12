import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';

import 'helpers.dart';

/// Snap a photo's flow (#230), over a camera permission that behaves like
/// iOS's (one sheet per install, which may say denied before it's shown).
void main() {
  late FoodFakes fakes;
  late ProviderContainer container;

  ProviderContainer build() => ProviderContainer(overrides: fakes.overrides)
    // Auto-dispose: keep the flow alive for the whole test.
    ..listen(foodPhotoFlowProvider, (_, _) {});

  setUp(() {
    fakes = FoodFakes();
    container = build();
  });

  tearDown(() => container.dispose());

  FoodPhotoFlow flow() => container.read(foodPhotoFlowProvider.notifier);
  FoodPhotoState state() => container.read(foodPhotoFlowProvider);
  Future<void> settle() =>
      container.read(pendingMealsProvider.notifier).settled;

  void rebuildWith(FakeFoodPhotoSource source) {
    container.dispose();
    fakes.photoSource = source;
    container = build();
  }

  group('the camera permission', () {
    test('never asked: the line first, then iOS’s sheet on Continue, then '
        'the camera', () async {
      await flow().checkFoodCamera();
      expect(state(), isA<FoodPhotoAskingCamera>());
      expect(fakes.photoSource.sheetsShown, 0);

      await flow().allowFoodCamera();
      expect(fakes.photoSource.sheetsShown, 1);
      expect(state(), isA<FoodPhotoCamera>());
    });

    test('iOS says denied before anyone asked (iOS 27): still the line, and '
        'Continue still shows the sheet', () async {
      final source = FakeFoodPhotoSource(reported: CameraPermission.denied);
      rebuildWith(source);
      await flow().checkFoodCamera();
      expect(state(), isA<FoodPhotoAskingCamera>());
      await flow().allowFoodCamera();
      expect(source.sheetsShown, 1);
      expect(state(), isA<FoodPhotoCamera>());
    });

    test('turned down on the sheet: where to turn it on', () async {
      fakes.photoSource.answer = CameraPermission.denied;
      await flow().checkFoodCamera();
      await flow().allowFoodCamera();
      expect(state(), isA<FoodPhotoCameraOff>());
      expect((state() as FoodPhotoCameraOff).restricted, isFalse);
    });

    test('asked before and denied: asked again quietly (no line), then where '
        'to turn it on', () async {
      final source = FakeFoodPhotoSource(
        reported: CameraPermission.denied,
        sheetAlreadyShown: true,
      );
      rebuildWith(source);
      await flow().checkFoodCamera();
      expect(state(), isA<FoodPhotoCameraOff>());
      expect(source.sheetsShown, 0);
    });

    test('back from the sheet (a resume): not asked again this opening, '
        'and two checks at once ask once', () async {
      final source = FakeFoodPhotoSource(
        reported: CameraPermission.denied,
        sheetAlreadyShown: true,
      );
      rebuildWith(source);
      await Future.wait([flow().checkFoodCamera(), flow().checkFoodCamera()]);
      expect(source.requests, 1);
      await flow().checkFoodCamera();
      expect(source.requests, 1);
      expect(state(), isA<FoodPhotoCameraOff>());
    });

    test('allowed in Settings since: the camera on the next check', () async {
      final source = FakeFoodPhotoSource(
        reported: CameraPermission.denied,
        sheetAlreadyShown: true,
      );
      rebuildWith(source);
      await flow().checkFoodCamera();
      source.reported = CameraPermission.allowed;
      await flow().checkFoodCamera();
      expect(state(), isA<FoodPhotoCamera>());
    });

    test('restricted: no Settings to send to', () async {
      rebuildWith(FakeFoodPhotoSource(reported: CameraPermission.restricted));
      await flow().checkFoodCamera();
      expect((state() as FoodPhotoCameraOff).restricted, isTrue);
    });
  });

  group('a picture', () {
    setUp(() async {
      fakes.photoSource.reported = CameraPermission.allowed;
      await flow().checkFoodCamera();
    });

    test('from the camera: shrunk, then shown for Estimate', () async {
      await flow().useFoodPhoto(fakeJpeg());
      final chosen = state() as FoodPhotoChosen;
      expect(fakes.shrinker.given, [fakeJpeg()]);
      expect(chosen.jpeg, isNot(fakeJpeg()));
      expect(chosen.jpeg.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
    });

    test('from Photos, with the camera off: still works', () async {
      final source = FakeFoodPhotoSource(
        reported: CameraPermission.denied,
        sheetAlreadyShown: true,
      );
      rebuildWith(source);
      await flow().checkFoodCamera();
      expect(state(), isA<FoodPhotoCameraOff>());
      source.picks.add(fakeJpeg(7));
      await flow().pickFoodPhoto();
      expect(state(), isA<FoodPhotoChosen>());
    });

    test('Photos cancelled: nothing changes', () async {
      await flow().pickFoodPhoto();
      expect(fakes.photoSource.pickerOpened, 1);
      expect(state(), isA<FoodPhotoCamera>());
    });

    test('not a picture: back to the camera, saying so', () async {
      await flow().useFoodPhoto(Uint8List.fromList([1, 2, 3]));
      expect(
        (state() as FoodPhotoCamera).problem,
        isA<FoodPhotoUnreadableFailure>(),
      );
    });

    test('Retake drops it and goes back to the camera', () async {
      await flow().useFoodPhoto(fakeJpeg());
      flow().retakeFoodPhoto();
      expect(state(), isA<FoodPhotoCamera>());
      expect(fakes.photoStore.photos, isEmpty);
    });

    test('Estimate: recorded as a photo meal with its line, its photo kept '
        'until the estimate is back, then sent', () async {
      await flow().useFoodPhoto(fakeJpeg());
      final jpeg = (state() as FoodPhotoChosen).jpeg;
      await flow().estimateFoodPhoto('  I ate half ', locale: 'en-US');

      final sent = state() as FoodPhotoSent;
      final meal = fakes.pending.stored.single;
      expect(meal.id, sent.mealId);
      expect(meal.kind, FoodEstimateKind.photo);
      expect(meal.text, 'I ate half');
      final request = fakes.estimator.sent.single as PhotoFoodEstimateRequest;
      expect(request.jpeg, jpeg);
      expect(request.requestId, meal.id);

      await settle();
      expect(fakes.photoStore.photos, isEmpty);
      expect(fakes.photoStore.deleted, [meal.id]);
    });

    test('no line: sent with no text', () async {
      await flow().useFoodPhoto(fakeJpeg());
      await flow().estimateFoodPhoto('   ', locale: 'en-US');
      expect(fakes.pending.stored.single.text, isNull);
    });

    test('the meal can’t be kept: the photo stays on screen, saying so, and '
        'nothing is sent', () async {
      fakes.photoStore.failure = const FoodPhotoStorageFailure('full');
      await flow().useFoodPhoto(fakeJpeg());
      await flow().estimateFoodPhoto('', locale: 'en-US');
      expect((state() as FoodPhotoChosen).notRecorded, isTrue);
      expect(fakes.estimator.sent, isEmpty);
    });
  });
}
