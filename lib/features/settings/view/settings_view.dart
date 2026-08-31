import 'dart:ui';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/core/constants.dart';
import 'package:nexcam/app/core/utils.dart';
import 'package:nexcam/app/theme/app_theme.dart';
import 'package:nexcam/features/settings/controller/settings_controller.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: NexColors.primaryGradient),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    const SizedBox(height: 8),
                    _buildSectionHeader('VIDEO', Icons.videocam_rounded),
                    const SizedBox(height: 12),
                    _buildResolutionSetting(),
                    const SizedBox(height: 12),
                    _buildFpsSetting(),
                    const SizedBox(height: 12),
                    _buildBitrateSetting(),
                    const SizedBox(height: 12),
                    _buildCodecSetting(),
                    const SizedBox(height: 28),
                    _buildSectionHeader(
                      'POWER',
                      Icons.battery_charging_full_rounded,
                    ),
                    const SizedBox(height: 12),
                    _buildBatterySaverSetting(),
                    const SizedBox(height: 28),
                    _buildSectionHeader('NETWORK', Icons.wifi_rounded),
                    const SizedBox(height: 12),
                    _buildWebStreamSetting(),
                    const SizedBox(height: 12),
                    _buildUrlCard(),
                    const SizedBox(height: 28),
                    _buildSectionHeader('SHARE', Icons.share_rounded),
                    const SizedBox(height: 12),
                    _buildShareCard(context),
                    const SizedBox(height: 28),
                    _buildSectionHeader('ABOUT', Icons.info_outline_rounded),
                    const SizedBox(height: 12),
                    _buildAboutCard(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Get.back(),
            icon: const Icon(Icons.arrow_back_ios_rounded, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: NexColors.surfaceLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const Spacer(),
          Text(
            'Settings',
            style: Get.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: NexColors.accent),
        const SizedBox(width: 10),
        Text(
          title,
          style: Get.textTheme.labelSmall?.copyWith(
            color: NexColors.accent,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildResolutionSetting() {
    return _settingCard(
      title: 'Resolution',
      child: Obx(
        () => Row(
          children: controller.resolutionOptions.map((res) {
            final isSelected = controller.selectedResolution.value == res;
            return Expanded(
              child: GestureDetector(
                onTap: () => controller.setResolution(res),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? NexColors.accent.withValues(alpha: 0.15)
                        : NexColors.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? NexColors.accent.withValues(alpha: 0.5)
                          : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      res,
                      style: TextStyle(
                        color: isSelected
                            ? NexColors.accent
                            : NexColors.textSecondary,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildFpsSetting() {
    return _settingCard(
      title: 'Frame Rate',
      child: Obx(
        () => Row(
          children: AppConstants.fpsPresets.map((fps) {
            final isSelected = controller.selectedFps.value == fps;
            return Expanded(
              child: GestureDetector(
                onTap: () => controller.setFps(fps),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? NexColors.accent.withValues(alpha: 0.15)
                        : NexColors.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? NexColors.accent.withValues(alpha: 0.5)
                          : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${fps}fps',
                      style: TextStyle(
                        color: isSelected
                            ? NexColors.accent
                            : NexColors.textSecondary,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildBitrateSetting() {
    return _settingCard(
      title: 'Bitrate',
      child: Obx(() {
        final mbps = controller.selectedBitrate.value / 1000000;
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${mbps.toStringAsFixed(1)} Mbps',
                  style: const TextStyle(
                    color: NexColors.accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                  ),
                ),
                Text(
                  AppUtils.formatBitrate(controller.selectedBitrate.value),
                  style: Get.textTheme.labelSmall?.copyWith(
                    color: NexColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Slider(
              value: mbps,
              min: 1,
              max: 20,
              divisions: 38,
              onChanged: controller.setBitrate,
            ),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '1 Mbps',
                  style: TextStyle(color: NexColors.textMuted, fontSize: 11),
                ),
                Text(
                  '20 Mbps',
                  style: TextStyle(color: NexColors.textMuted, fontSize: 11),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }

  Widget _buildCodecSetting() {
    return _settingCard(
      title: 'Codec',
      child: Obx(
        () => Row(
          children: controller.codecOptions.map((codec) {
            final isSelected = controller.selectedCodec.value == codec;
            return Expanded(
              child: GestureDetector(
                onTap: () => controller.setCodec(codec),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? NexColors.accent.withValues(alpha: 0.15)
                        : NexColors.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? NexColors.accent.withValues(alpha: 0.5)
                          : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      codec,
                      style: TextStyle(
                        color: isSelected
                            ? NexColors.accent
                            : NexColors.textSecondary,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildBatterySaverSetting() {
    return _settingCard(
      title: 'Battery Saver',
      subtitle:
          'Automatically reduces FPS and bitrate when battery is below 20%',
      child: Obx(
        () => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              controller.batterySaver.value ? 'Enabled' : 'Disabled',
              style: TextStyle(
                color: controller.batterySaver.value
                    ? NexColors.success
                    : NexColors.textMuted,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            Switch.adaptive(
              value: controller.batterySaver.value,
              onChanged: controller.toggleBatterySaver,
              activeTrackColor: NexColors.accent,
              activeThumbColor: NexColors.accent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebStreamSetting() {
    return _settingCard(
      title: 'Web Browser Access',
      subtitle:
          'Stream video directly to Safari, Chrome, or Edge',
      child: Obx(
        () => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              controller.webStreamEnabled.value ? 'Enabled' : 'Disabled',
              style: TextStyle(
                color: controller.webStreamEnabled.value
                    ? NexColors.success
                    : NexColors.textMuted,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            Switch.adaptive(
              value: controller.webStreamEnabled.value,
              onChanged: controller.toggleWebStream,
              activeTrackColor: NexColors.accent,
              activeThumbColor: NexColors.accent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUrlCard() {
    return Obx(() {
      final showWeb = controller.webStreamEnabled.value;
      final url = showWeb ? controller.webStreamUrl : controller.rtspUrl;
      final label = showWeb ? 'Web Browser URL' : 'RTSP URL Preview';
      
      return _settingCard(
        title: label,
        child: GestureDetector(
          onTap: () {
            AppUtils.copyToClipboard(url);
            Get.snackbar(
              'Copied',
              'URL copied to clipboard',
              snackPosition: SnackPosition.TOP,
              margin: const EdgeInsets.all(16),
              backgroundColor: NexColors.accent.withValues(alpha: 0.15),
              colorText: NexColors.accent,
              duration: const Duration(seconds: 2),
            );
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: NexColors.surfaceLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: NexColors.accent.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    url,
                    style: const TextStyle(
                      color: NexColors.accent,
                      fontFamily: 'SF Mono',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(
                  Icons.copy_rounded,
                  color: NexColors.textMuted,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildAboutCard() {
    return _settingCard(
      title: 'NexCam',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Version 1.0.0',
            style: Get.textTheme.bodyMedium?.copyWith(
              color: NexColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Hardware-accelerated RTSP streaming server',
            style: Get.textTheme.labelSmall?.copyWith(
              color: NexColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingCard({
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: NexColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Get.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Get.textTheme.labelSmall?.copyWith(
                color: NexColors.textMuted,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildShareCard(BuildContext context) {
    return GestureDetector(
      onTap: () => _showQrDialog(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: NexColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: NexColors.accent.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.qr_code_2_rounded,
                color: NexColors.accent,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Share OmniCam',
                    style: Get.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Show QR Code to share the app',
                    style: Get.textTheme.labelSmall?.copyWith(
                      color: NexColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: NexColors.textMuted),
          ],
        ),
      ),
    );
  }

  void _showQrDialog(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return const SizedBox();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 12 * animation.value,
            sigmaY: 12 * animation.value,
          ),
          child: FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.8, end: 1.0).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
              ),
              child: Dialog(
                backgroundColor: Colors.transparent,
                elevation: 0,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: NexColors.surfaceLight,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: NexColors.accent.withValues(alpha: 0.3),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Scan to Download',
                        style: Get.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'OmniCam App',
                        style: Get.textTheme.bodyMedium?.copyWith(
                          color: NexColors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: QrImageView(
                          data:
                              'https://github.com/asifjahan1/OmniCam/releases/latest/download/OmniCam.apk',
                          version: QrVersions.auto,
                          size: 200.0,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Get.back(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: NexColors.accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Close',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
