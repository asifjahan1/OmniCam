import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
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
              children:
                  [
                        const SizedBox(height: 24),
                        _buildHeader(),
                        const SizedBox(height: 12),
                        _buildIpBadge(),
                        const SizedBox(height: 40),
                        _buildHeroCard(),
                        const SizedBox(height: 20),
                        _buildRecentLives(),
                        const SizedBox(height: 20),
                        _buildFooter(),
                        const SizedBox(height: 16),
                      ]
                      .animate(interval: const Duration(milliseconds: 80))
                      .fadeIn(
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutQuad,
                      )
                      .slideY(begin: 0.05, end: 0, curve: Curves.easeOutQuad),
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
          child: const Icon(
            Icons.videocam_rounded,
            color: Colors.white,
            size: 26,
          ),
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
        const Spacer(),
        _buildHeaderIconButton(
          icon: Icons.tune_rounded,
          color: const Color(0xFF7B61FF),
          onTap: controller.navigateToSetup,
        ),
        const SizedBox(width: 12),
        _buildHeaderIconButton(
          icon: Icons.settings_rounded,
          color: const Color(0xFFFF6B6B),
          onTap: controller.navigateToSettings,
        ),
      ],
    );
  }

  Widget _buildHeaderIconButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InteractiveCard(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: NexColors.card.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }

  Widget _buildIpBadge() {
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

  Widget _buildHeroCard() {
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
                          Icon(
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

  Widget _buildRecentLives() {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Lives',
            style: Get.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Obx(() {
              if (controller.recentLives.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.videocam_off_rounded,
                          size: 48,
                          color: NexColors.textMuted.withValues(alpha: 0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No videos found',
                          style: Get.textTheme.bodyMedium?.copyWith(
                            color: NexColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 20),
                physics: const BouncingScrollPhysics(),
                itemCount: controller.recentLives.length,
                itemBuilder: (context, index) {
                  final item = controller.recentLives[index];
                  return _buildRecentLiveCard(item);
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentLiveCard(dynamic item) {
    // Safe property extraction assuming it might be a Map in the future
    final title = item is Map && item.containsKey('title')
        ? item['title']
        : 'Recorded Stream';
    final date = item is Map && item.containsKey('date')
        ? item['date']
        : 'Today, 10:30 AM';
    final duration = item is Map && item.containsKey('duration')
        ? item['duration']
        : '45 mins';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InteractiveCard(
        onTap: () {
          // Play video action
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: NexColors.card.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.1),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    height: 50,
                    width: 50,
                    decoration: BoxDecoration(
                      color: NexColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: NexColors.accent,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Get.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 12,
                              color: NexColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              date,
                              style: Get.textTheme.labelSmall?.copyWith(
                                color: NexColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(
                              Icons.timer_rounded,
                              size: 12,
                              color: NexColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              duration,
                              style: Get.textTheme.labelSmall?.copyWith(
                                color: NexColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.more_vert_rounded,
                    color: NexColors.textMuted.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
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

class InteractiveCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const InteractiveCard({super.key, required this.child, required this.onTap});

  @override
  State<InteractiveCard> createState() => _InteractiveCardState();
}

class _InteractiveCardState extends State<InteractiveCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.96,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) =>
            Transform.scale(scale: _scaleAnimation.value, child: child),
        child: widget.child,
      ),
    );
  }
}
