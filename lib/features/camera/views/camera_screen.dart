import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:speak_cam/features/camera/services/camera_service.dart';
import 'package:speak_cam/features/camera/viewmodels/camera_viewmodel.dart';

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
              children: [
                const _TopToolbar(),
                Expanded(child: _Preview(viewModel: _viewModel)),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _viewModel.cameraLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  _viewModel.previewStatus,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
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
  const _TopToolbar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'SpeakCam',
            style: Theme.of(context).textTheme.bodyLarge
          ),
        ),
      ),
    );
  }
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
      child: Center(
        child: switch ((controller, errorMessage, viewModel.isLoading)) {
          (final CameraController preview, _, _) => CameraPreview(
            preview,
            key: ObjectKey(preview),
          ),
          (_, _, true) => const CircularProgressIndicator(),
          (_, final String message, _) => _PreviewError(
            message: message,
            onRetry: viewModel.initialize,
          ),
          _ => const SizedBox.shrink(),
        },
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
    required this.onCapture,
    required this.onSwitchCamera,
  });

  final VoidCallback onCapture;
  final VoidCallback onSwitchCamera;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        children: [
          const Spacer(),
          _CaptureButton(onPressed: onCapture),
          Expanded(
            child: IconButton(
              tooltip: 'Switch camera',
              onPressed: onSwitchCamera,
              icon: const Icon(Icons.cameraswitch),
              color: Colors.white,
              iconSize: 32,
            ),
          ),
        ],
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
