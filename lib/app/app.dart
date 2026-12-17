import 'package:flutter/material.dart';
import 'package:speak_cam/app/theme/app_theme.dart';
import 'package:speak_cam/features/camera/services/camera_service.dart';
import 'package:speak_cam/features/camera/views/camera_screen.dart';

class SpeakCamApp extends StatelessWidget {
  const SpeakCamApp({super.key, required this.cameraService});

  final CameraService cameraService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpeakCam',
      theme: AppTheme.data,
      home: CameraScreen(cameraService: cameraService),
    );
  }
}
