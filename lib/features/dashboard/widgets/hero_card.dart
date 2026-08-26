import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/theme/app_theme.dart';
import 'package:nexcam/features/dashboard/controller/dashboard_controller.dart';
import 'interactive_card.dart';

class HeroCard extends GetView<DashboardController> {
  const HeroCard({super.key});

  @override
  Widget build(BuildContext context) {
    return InteractiveCard(
      onTap: controller.navigateToCamera,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D3B66), Color(0xFF0A1628)],
          ),
          border: Border.all(
            color: NexColors.accent.withValues(alpha: 0.25),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: NexColors.accent.withValues(alpha: 0.08),
              blurRadius: 40,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: NexColors.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.linked_camera_rounded,
                    color: NexColors.accent,
                    size: 32,
                  ),
                ),
                const Spacer(),
                Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: NexColors.accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: NexColors.accent,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'LAUNCH',
                            style: Get.textTheme.labelSmall?.copyWith(
                              color: NexColors.accent,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    )
                    .animate(
                      onPlay: (controller) => controller.repeat(reverse: true),
                    )
                    .shimmer(
                      duration: const Duration(seconds: 2),
                      color: NexColors.accent.withValues(alpha: 0.3),
                    ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'IP Camera',
              style: Get.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 26,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start streaming your camera as a live RTSP server. Any device on your network can connect.',
              style: Get.textTheme.bodyMedium?.copyWith(
                color: NexColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
