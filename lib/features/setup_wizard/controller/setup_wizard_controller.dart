import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/core/utils.dart';
import 'package:nexcam/services/storage_service.dart';

class SetupWizardController extends GetxController {
  final StorageService _storage = Get.find<StorageService>();

  late final TextEditingController portController;
  late final TextEditingController usernameController;
  late final TextEditingController passwordController;

  final formKey = GlobalKey<FormState>();
  final isPasswordVisible = false.obs;
  final isSaving = false.obs;

  @override
  void onInit() {
    super.onInit();
    portController = TextEditingController(
      text: _storage.port.toString(),
    );
    usernameController = TextEditingController(
      text: _storage.username,
    );
    passwordController = TextEditingController();

    // Load existing password
    _loadPassword();
  }

  Future<void> _loadPassword() async {
    final pwd = await _storage.password;
    if (pwd.isNotEmpty) {
      passwordController.text = pwd;
    }
  }

  void togglePasswordVisibility() {
    isPasswordVisible.toggle();
    AppUtils.hapticLight();
  }

  String? validatePort(String? value) {
    if (value == null || value.isEmpty) return 'Port is required';
    if (!AppUtils.isValidPort(value)) return 'Port must be 1024-65535';
    return null;
  }

  String? validateUsername(String? value) {
    if (value == null || value.isEmpty) return 'Username is required';
    if (value.length < 3) return 'Min 3 characters';
    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 4) return 'Min 4 characters';
    return null;
  }

  Future<void> saveAndContinue() async {
    if (!formKey.currentState!.validate()) return;

    isSaving.value = true;
    AppUtils.hapticMedium();

    try {
      await _storage.saveServerConfig(
        port: int.parse(portController.text),
        username: usernameController.text.trim(),
        password: passwordController.text,
      );

      await Future.delayed(const Duration(milliseconds: 400));

      Get.back(result: true);
      Get.snackbar(
        'Setup Complete',
        'Server configuration saved securely',
        backgroundColor: const Color(0xFF00E676).withValues(alpha: 0.15),
        colorText: const Color(0xFF00E676),
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 14,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to save configuration',
        backgroundColor: const Color(0xFFFF5252).withValues(alpha: 0.15),
        colorText: const Color(0xFFFF5252),
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    portController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
