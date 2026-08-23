import 'package:get/get.dart';
import 'package:nexcam/features/setup_wizard/controller/setup_wizard_controller.dart';

class SetupWizardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SetupWizardController>(() => SetupWizardController());
  }
}
