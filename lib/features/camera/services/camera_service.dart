import 'package:camera/camera.dart';

/// Operations the device camera can perform.
///
/// The screen does not call this. [CameraViewModel] calls it, then updates
/// the labels and preview the screen shows.
abstract class CameraService {
  /// The open camera, or null when no camera is ready to preview.
  CameraController? get controller;

  /// Prepare the camera so a preview can start.
  Future<void> initialize();

  /// Change between the back camera and the front camera.
  Future<void> switchCamera();

  /// Take one photo.
  Future<void> capturePhoto();

  /// Release the camera when it is no longer needed.
  Future<void> dispose();
}
