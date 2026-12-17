import 'package:flutter/widgets.dart';
import 'package:speak_cam/app/app.dart';
import 'package:speak_cam/features/camera/services/camera_service_impl.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(SpeakCamApp(cameraService: CameraServiceImpl()));
}
