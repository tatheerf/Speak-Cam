import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speak_cam/app/app.dart';
import 'package:speak_cam/features/camera/services/camera_service.dart';
import 'package:speak_cam/features/camera/views/photo_viewer_screen.dart';

void main() {
  testWidgets('Camera screen shows placeholder and switches cameras', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(SpeakCamApp(cameraService: _FakeCameraService()));
    await tester.pump();

    expect(find.text('SpeakCam'), findsOneWidget);

    await tester.tap(find.byTooltip('Switch camera'));
    await tester.pump();

    await tester.tap(find.byTooltip('Capture'));
    await tester.pump();

    expect(find.text('SpeakCam'), findsOneWidget);
    expect(find.byTooltip('Capture'), findsOneWidget);
  });

  testWidgets('A camera failure does not change the selected camera', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SpeakCamApp(cameraService: _FakeCameraService(throwOnSwitch: true)),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Switch camera'));
    await tester.pump();

    expect(find.text('SpeakCam'), findsOneWidget);
    expect(find.text('Exception: switch failed'), findsOneWidget);
  });

  testWidgets('Camera screen shows an error when opening the camera fails', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SpeakCamApp(
        cameraService: _FakeCameraService(
          initializeError: Exception('Camera permission is required'),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text('Exception: Camera permission is required'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('Flash control cycles Off, Auto, and On', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(SpeakCamApp(cameraService: _FakeCameraService()));
    await tester.pump();

    expect(find.byTooltip('Flash off'), findsOneWidget);

    await tester.tap(find.byTooltip('Flash off'));
    await tester.pump();
    expect(find.byTooltip('Flash auto'), findsOneWidget);

    await tester.tap(find.byTooltip('Flash auto'));
    await tester.pump();
    expect(find.byTooltip('Flash on'), findsOneWidget);
  });

  testWidgets('Flash stays off when the camera does not support it', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SpeakCamApp(
        cameraService: _FakeCameraService(
          supportedFlashModes: const [FlashMode.off],
        ),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('Flash unavailable'), findsOneWidget);
    final button = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.flash_off),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('A failed flash change keeps the current mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SpeakCamApp(
        cameraService: _FakeCameraService(
          flashError: CameraException(
            'flash_unsupported',
            'This camera does not support that flash mode.',
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Flash off'));
    await tester.pump();

    expect(find.byTooltip('Flash off'), findsOneWidget);
    expect(
      find.text('This camera does not support that flash mode.'),
      findsOneWidget,
    );
  });

  testWidgets('Capture replaces the placeholder with the photo', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SpeakCamApp(
        cameraService: _FakeCameraService(photoPath: 'last-photo.jpg'),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.photo_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    await tester.tap(find.byTooltip('Capture'));
    await tester.pump();

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<FileImage>());
    expect((image.image as FileImage).file.path, 'last-photo.jpg');
    expect(find.byIcon(Icons.photo_outlined), findsNothing);
  });

  testWidgets('Tapping the photo opens the viewer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SpeakCamApp(
        cameraService: _FakeCameraService(photoPath: 'last-photo.jpg'),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('View photo'), findsNothing);

    await tester.tap(find.byTooltip('Capture'));
    await tester.pump();
    await tester.tap(find.byTooltip('View photo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(PhotoViewerScreen), findsOneWidget);
    expect(find.text('Photo'), findsOneWidget);
  });

  testWidgets('A failed capture keeps the placeholder', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SpeakCamApp(
        cameraService: _FakeCameraService(
          captureError: Exception('capture failed'),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Capture'));
    await tester.pump();

    expect(find.byIcon(Icons.photo_outlined), findsOneWidget);
    expect(find.text('Exception: capture failed'), findsOneWidget);
  });
}

class _FakeCameraService implements CameraService {
  _FakeCameraService({
    this.throwOnSwitch = false,
    this.initializeError,
    this.captureError,
    this.flashError,
    this.photoPath = 'capture.jpg',
    List<FlashMode>? supportedFlashModes,
  }) : supportedFlashModes =
           supportedFlashModes ??
           const [FlashMode.off, FlashMode.auto, FlashMode.always];

  final bool throwOnSwitch;
  final Object? initializeError;
  final Object? captureError;
  final Object? flashError;
  final String photoPath;

  @override
  final List<FlashMode> supportedFlashModes;

  @override
  FlashMode flashMode = FlashMode.off;

  @override
  CameraController? get controller => null;

  @override
  Future<void> initialize() async {
    if (initializeError != null) {
      throw initializeError!;
    }
  }

  @override
  Future<void> switchCamera() async {
    if (throwOnSwitch) {
      throw Exception('switch failed');
    }
  }

  @override
  Future<void> setFlashMode(FlashMode mode) async {
    if (flashError != null) {
      throw flashError!;
    }
    if (!supportedFlashModes.contains(mode)) {
      throw CameraException(
        'flash_unsupported',
        'This camera does not support that flash mode.',
      );
    }
    flashMode = mode;
  }

  @override
  Future<XFile> capturePhoto() async {
    if (captureError != null) {
      throw captureError!;
    }
    return XFile(photoPath);
  }

  @override
  Future<void> dispose() async {}
}
