import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speak_cam/app/app.dart';
import 'package:speak_cam/features/camera/services/camera_service.dart';

void main() {
  testWidgets('Camera screen shows placeholder and switches cameras', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(SpeakCamApp(cameraService: _FakeCameraService()));
    await tester.pump();

    expect(find.text('SpeakCam'), findsOneWidget);
    expect(find.text('Back camera'), findsOneWidget);
    expect(find.text('Camera preview'), findsOneWidget);

    await tester.tap(find.byTooltip('Switch camera'));
    await tester.pump();

    expect(find.text('Front camera'), findsOneWidget);

    await tester.tap(find.byTooltip('Capture'));
    await tester.pump();

    expect(find.text('Capture tapped 1'), findsOneWidget);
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

    expect(find.text('Back camera'), findsOneWidget);
    expect(find.text('Front camera'), findsNothing);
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

    expect(find.text('Exception: Camera permission is required'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}

class _FakeCameraService implements CameraService {
  _FakeCameraService({this.throwOnSwitch = false, this.initializeError});

  final bool throwOnSwitch;
  final Object? initializeError;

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
  Future<void> capturePhoto() async {}

  @override
  Future<void> dispose() async {}
}
