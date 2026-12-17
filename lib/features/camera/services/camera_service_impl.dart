import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:speak_cam/features/camera/services/camera_service.dart';


class CameraServiceImpl implements CameraService {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  CameraDescription? _selected;
  XFile? _lastPhoto;
  Future<void> _tail = Future<void>.value();
  var _disposed = false;

  /// The active controller. The screen passes this to [CameraPreview].
  @override
  CameraController? get controller => _controller;

  /// The photo from the latest successful [capturePhoto], saved in a temp file.
  XFile? get lastPhoto => _lastPhoto;

  bool get _isReady => _controller?.value.isInitialized ?? false;

  @override
  Future<void> initialize() {
    return _run(() async {
      _ensureOpen();
      if (_isReady) {
        return;
      }
      await _loadCameras();
      final camera =
          _cameraWith(CameraLensDirection.back) ?? _cameras.first;
      await _open(camera);
    });
  }

  @override
  Future<void> switchCamera() {
    return _run(() async {
      _ensureOpen();
      await _loadCameras();

      final currentDirection =
          _selected?.lensDirection ?? CameraLensDirection.back;
      final nextDirection = currentDirection == CameraLensDirection.front
          ? CameraLensDirection.back
          : CameraLensDirection.front;
      final next = _cameraWith(nextDirection);
      if (next == null) {
        throw CameraException(
          'camera_unavailable',
          'This device does not have a ${nextDirection.name} camera.',
        );
      }
      if (next == _selected && _isReady) {
        return;
      }

      final previous = _selected;
      try {
        await _open(next);
      } on CameraException {
        if (previous != null && previous != next) {
          await _open(previous);
        }
        rethrow;
      }
    });
  }

  @override
  Future<void> capturePhoto() {
    return _run(() async {
      _ensureOpen();
      final active = _controller;
      if (active == null || !active.value.isInitialized) {
        throw CameraException(
          'camera_not_ready',
          'The camera is not ready to take a photo.',
        );
      }
      try {
        _lastPhoto = await active.takePicture();
      } on CameraException {
        rethrow;
      } catch (error) {
        throw CameraException('capture_failed', error.toString());
      }
    });
  }

  @override
  Future<void> dispose() {
    return _run(() async {
      if (_disposed) {
        return;
      }
      _disposed = true;
      final active = _controller;
      _controller = null;
      _selected = null;
      await active?.dispose();
    });
  }

  Future<void> _loadCameras() async {
    if (_cameras.isNotEmpty) {
      return;
    }
    WidgetsFlutterBinding.ensureInitialized();
    try {
      _cameras = await availableCameras();
    } on CameraException {
      rethrow;
    } catch (error) {
      throw CameraException('camera_unavailable', error.toString());
    }
    if (_cameras.isEmpty) {
      throw CameraException(
        'no_cameras',
        'No cameras are available on this device.',
      );
    }
  }

  Future<void> _open(CameraDescription camera) async {
    final previous = _controller;
    _controller = null;
    await previous?.dispose();
    if (_disposed) {
      return;
    }

    final next = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
    );
    try {
      await next.initialize();
    } catch (error) {
      await next.dispose();
      if (error is CameraException) {
        rethrow;
      }
      throw CameraException('camera_init_failed', error.toString());
    }
    if (_disposed) {
      await next.dispose();
      return;
    }
    _controller = next;
    _selected = camera;
  }

  CameraDescription? _cameraWith(CameraLensDirection direction) {
    for (final camera in _cameras) {
      if (camera.lensDirection == direction) {
        return camera;
      }
    }
    return null;
  }

  void _ensureOpen() {
    if (_disposed) {
      throw CameraException(
        'camera_disposed',
        'The camera has already been released.',
      );
    }
  }

  /// Runs [action] after any earlier camera call finishes.
  Future<void> _run(Future<void> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.catchError((Object _) {});
    return result;
  }
}
