import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/theme/app_theme.dart';
import 'package:nexcam/features/dashboard/controller/dashboard_controller.dart';

class IpBadge extends GetView<DashboardController> {
  const IpBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Container(
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: NexColors.surfaceLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: NexColors.accent.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: controller.ipAddress.value != '0.0.0.0'
                        ? NexColors.success
                        : NexColors.warning,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color:
                            (controller.ipAddress.value != '0.0.0.0'
                                    ? NexColors.success
                                    : NexColors.warning)
                                .withValues(alpha: 0.5),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                )
                .animate(
                  onPlay: (controller) => controller.repeat(reverse: true),
                )
                .scale(
                  begin: const Offset(1, 1),
                  end: const Offset(1.3, 1.3),
                  duration: const Duration(seconds: 1),
                )
                .fade(
                  begin: 0.6,
                  end: 1.0,
                  duration: const Duration(seconds: 1),
                ),
            const SizedBox(width: 10),
            Text(
              controller.ipAddress.value != '0.0.0.0'
                  ? controller.ipAddress.value
                  : 'No Network',
              style: Get.textTheme.labelSmall?.copyWith(
                color: NexColors.textSecondary,
                fontFamily: 'SF Mono',
                fontSize: 13,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
