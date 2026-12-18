import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:speak_cam/features/camera/services/camera_service.dart';

/// UI state for the camera screen.
///
/// This class calls a [CameraService]. It does not open the camera itself.
/// The service runs its own queue, so overlapping calls still finish one at a
/// time. State is updated only after each call finishes, and only if this
/// viewmodel has not been disposed.
class CameraViewModel extends ChangeNotifier {
  CameraViewModel(this._cameraService);

  final CameraService _cameraService;

  static const List<FlashMode> _flashOrder = [
    FlashMode.off,
    FlashMode.auto,
    FlashMode.always,
  ];

  bool _disposed = false;
  bool _isLoading = false;
  bool _isInitialized = false;
  bool _usingFrontCamera = false;
  int _captureCount = 0;
  int _activeOperations = 0;
  String? _errorMessage;
  String? _lastPhotoPath;
  List<FlashMode> _supportedFlashModes = const [];
  FlashMode _flashMode = FlashMode.off;
  CameraController? _previewController;

  bool get isLoading => _isLoading;

  bool get isInitialized => _isInitialized;

  bool get usingFrontCamera => _usingFrontCamera;

  /// The latest camera error, or null when the last operation succeeded.
  String? get errorMessage => _errorMessage;

  /// Controller the screen may pass to [CameraPreview].
  ///
  /// This is null while a camera is opening or switching, so the screen
  /// removes the old preview before that controller is disposed.
  CameraController? get previewController => _previewController;

  String get cameraLabel => _usingFrontCamera ? 'Front camera' : 'Back camera';

  /// Shown in the preview area so a tap on the capture button is visible.
  String get previewStatus =>
      _captureCount == 0 ? 'Camera preview' : 'Capture tapped $_captureCount';

  /// Path of the latest photo, or null before the first successful capture.
  String? get lastPhotoPath => _lastPhotoPath;

  /// Flash mode shown by the toolbar.
  FlashMode get flashMode => _flashMode;

  /// True when this camera accepts more than one flash mode.
  bool get canCycleFlash => _supportedFlashModes.length > 1;

  /// Opens the back camera. A second call does nothing if it is already open.
  Future<void> initialize() {
    final wasInitialized = _isInitialized;
    return _run(
      _cameraService.initialize,
      onSuccess: () {
        _isInitialized = true;
        if (!wasInitialized) {
          _usingFrontCamera = false;
        }
        _syncFlash();
      },
    );
  }

  /// Asks the service to change lenses, then updates the label.
  Future<void> switchCamera() async {
    await _hidePreview();
    return _run(
      _cameraService.switchCamera,
      onSuccess: () {
        _usingFrontCamera = !_usingFrontCamera;
        _isInitialized = true;
        _syncFlash();
      },
    );
  }

  /// Moves to the next flash mode this camera supports.
  Future<void> cycleFlashMode() {
    final next = _nextFlashMode();
    if (next == null) {
      return Future<void>.value();
    }
    return _run(() => _cameraService.setFlashMode(next), onSuccess: _syncFlash);
  }

  /// Asks the service to take a photo, then stores that file's path.
  Future<void> capturePhoto() {
    XFile? photo;
    return _run(
      () async {
        photo = await _cameraService.capturePhoto();
      },
      onSuccess: () {
        final captured = photo;
        if (captured == null) {
          return;
        }
        _lastPhotoPath = captured.path;
        _captureCount += 1;
      },
    );
  }

  FlashMode? _nextFlashMode() {
    if (_supportedFlashModes.length < 2) {
      return null;
    }
    final start = _flashOrder.indexOf(_flashMode);
    final origin = start < 0 ? 0 : start;
    for (var step = 1; step <= _flashOrder.length; step++) {
      final candidate = _flashOrder[(origin + step) % _flashOrder.length];
      if (_supportedFlashModes.contains(candidate)) {
        return candidate;
      }
    }
    return null;
  }

  void _syncFlash() {
    _supportedFlashModes = List<FlashMode>.of(
      _cameraService.supportedFlashModes,
    );
    final applied = _cameraService.flashMode;
    _flashMode = _supportedFlashModes.contains(applied)
        ? applied
        : FlashMode.off;
  }

  @override
  void dispose() {
    _disposed = true;
    _previewController = null;
    unawaited(_cameraService.dispose());
    super.dispose();
  }

  /// Removes the preview and waits until it has left the screen.
  ///
  /// [CameraServiceImpl] disposes the current controller while switching.
  /// The preview widget must be gone before that happens.
  Future<void> _hidePreview() async {
    if (_disposed || _previewController == null) {
      return;
    }
    _previewController = null;
    _notify();
    await WidgetsBinding.instance.endOfFrame;
  }

  void _publishPreview() {
    final controller = _cameraService.controller;
    if (controller != null && controller.value.isInitialized) {
      _previewController = controller;
      return;
    }
    _previewController = null;
  }

  Future<void> _run(
    Future<void> Function() action, {
    required void Function() onSuccess,
  }) async {
    if (_disposed) {
      return;
    }

    _activeOperations += 1;
    _isLoading = true;
    _errorMessage = null;
    _notify();

    Object? failure;
    try {
      await action();
    } catch (error) {
      failure = error;
    } finally {
      _activeOperations -= 1;
    }

    if (_disposed) {
      return;
    }

    if (failure != null) {
      _errorMessage = _message(failure);
    } else {
      _errorMessage = null;
      onSuccess();
    }
    _isLoading = _activeOperations > 0;
    if (!_isLoading) {
      _publishPreview();
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  String _message(Object error) {
    if (error is CameraException) {
      return error.description ?? error.code;
    }
    return error.toString();
  }
}
