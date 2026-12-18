import 'package:camera/camera.dart';

/// Operations the device camera can perform.
///
/// The screen does not call this. [CameraViewModel] calls it, then updates
/// the labels and preview the screen shows.
abstract class CameraService {
  /// The open camera, or null when no camera is ready to preview.
  CameraController? get controller;

  /// Flash modes this camera accepted, in Off, Auto, On order.
  List<FlashMode> get supportedFlashModes;

  /// The flash mode currently applied to the open camera.
  FlashMode get flashMode;

  /// Prepare the camera so a preview can start.
  Future<void> initialize();

  /// Change between the back camera and the front camera.
  Future<void> switchCamera();

  /// Apply [mode] when this camera supports it.
  Future<void> setFlashMode(FlashMode mode);

  /// Take one photo and return the temporary file.
  Future<XFile> capturePhoto();

  /// Release the camera when it is no longer needed.
  Future<void> dispose();
}
