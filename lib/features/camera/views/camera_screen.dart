import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:speak_cam/features/camera/services/camera_service.dart';
import 'package:speak_cam/features/camera/viewmodels/camera_viewmodel.dart';
import 'package:speak_cam/features/camera/views/photo_viewer_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key, required this.cameraService});

  final CameraService cameraService;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  late final CameraViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = CameraViewModel(widget.cameraService);
    unawaited(_viewModel.initialize());
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopToolbar(
                  flashMode: _viewModel.flashMode,
                  enabled: _viewModel.canCycleFlash,
                  onCycleFlash: _viewModel.cycleFlashMode,
                ),
                Expanded(child: _Preview(viewModel: _viewModel)),
                if (_viewModel.errorMessage != null &&
                    _viewModel.previewController != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      _viewModel.errorMessage!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                _CameraControls(
                  lastPhotoPath: _viewModel.lastPhotoPath,
                  onCapture: _viewModel.capturePhoto,
                  onSwitchCamera: _viewModel.switchCamera,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TopToolbar extends StatelessWidget {
  const _TopToolbar({
    required this.flashMode,
    required this.enabled,
    required this.onCycleFlash,
  });

  final FlashMode flashMode;
  final bool enabled;
  final VoidCallback onCycleFlash;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'SpeakCam',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: enabled ? _flashLabel(flashMode) : 'Flash unavailable',
            onPressed: enabled ? onCycleFlash : null,
            color: Colors.white,
            icon: Icon(_flashIcon(enabled ? flashMode : FlashMode.off)),
          ),
        ],
      ),
    );
  }
}

IconData _flashIcon(FlashMode mode) {
  return switch (mode) {
    FlashMode.auto => Icons.flash_auto,
    FlashMode.always || FlashMode.torch => Icons.flash_on,
    FlashMode.off => Icons.flash_off,
  };
}

String _flashLabel(FlashMode mode) {
  return switch (mode) {
    FlashMode.off => 'Flash off',
    FlashMode.auto => 'Flash auto',
    FlashMode.always || FlashMode.torch => 'Flash on',
  };
}

class _Preview extends StatelessWidget {
  const _Preview({required this.viewModel});

  final CameraViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final controller = viewModel.previewController;
    final errorMessage = viewModel.errorMessage;

    return ColoredBox(
      color: const Color(0xFF121212),
      child: switch ((controller, errorMessage, viewModel.isLoading)) {
        (final CameraController preview, _, _) => CameraPreview(
          preview,
          key: ObjectKey(preview),
        ),
        (_, _, true) => const Center(child: CircularProgressIndicator()),
        (_, final String message, _) => Center(
          child: _PreviewError(message: message, onRetry: viewModel.initialize),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

/// Scales the camera image until it covers the preview area, then clips the overflow.
class _FilledCameraPreview extends StatelessWidget {
  const _FilledCameraPreview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final previewSize = controller.value.previewSize;
    if (previewSize == null) {
      return const SizedBox.shrink();
    }

    final isPortrait =
        MediaQuery.orientationOf(context) == Orientation.portrait;
    final width = isPortrait ? previewSize.height : previewSize.width;
    final height = isPortrait ? previewSize.width : previewSize.height;

    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: width,
          height: height,
          child: CameraPreview(controller, key: ObjectKey(controller)),
        ),
      ),
    );
  }
}

class _PreviewError extends StatelessWidget {
  const _PreviewError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.videocam_off_outlined, size: 48),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

class _CameraControls extends StatelessWidget {
  const _CameraControls({
    required this.lastPhotoPath,
    required this.onCapture,
    required this.onSwitchCamera,
  });

  final String? lastPhotoPath;
  final VoidCallback onCapture;
  final VoidCallback onSwitchCamera;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 16),
                child: _LastPhoto(path: lastPhotoPath),
              ),
            ),
          ),
          _CaptureButton(onPressed: onCapture),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Switch camera',
                onPressed: onSwitchCamera,
                icon: const Icon(Icons.cameraswitch),
                color: Colors.white,
                iconSize: 32,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LastPhoto extends StatelessWidget {
  const _LastPhoto({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final photoPath = path;
    final thumbnail = SizedBox(
      width: 48,
      height: 48,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: photoPath == null
              ? const Icon(Icons.photo_outlined, color: Colors.white)
              : Image.file(
                  File(photoPath),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white,
                    );
                  },
                ),
        ),
      ),
    );
    if (photoPath == null) {
      return thumbnail;
    }
    return Tooltip(
      message: 'View photo',
      child: GestureDetector(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => PhotoViewerScreen(path: photoPath),
            ),
          );
        },
        child: thumbnail,
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Capture',
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Container(
            width: 76,
            height: 76,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
