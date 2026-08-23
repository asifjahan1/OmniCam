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
                    _buildSectionHeader('POWER', Icons.battery_charging_full_rounded),
                    const SizedBox(height: 12),
                    _buildBatterySaverSetting(),
                    const SizedBox(height: 28),
                    _buildSectionHeader('NETWORK', Icons.wifi_rounded),
                    const SizedBox(height: 12),
                    _buildRtspUrlCard(),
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
      child: Obx(() => Row(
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
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          )),
    );
  }

  Widget _buildFpsSetting() {
    return _settingCard(
      title: 'Frame Rate',
      child: Obx(() => Row(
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
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          )),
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
                Text('1 Mbps',
                    style:
                        TextStyle(color: NexColors.textMuted, fontSize: 11)),
                Text('20 Mbps',
                    style:
                        TextStyle(color: NexColors.textMuted, fontSize: 11)),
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
      child: Obx(() => Row(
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
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          )),
    );
  }

  Widget _buildBatterySaverSetting() {
    return _settingCard(
      title: 'Battery Saver',
      subtitle:
          'Automatically reduces FPS and bitrate when battery is below 20%',
      child: Obx(() => Row(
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
          )),
    );
  }

  Widget _buildRtspUrlCard() {
    return Obx(() => _settingCard(
          title: 'RTSP URL Preview',
          child: GestureDetector(
            onTap: () {
              AppUtils.copyToClipboard(controller.rtspUrl);
              Get.snackbar(
                'Copied',
                'RTSP URL copied to clipboard',
                snackPosition: SnackPosition.BOTTOM,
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
                      controller.rtspUrl,
                      style: const TextStyle(
                        color: NexColors.accent,
                        fontFamily: 'SF Mono',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(Icons.copy_rounded,
                      color: NexColors.textMuted, size: 18),
                ],
              ),
            ),
          ),
        ));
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
}
