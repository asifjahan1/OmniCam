import 'package:get/get.dart';
import 'package:nexcam/app/routes/app_routes.dart';
import 'package:nexcam/services/network_service.dart';
import 'package:nexcam/services/storage_service.dart';

class DashboardController extends GetxController
    with GetSingleTickerProviderStateMixin {
  final StorageService _storage = Get.find<StorageService>();
  final NetworkService _network = Get.find<NetworkService>();

  final isSetupComplete = false.obs;
  final ipAddress = '0.0.0.0'.obs;
  final recentLives = [].obs;

  @override
  void onInit() {
    super.onInit();
    isSetupComplete.value = _storage.isSetupComplete;
    ipAddress.value = _network.ipAddress.value;
    ever(_network.ipAddress, (ip) => ipAddress.value = ip);
    loadRecentLives();
  }

  void loadRecentLives() {
    recentLives.value = _storage.recentLives;
  }

  @override
  void onReady() {
    super.onReady();
    _network.refreshIp();
  }

  Future<void> navigateToCamera() async {
    if (!isSetupComplete.value) {
      final result = await Get.toNamed(AppRoutes.setupWizard);
      if (result == true) {
        isSetupComplete.value = _storage.isSetupComplete;
        if (isSetupComplete.value) {
          Get.toNamed(AppRoutes.camera);
        }
      }
      return;
    }
    Get.toNamed(AppRoutes.camera);
  }

  Future<void> navigateToSetup() async {
    final result = await Get.toNamed(AppRoutes.setupWizard);
    if (result == true) {
      isSetupComplete.value = _storage.isSetupComplete;
    }
  }

  void navigateToSettings() {
    Get.toNamed(AppRoutes.settings);
  }
}
