import 'package:analytics/analytics.dart';
import 'package:dance_video_domain/dance_video_domain.dart';
import 'package:dance_video_presentation/dance_video_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

class _Permissions implements DanceCameraPermissions {
  _Permissions({
    this.camera = DancePermission.notDetermined,
    this.cameraAnswer = DancePermission.allowed,
    this.microphoneAnswer = DancePermission.allowed,
  });

  DancePermission camera;
  DancePermission cameraAnswer;
  DancePermission microphoneAnswer;
  DancePermission microphone = DancePermission.notDetermined;
  bool asked = false;

  @override
  ResultFuture<DancePermissions> status() async =>
      Ok((camera: camera, microphone: microphone, asked: asked));

  @override
  ResultFuture<DancePermission> requestCamera() async {
    asked = true;
    return Ok(camera = cameraAnswer);
  }

  @override
  ResultFuture<DancePermission> requestMicrophone() async =>
      Ok(microphone = microphoneAnswer);
}

class _Camera implements DanceCamera {
  bool? sound;
  bool closed = false;

  @override
  Future<Result<Unit>> open({
    required DanceLens lens,
    required bool sound,
  }) async {
    this.sound = sound;
    return const Ok(unit);
  }

  @override
  Widget preview() => const SizedBox.expand();

  @override
  Future<Result<Unit>> startRecording() async => const Ok(unit);

  @override
  Future<Result<String>> stopRecording() async => const Ok('/tmp/clip.mp4');

  @override
  Future<void> close() async => closed = true;
}

class _Analytics implements Analytics {
  final events = <AnalyticsEvent>[];

  @override
  void record(AnalyticsEvent event) => events.add(event);
}

void main() {
  late _Camera camera;
  late _Analytics analytics;
  late List<String> deleted;

  Future<void> pump(WidgetTester tester, _Permissions permissions) async {
    camera = _Camera();
    analytics = _Analytics();
    deleted = [];
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          danceCameraPermissionsProvider.overrideWithValue(permissions),
          danceCameraFactoryProvider.overrideWithValue(() => camera),
          danceRecordingDeleterProvider.overrideWithValue(
            (path) async => deleted.add(path),
          ),
          analyticsProvider.overrideWithValue(analytics),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: DanceCameraModule(onClosed: () {}, onOpenSettings: () {}),
        ),
      ),
    );
    // Charles dances forever, so pumpAndSettle never would.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('explains, asks, records and deletes on close', (tester) async {
    await pump(tester, _Permissions());
    await tap(tester, 'danceCameraContinue');
    expect(camera.sound, isTrue);
    await tap(tester, 'danceCameraRecord');
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('3 s of 60'), findsOneWidget);
    await tap(tester, 'danceCameraRecord');
    expect(find.text('Filmed 3 seconds'), findsOneWidget);
    expect(analytics.events.map((e) => e.name), [
      'dance_video_permission',
      'dance_video_permission',
      'dance_video_recorded',
    ]);
    await tester.pumpWidget(const SizedBox());
    expect(deleted, ['/tmp/clip.mp4']);
  });

  testWidgets('a no to the microphone films without sound', (tester) async {
    await pump(tester, _Permissions(microphoneAnswer: DancePermission.denied));
    await tap(tester, 'danceCameraContinue');
    expect(camera.sound, isFalse);
    expect(find.text('No sound: the microphone is off.'), findsOneWidget);
  });

  testWidgets('a no to the camera offers Settings', (tester) async {
    await pump(tester, _Permissions(cameraAnswer: DancePermission.denied));
    await tap(tester, 'danceCameraContinue');
    expect(find.text('The camera is off'), findsOneWidget);
    expect(find.byKey(const Key('danceCameraSettings')), findsOneWidget);
    expect(analytics.events, hasLength(1));
  });

  testWidgets('recording stops at 60 seconds', (tester) async {
    await pump(tester, _Permissions(camera: DancePermission.allowed));
    await tap(tester, 'danceCameraRecord');
    await tester.pump(const Duration(seconds: 61));
    await tester.pump();
    expect(find.text('Filmed 60 seconds'), findsOneWidget);
  });
}
