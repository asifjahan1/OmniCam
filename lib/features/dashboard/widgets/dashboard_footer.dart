import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/theme/app_theme.dart';
import 'package:nexcam/features/dashboard/controller/dashboard_controller.dart';

class DashboardFooter extends GetView<DashboardController> {
  const DashboardFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Obx(
        () => Text(
          controller.isSetupComplete.value
              ? '✓ Server configured — Ready to stream'
              : 'Complete setup wizard to get started',
          style: Get.textTheme.bodyMedium?.copyWith(
            color: controller.isSetupComplete.value
                ? NexColors.success.withValues(alpha: 0.7)
                : NexColors.textMuted,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
