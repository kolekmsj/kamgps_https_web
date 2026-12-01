import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'pages/home_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  List<CameraDescription> cameras = [];
  try {
    cameras = await availableCameras();
  } catch (_) {}
  runApp(MaterialApp(
    title: 'KamGPS HTTPS',
    debugShowCheckedModeBanner: false,
    home: HomePage(cameras: cameras),
    theme: ThemeData(
      colorSchemeSeed: const Color(0xFF10B981),
      useMaterial3: true,
    ),
  ));
}
