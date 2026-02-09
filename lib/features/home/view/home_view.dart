import 'package:flutter/material.dart';
import 'package:mentor_her/features/home/widgets/app_header.dart';
import 'package:mentor_her/features/home/widgets/greeting_section.dart';
import 'package:mentor_her/features/home/widgets/certification_progress_card.dart';
import 'package:mentor_her/features/home/widgets/locked_feature_card.dart';
import 'package:mentor_her/features/home/widgets/info_card.dart';
import 'package:mentor_her/features/home/widgets/bottom_nav_bar.dart';
import 'package:mentor_her/features/home/data/mock_home_data.dart';

/// Home View
///
/// Main home screen displaying certification progress, locked features, and info cards
class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int _currentNavIndex = 0;

  void _onNavTap(int index) {
    setState(() {
      _currentNavIndex = index;
    });
    // TODO: Navigate to other screens when implemented
    // For now, just update the active tab
  }

  void _onResumeTap() {
    // TODO: Navigate to training module
    debugPrint(
      'Resume tapped for module: ${MockHomeData.certificationProgress.moduleId}',
    );
  }

  void _onAvatarTap() {
    // TODO: Navigate to profile or show menu
    debugPrint('Avatar tapped');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // App Header
            AppHeader(
              userInitial: 'S', // TODO: Get from user data
              onAvatarTap: _onAvatarTap,
            ),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),

                    // Greeting Section
                    const GreetingSection(
                      userName: 'Sarah', // TODO: Get from user data
                    ),

                    const SizedBox(height: 24),

                    // Certification Progress Card
                    CertificationProgressCard(
                      progress: MockHomeData.certificationProgress,
                      onResumeTap: _onResumeTap,
                    ),

                    const SizedBox(height: 20),

                    // Locked Features
                    ...MockHomeData.lockedFeatures.map((feature) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: LockedFeatureCard(feature: feature),
                      );
                    }),

                    const SizedBox(height: 4),

                    // Info Cards
                    ...MockHomeData.infoItems.map((info) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: InfoCard(info: info),
                      );
                    }),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Bottom Navigation Bar
            BottomNavBar(currentIndex: _currentNavIndex, onTap: _onNavTap),
          ],
        ),
      ),
    );
  }
}
