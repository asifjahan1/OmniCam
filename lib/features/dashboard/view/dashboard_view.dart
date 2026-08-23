import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/theme/app_theme.dart';
import 'package:nexcam/features/dashboard/controller/dashboard_controller.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: NexColors.primaryGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                _buildHeader(),
                const SizedBox(height: 12),
                _buildIpBadge(),
                const SizedBox(height: 40),
                _buildHeroCard(),
                const SizedBox(height: 20),
                _buildSecondaryCards(),
                const Spacer(),
                _buildFooter(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: NexColors.accentGradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: NexColors.accent.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 26),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'NexCam',
              style: Get.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              'IP Camera Streaming',
              style: Get.textTheme.bodyMedium?.copyWith(
                color: NexColors.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildIpBadge() {
    return Obx(() => Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: NexColors.surfaceLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: NexColors.accent.withValues(alpha: 0.2),
            ),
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
                      color: (controller.ipAddress.value != '0.0.0.0'
                              ? NexColors.success
                              : NexColors.warning)
                          .withValues(alpha: 0.5),
                      blurRadius: 6,
                    ),
                  ],
                ),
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
        ));
  }

  Widget _buildHeroCard() {
    return GestureDetector(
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: NexColors.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.arrow_forward_rounded,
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

  Widget _buildSecondaryCards() {
    return Row(
      children: [
        Expanded(
          child: _buildSecondaryCard(
            icon: Icons.tune_rounded,
            title: 'Setup\nWizard',
            subtitle: 'Configure',
            color: const Color(0xFF7B61FF),
            onTap: controller.navigateToSetup,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildSecondaryCard(
            icon: Icons.settings_rounded,
            title: 'Settings',
            subtitle: 'Customize',
            color: const Color(0xFFFF6B6B),
            onTap: controller.navigateToSettings,
          ),
        ),
      ],
    );
  }

  Widget _buildSecondaryCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: NexColors.card,
          border: Border.all(
            color: color.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: Get.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Get.textTheme.labelSmall?.copyWith(
                color: NexColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Center(
      child: Obx(() => Text(
            controller.isSetupComplete.value
                ? '✓ Server configured — Ready to stream'
                : 'Complete setup wizard to get started',
            style: Get.textTheme.bodyMedium?.copyWith(
              color: controller.isSetupComplete.value
                  ? NexColors.success.withValues(alpha: 0.7)
                  : NexColors.textMuted,
              fontSize: 13,
            ),
          )),
    );
  }
}
