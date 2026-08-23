import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/core/utils.dart';
import 'package:nexcam/app/routes/app_routes.dart';
import 'package:nexcam/app/theme/app_theme.dart';
import 'package:nexcam/features/camera/controller/camera_controller.dart';

class CameraView extends GetView<CameraStreamController> {
  const CameraView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Obx(() {
        if (controller.isInitializing.value &&
            controller.textureId.value == null) {
          return _buildLoadingScreen();
        }
        return Stack(
          children: [
            // Camera preview
            _buildCameraPreview(),

            // Top overlay bar
            _buildTopOverlay(),

            // Left zoom slider
            _buildZoomSlider(),

            // Stats overlay (optional)
            if (controller.showStats.value) _buildStatsOverlay(),

            // Bottom controls
            _buildBottomControls(),
          ],
        );
      }),
    );
  }

  Widget _buildLoadingScreen() {
    return Container(
      color: Colors.black,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: NexColors.accent,
              strokeWidth: 2.5,
            ),
            SizedBox(height: 20),
            Text(
              'Initializing Camera...',
              style: TextStyle(
                color: NexColors.textSecondary,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraPreview() {
    return Obx(() {
      final id = controller.textureId.value;
      if (id != null) {
        return SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: 1920,
              height: 1080,
              child: Texture(textureId: id),
            ),
          ),
        );
      }
      return Container(
        color: Colors.black,
        child: const Center(
          child: Icon(
            Icons.videocam_off_rounded,
            color: NexColors.textMuted,
            size: 64,
          ),
        ),
      );
    });
  }

  Widget _buildTopOverlay() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.6),
                  Colors.transparent,
                ],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Row(
                  children: [
                    // Back button
                    _topIconButton(
                      Icons.arrow_back_ios_rounded,
                      onTap: () => Get.back(),
                    ),
                    const SizedBox(width: 12),

                    // Timestamp
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Obx(
                              () => _topBadge(
                                icon: Icons.access_time_rounded,
                                text: controller.currentTimestamp.value,
                              ),
                            ),
                            const SizedBox(width: 8),

                            // IP Address
                            Obx(
                              () => GestureDetector(
                                onTap: () {
                                  AppUtils.copyToClipboard(
                                    controller.ipAddress.value,
                                  );
                                  Get.snackbar(
                                    'Copied',
                                    'IP address copied',
                                    snackPosition: SnackPosition.BOTTOM,
                                    margin: const EdgeInsets.all(16),
                                    backgroundColor: NexColors.accent
                                        .withValues(alpha: 0.15),
                                    colorText: NexColors.accent,
                                    duration: const Duration(seconds: 1),
                                    borderRadius: 12,
                                  );
                                },
                                child: _topBadge(
                                  icon: Icons.wifi_rounded,
                                  text: controller.ipAddress.value,
                                  color: NexColors.accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Resolution
                            Obx(
                              () => _topBadge(
                                icon: Icons.high_quality_rounded,
                                text: controller.currentResolution.value,
                                color: NexColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topIconButton(IconData icon, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }

  Widget _topBadge({
    required IconData icon,
    required String text,
    Color color = Colors.white,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color.withValues(alpha: 0.7)),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: 'SF Mono',
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZoomSlider() {
    return Positioned(
      left: 16,
      top: MediaQuery.of(Get.context!).size.height * 0.25,
      bottom: MediaQuery.of(Get.context!).size.height * 0.25,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Zoom level indicator
          Obx(
            () => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: NexColors.accent.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                '${controller.currentZoom.value.toStringAsFixed(1)}x',
                style: const TextStyle(
                  color: NexColors.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'SF Mono',
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Vertical slider
          Expanded(
            child: RotatedBox(
              quarterTurns: 3,
              child: Obx(
                () => SliderTheme(
                  data: SliderTheme.of(Get.context!).copyWith(
                    trackHeight: 3,
                    activeTrackColor: NexColors.accent,
                    inactiveTrackColor: Colors.white.withValues(alpha: 0.15),
                    thumbColor: NexColors.accent,
                    overlayColor: NexColors.accentGlow,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 8,
                      elevation: 4,
                    ),
                  ),
                  child: Slider(
                    value: controller.currentZoom.value,
                    min: 1.0,
                    max: 10.0,
                    onChanged: (value) {
                      controller.setZoom(value);
                      AppUtils.hapticLight();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsOverlay() {
    return Positioned(
      right: 16,
      top: MediaQuery.of(Get.context!).size.height * 0.3,
      child: Obx(
        () => GestureDetector(
          onTap: controller.toggleStats,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _statRow(
                  'FPS',
                  controller.fps.value.toStringAsFixed(0),
                  NexColors.success,
                ),
                const SizedBox(height: 8),
                _statRow(
                  'BITRATE',
                  AppUtils.formatBitrate(controller.bitrate.value),
                  NexColors.accent,
                ),
                const SizedBox(height: 8),
                _statRow(
                  'CLIENTS',
                  controller.connectedClients.value.toString(),
                  controller.connectedClients.value > 0
                      ? NexColors.success
                      : NexColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statRow(String label, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            fontFamily: 'SF Mono',
          ),
        ),
      ],
    );
  }

  Widget _buildBottomControls() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.7),
                  Colors.transparent,
                ],
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Uptime
                    _buildUptimeDisplay(),

                    // Flip camera
                    _buildFlipButton(),

                    // Record/Stream button
                    _buildRecordButton(),

                    // Stats toggle
                    _buildStatsToggle(),

                    // Settings
                    _buildSettingsButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUptimeDisplay() {
    return Obx(
      () => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: controller.isStreaming.value
                  ? NexColors.recordRed.withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              controller.uptimeStr.value,
              style: TextStyle(
                color: controller.isStreaming.value
                    ? NexColors.recordRed
                    : NexColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                fontFamily: 'SF Mono',
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'UPTIME',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlipButton() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: controller.switchCamera,
          child: AnimatedBuilder(
            animation: controller.flipController,
            builder: (context, child) {
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(controller.flipController.value * 3.14159),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                  child: const Icon(
                    Icons.flip_camera_ios_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'FLIP',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _buildRecordButton() {
    return Obx(
      () => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: controller.toggleStream,
            child: AnimatedBuilder(
              animation: controller.recordPulseAnimation,
              builder: (context, child) {
                final scale = controller.isStreaming.value
                    ? controller.recordPulseAnimation.value
                    : 1.0;
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: controller.isStreaming.value
                          ? NexColors.recordRed
                          : Colors.white.withValues(alpha: 0.1),
                      border: Border.all(
                        color: controller.isStreaming.value
                            ? NexColors.recordRed
                            : Colors.white.withValues(alpha: 0.4),
                        width: 3,
                      ),
                      boxShadow: controller.isStreaming.value
                          ? [
                              BoxShadow(
                                color: NexColors.recordRedGlow,
                                blurRadius: 24,
                                spreadRadius: 4,
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: controller.isStreaming.value ? 24 : 32,
                        height: controller.isStreaming.value ? 24 : 32,
                        decoration: BoxDecoration(
                          color: controller.isStreaming.value
                              ? Colors.white
                              : NexColors.recordRed,
                          borderRadius: BorderRadius.circular(
                            controller.isStreaming.value ? 6 : 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 4),
          Text(
            controller.isStreaming.value ? 'STOP' : 'STREAM',
            style: TextStyle(
              color: controller.isStreaming.value
                  ? NexColors.recordRed
                  : Colors.white.withValues(alpha: 0.4),
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsToggle() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: controller.toggleStats,
          child: Obx(
            () => Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: controller.showStats.value
                    ? NexColors.accent.withValues(alpha: 0.15)
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: controller.showStats.value
                      ? NexColors.accent.withValues(alpha: 0.4)
                      : Colors.white.withValues(alpha: 0.15),
                ),
              ),
              child: Icon(
                Icons.analytics_outlined,
                color: controller.showStats.value
                    ? NexColors.accent
                    : Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'STATS',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsButton() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => Get.toNamed(AppRoutes.settings),
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: const Icon(
              Icons.settings_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'SETTINGS',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}
