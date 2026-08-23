import 'package:get/get.dart';
import 'package:nexcam/features/camera/controller/camera_controller.dart';

class CameraBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CameraStreamController>(() => CameraStreamController());
  }
}
