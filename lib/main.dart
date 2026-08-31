import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/routes/app_pages.dart';
import 'package:nexcam/app/theme/app_theme.dart';

import 'package:nexcam/services/native_bridge_service.dart';
import 'package:nexcam/services/network_service.dart';
import 'package:nexcam/services/storage_service.dart';
import 'package:nexcam/services/web_stream_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Force portrait and immersive mode
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: NexColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Initialize services
  await Get.putAsync(() => StorageService().init());
  await Get.putAsync(() => NetworkService().init());
  await Get.putAsync(() => NativeBridgeService().init());
  Get.put(WebStreamService());

  runApp(const NexCamApp());
}

class NexCamApp extends StatelessWidget {
  const NexCamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'OmniCam',
      debugShowCheckedModeBanner: false,
      theme: NexTheme.darkTheme,
      initialRoute: AppPages.initial,
      getPages: AppPages.routes,
      defaultTransition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 250),
    );
  }
}
