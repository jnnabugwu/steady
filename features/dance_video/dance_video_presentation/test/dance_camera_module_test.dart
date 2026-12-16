import 'dart:convert';
import 'dart:typed_data';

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

class _Composer implements DanceVideoComposer {
  DancePlacement? placement;

  @override
  ResultFuture<String> compose({
    required String videoPath,
    required List<Uint8List> frames,
    required int fps,
    required DancePlacement placement,
  }) async {
    this.placement = placement;
    return const Ok('/tmp/made.mp4');
  }
}

class _Picker implements DanceVideoPicker {
  @override
  ResultFuture<DanceChosenVideo?> pick() async => Ok((
    path: '/tmp/chosen.mov',
    poster: _png,
    width: 1920,
    height: 1080,
    seconds: 12,
  ));
}

/// A one-pixel PNG.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
  'hgGAWjR9awAAAABJRU5ErkJggg==',
);

class _Saver implements DanceVideoSaver {
  bool allowed = true;
  final saved = <String>[];

  @override
  ResultFuture<DanceSaveOutcome> save(String path) async {
    if (allowed) saved.add(path);
    return Ok((saved: allowed, asked: true));
  }
}

class _Analytics implements Analytics {
  final events = <AnalyticsEvent>[];

  @override
  void record(AnalyticsEvent event) => events.add(event);
}

void main() {
  late _Camera camera;
  late _Composer composer;
  final saver = _Saver();
  setUp(() {
    saver
      ..allowed = true
      ..saved.clear();
  });
  late List<String> shared;
  late _Analytics analytics;
  late List<String> deleted;

  Future<void> pump(
    WidgetTester tester,
    _Permissions permissions, {
    bool film = true,
  }) async {
    camera = _Camera();
    analytics = _Analytics();
    composer = _Composer();
    shared = [];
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
          danceVideoPickerProvider.overrideWithValue(_Picker()),
          danceVideoSaverProvider.overrideWithValue(saver),
          danceVideoComposerProvider.overrideWithValue(composer),
          danceFramesRendererProvider.overrideWithValue(
            (dance, {required height}) async => List.filled(72, Uint8List(0)),
          ),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: DanceCameraModule(
            onClosed: () {},
            onOpenSettings: () {},
            onShareRequested: (path, origin) async {
              shared.add(path);
              return DanceShareResult.shared;
            },
          ),
        ),
      ),
    );
    // Charles dances forever, so pumpAndSettle never would.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    if (film) {
      await tester.tap(find.byKey(const Key('danceFilm')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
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

  testWidgets('shares the made video, then deletes both', (tester) async {
    await pump(tester, _Permissions(camera: DancePermission.allowed));
    await tap(tester, 'danceCameraRecord');
    await tester.pump(const Duration(seconds: 2));
    await tap(tester, 'danceCameraRecord');
    await tap(tester, 'danceCameraShare');
    expect(shared, ['/tmp/made.mp4']);
    expect(composer.placement!.height, closeTo(0.28, 1e-9));
    expect(analytics.events.last.name, 'dance_video_shared');
    await tester.pumpWidget(const SizedBox());
    expect(deleted, ['/tmp/clip.mp4', '/tmp/made.mp4']);
  });

  testWidgets('a chosen video asks nothing and shares', (tester) async {
    final permissions = _Permissions();
    await pump(tester, permissions, film: false);
    await tap(tester, 'danceCameraSecondary');
    await tap(tester, 'danceUseVideo');
    expect(permissions.asked, isFalse);
    expect(shared, ['/tmp/made.mp4']);
    expect(analytics.events.single.properties['source'], 'chosen');
    await tester.pumpWidget(const SizedBox());
    expect(deleted, ['/tmp/chosen.mov', '/tmp/made.mp4']);
  });

  testWidgets('saves to Photos', (tester) async {
    await pump(tester, _Permissions(camera: DancePermission.allowed));
    await tap(tester, 'danceCameraRecord');
    await tap(tester, 'danceCameraRecord');
    await tap(tester, 'danceCameraExtra');
    expect(saver.saved, ['/tmp/made.mp4']);
    expect(find.text('Saved to Photos.'), findsOneWidget);
    expect(analytics.events.last.properties['result'], 'saved');
  });

  testWidgets('Photos off offers Settings', (tester) async {
    saver.allowed = false;
    await pump(tester, _Permissions(camera: DancePermission.allowed));
    await tap(tester, 'danceCameraRecord');
    await tap(tester, 'danceCameraRecord');
    await tap(tester, 'danceCameraExtra');
    expect(find.text('Open Settings'), findsOneWidget);
    expect(analytics.events.last.properties['granted'], false);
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
