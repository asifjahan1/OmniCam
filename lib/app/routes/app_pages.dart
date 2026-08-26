import 'package:get/get.dart';
import 'package:nexcam/app/bindings/camera_binding.dart';
import 'package:nexcam/app/bindings/dashboard_binding.dart';
import 'package:nexcam/app/bindings/settings_binding.dart';
import 'package:nexcam/app/bindings/setup_wizard_binding.dart';
import 'package:nexcam/app/routes/app_routes.dart';
import 'package:nexcam/features/camera/view/camera_view.dart';
import 'package:nexcam/features/dashboard/view/dashboard_view.dart';
import 'package:nexcam/features/settings/view/settings_view.dart';
import 'package:nexcam/features/setup_wizard/view/setup_wizard_view.dart';
import 'package:nexcam/features/video_player/view/video_player_view.dart';

class AppPages {
  AppPages._();

  static const initial = AppRoutes.dashboard;

  static final routes = [
    GetPage(
      name: AppRoutes.dashboard,
      page: () => const DashboardView(),
      binding: DashboardBinding(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.setupWizard,
      page: () => const SetupWizardView(),
      binding: SetupWizardBinding(),
      transition: Transition.rightToLeftWithFade,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.camera,
      page: () => const CameraView(),
      binding: CameraBinding(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 200),
    ),
    GetPage(
      name: AppRoutes.settings,
      page: () => const SettingsView(),
      binding: SettingsBinding(),
      transition: Transition.rightToLeftWithFade,
      transitionDuration: const Duration(milliseconds: 300),
    ),
    GetPage(
      name: AppRoutes.videoPlayer,
      page: () => const VideoPlayerView(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 300),
    ),
  ];
}
