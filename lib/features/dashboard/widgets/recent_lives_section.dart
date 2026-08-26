import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/theme/app_theme.dart';
import 'package:nexcam/features/dashboard/controller/dashboard_controller.dart';
import 'package:nexcam/app/routes/app_routes.dart';
import 'interactive_card.dart';

class RecentLivesSection extends GetView<DashboardController> {
  const RecentLivesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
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
          child: Container(
            width: double.infinity,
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                  children: [
                    // Main Content (List or Empty State)
                    Positioned.fill(
                      child: Obx(() {
                        if (controller.recentLives.isEmpty) {
                          return GestureDetector(
                            onTap: () => _showHistoriesPopup(context),
                            behavior: HitTestBehavior.opaque,
                            child: _buildEmptyState(),
                          );
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
                          physics: const BouncingScrollPhysics(),
                          itemCount: controller.recentLives.length,
                          itemBuilder: (context, index) {
                            final item = controller.recentLives[index];
                            return _buildRecentLiveCard(context, item);
                          },
                        );
                      }),
                    ),

                    // Top Right Expand Icon
                    Positioned(
                      top: 12,
                      right: 12,
                      child: InteractiveCard(
                        onTap: () => _showHistoriesPopup(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            // color: Colors.white.withValues(alpha: 0.08),
                            color: NexColors.accentDim.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.open_in_full_rounded,
                            // color: NexColors.textMuted.withValues(alpha: 0.8),
                            color: NexColors.accent,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Column(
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
          style: Get.textTheme.bodyMedium?.copyWith(color: NexColors.textMuted),
        ),
      ],
    );
  }

  Widget _buildRecentLiveCard(BuildContext context, dynamic item) {
    final title = item is Map && item.containsKey('title')
        ? item['title']
        : 'Recorded Stream';
    final date = item is Map && item.containsKey('date')
        ? item['date']
        : 'Today, 10:30 AM';
    final duration = item is Map && item.containsKey('duration')
        ? item['duration']
        : '45 mins';
    final path = item is Map && item.containsKey('path')
        ? item['path'] as String
        : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InteractiveCard(
        onTap: () => _showDetailsPopup(context, title, date, duration, path),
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
                            const Icon(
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
                            const Icon(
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

  void _showHistoriesPopup(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.7),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, animation, secondaryAnimation) => const SizedBox(),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInBack,
        );
        return Stack(
          children: [
            FadeTransition(
              opacity: animation,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                child: const SizedBox.expand(),
              ),
            ),
            ScaleTransition(
              scale: curvedAnimation,
              child: FadeTransition(
                opacity: animation,
                child: Center(child: _buildHistoriesPopupContent(context)),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHistoriesPopupContent(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: size.width * 0.85,
        height: size.height * 0.80,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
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
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Live History',
                      style: Get.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 24),
                Expanded(
                  child: Obx(() {
                    if (controller.recentLives.isEmpty) {
                      return _buildEmptyState();
                    }
                    return ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: controller.recentLives.length,
                      itemBuilder: (context, index) {
                        final item = controller.recentLives[index];
                        return _buildRecentLiveCard(context, item);
                      },
                    );
                  }),
                ),
              ],
            ),
          ),
        );
  }

  void _showDetailsPopup(
    BuildContext context,
    String title,
    String date,
    String duration,
    String path,
  ) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.6),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, animation, secondaryAnimation) => const SizedBox(),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInBack,
        );
        return Stack(
          children: [
            FadeTransition(
              opacity: animation,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: const SizedBox.expand(),
              ),
            ),
            ScaleTransition(
              scale: curvedAnimation,
              child: FadeTransition(
                opacity: animation,
                child: Center(
                  child: _buildPopupContent(context, title, date, duration, path),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPopupContent(
    BuildContext context,
    String title,
    String date,
    String duration,
    String path,
  ) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.85,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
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
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 72,
                  width: 72,
                  decoration: BoxDecoration(
                    color: NexColors.accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: NexColors.accent,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  title,
                  style: Get.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 14,
                      color: NexColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      date,
                      style: Get.textTheme.bodyMedium?.copyWith(
                        color: NexColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.timer_rounded,
                      size: 14,
                      color: NexColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$duration duration',
                      style: Get.textTheme.bodyMedium?.copyWith(
                        color: NexColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                Row(
                  children: [
                    Expanded(
                      child: _buildPopupButton(
                        icon: Icons.close_rounded,
                        label: 'Close',
                        color: Colors.white,
                        onTap: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildPopupButton(
                        icon: Icons.play_circle_fill_rounded,
                        label: 'Play',
                        color: NexColors.accent,
                        isPrimary: true,
                        onTap: () {
                          Navigator.pop(context);
                          if (path.isNotEmpty) {
                            Get.toNamed(AppRoutes.videoPlayer, arguments: path);
                          } else {
                            Get.snackbar(
                              'Error',
                              'Video file not found',
                              backgroundColor: Colors.red.withValues(alpha: 0.15),
                              colorText: Colors.red,
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
  }

  Widget _buildPopupButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    return InteractiveCard(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isPrimary ? color : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: isPrimary
              ? null
              : Border.all(color: color.withValues(alpha: 0.2)),
          boxShadow: isPrimary
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isPrimary ? Colors.white : color, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: Get.textTheme.titleSmall?.copyWith(
                color: isPrimary ? Colors.white : color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
