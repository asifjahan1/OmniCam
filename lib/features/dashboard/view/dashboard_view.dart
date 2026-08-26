import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/theme/app_theme.dart';
import 'package:nexcam/features/dashboard/controller/dashboard_controller.dart';

import '../widgets/dashboard_header.dart';
import '../widgets/ip_badge.dart';
import '../widgets/hero_card.dart';
import '../widgets/recent_lives_section.dart';
import '../widgets/dashboard_footer.dart';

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
                ...[
                  const SizedBox(height: 24),
                  const DashboardHeader(),
                  const SizedBox(height: 12),
                  const IpBadge(),
                  const SizedBox(height: 40),
                  const HeroCard(),
                  const SizedBox(height: 20),
                ]
                    .animate(interval: const Duration(milliseconds: 80))
                    .fadeIn(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutQuad,
                    )
                    .slideY(begin: 0.05, end: 0, curve: Curves.easeOutQuad),
                Expanded(
                  child: const RecentLivesSection()
                      .animate(delay: const Duration(milliseconds: 320))
                      .fadeIn(
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutQuad,
                      )
                      .slideY(begin: 0.05, end: 0, curve: Curves.easeOutQuad),
                ),
                const SizedBox(height: 20),
                const DashboardFooter()
                    .animate(delay: const Duration(milliseconds: 400))
                    .fadeIn(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutQuad,
                    )
                    .slideY(begin: 0.05, end: 0, curve: Curves.easeOutQuad),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
