import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers.dart';

/// The Snap a photo screen (#230), with a camera that behaves like the
/// `camera` plugin's and a permission like iOS's.
void main() {
  late FoodFakes fakes;
  late List<String> started;
  late int describeInstead;
  late int closed;
  late int settings;

  setUp(() {
    fakes = FoodFakes();
    started = [];
    describeInstead = 0;
    closed = 0;
    settings = 0;
  });

  Future<void> pump(WidgetTester tester) async {
    await pumpFood(
      tester,
      fakes,
      FoodPhotoModule(
        onEstimateStarted: started.add,
        onDescribeInstead: () => describeInstead++,
        onClosed: () => closed++,
        onOpenSettings: () => settings++,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('first time: the line saying how long the photo is kept, '
      'before iOS’s sheet; Continue opens the camera in Food '
      'mode', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('foodPhotoAsk')), findsOneWidget);
    expect(find.text(FoodLogCopy.cameraIntroBody), findsOneWidget);
    expect(fakes.photoSource.sheetsShown, 0);
    expect(fakes.cameras, isEmpty);

    await tapKey(tester, 'foodPhotoAllowCamera');
    await tester.pumpAndSettle();
    expect(fakes.photoSource.sheetsShown, 1);
    expect(find.byKey(const Key('foodPhotoCamera')), findsOneWidget);
    expect(find.byKey(const Key('foodPhotoMode')), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(fakes.cameras.single.isOpen, isTrue);
    expect(find.byKey(const Key('fakeCameraPreview')), findsOneWidget);
    // Barcode and Label stay hidden in 1.2.0.
    expect(find.text('Barcode'), findsNothing);
    expect(find.text('Label'), findsNothing);
  });

  testWidgets('shutter, a line of text, Estimate: sent in the background as '
      'a photo meal, and the camera is let go', (tester) async {
    fakes.photoSource.reported = CameraPermission.allowed;
    await pump(tester);
    await tapKey(tester, 'foodPhotoShutter');
    await tester.pumpAndSettle();
    expect(fakes.cameras.single.taken, 1);
    expect(find.byKey(const Key('foodPhotoPreview')), findsOneWidget);
    expect(fakes.cameras.single.isOpen, isFalse);

    await tester.enterText(
      find.byKey(const Key('foodPhotoNote')),
      'I ate half',
    );
    await tapKey(tester, 'foodPhotoEstimate');
    await tester.pumpAndSettle();
    final meal = fakes.pending.stored.single;
    expect(started, [meal.id]);
    expect(meal.kind, FoodEstimateKind.photo);
    expect(meal.text, 'I ate half');
  });

  testWidgets('Retake opens the camera again', (tester) async {
    fakes.photoSource.reported = CameraPermission.allowed;
    await pump(tester);
    await tapKey(tester, 'foodPhotoShutter');
    await tester.pumpAndSettle();
    await tapKey(tester, 'foodPhotoRetake');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('foodPhotoCamera')), findsOneWidget);
    expect(fakes.cameras, hasLength(2));
    expect(fakes.cameras.last.isOpen, isTrue);
  });

  testWidgets('camera turned off: says where to turn it on, and Photos still '
      'works', (tester) async {
    fakes.photoSource = FakeFoodPhotoSource(
      reported: CameraPermission.denied,
      sheetAlreadyShown: true,
    );
    await pump(tester);
    expect(find.byKey(const Key('foodPhotoCameraOff')), findsOneWidget);
    expect(find.text(FoodLogCopy.photoCameraOff), findsOneWidget);
    expect(fakes.cameras, isEmpty);

    await tapKey(tester, 'foodPhotoOpenSettings');
    expect(settings, 1);

    fakes.photoSource.picks.add(fakeJpeg(9));
    await tapKey(tester, 'foodPhotoLibrary');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('foodPhotoPreview')), findsOneWidget);
  });

  testWidgets('a camera that won’t start says so; Photos is still there', (
    tester,
  ) async {
    fakes
      ..photoSource.reported = CameraPermission.allowed
      ..cameraFails = true;
    await pump(tester);
    expect(find.text(FoodLogCopy.cameraProblem), findsOneWidget);
    expect(find.byKey(const Key('foodPhotoLibrary')), findsOneWidget);
    // The failed camera is let go, and not retried on its own.
    expect(fakes.cameras, hasLength(1));
    expect(fakes.cameras.single.closed, 1);

    // Back in Steady, a new one opens.
    fakes.cameraFails = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(fakes.cameras, hasLength(2));
    expect(fakes.cameras.last.isOpen, isTrue);
    expect(find.byKey(const Key('fakeCameraPreview')), findsOneWidget);
  });

  testWidgets('"Describe it instead" and ✕ go to the app; closing lets the '
      'camera go and keeps nothing', (tester) async {
    fakes.photoSource.reported = CameraPermission.allowed;
    await pump(tester);
    await tapKey(tester, 'foodPhotoDescribe');
    expect(describeInstead, 1);
    await tapKey(tester, 'foodPhotoClose');
    expect(closed, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(fakes.cameras.single.isOpen, isFalse);
    expect(fakes.photoStore.photos, isEmpty);
    expect(fakes.pending.stored, isEmpty);
  });

  testWidgets('leaving the app lets the camera go; coming back opens it '
      'again', (tester) async {
    fakes.photoSource.reported = CameraPermission.allowed;
    await pump(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(fakes.cameras.single.isOpen, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(fakes.cameras.last.isOpen, isTrue);
  });
}
