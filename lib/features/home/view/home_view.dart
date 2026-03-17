import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mentor_her/features/home/widgets/app_header.dart';
import 'package:mentor_her/features/mentees/view/mentees_view.dart';
import 'package:mentor_her/features/home/widgets/greeting_section.dart';
import 'package:mentor_her/features/home/widgets/certification_progress_card.dart';
import 'package:mentor_her/features/home/widgets/locked_feature_card.dart';
import 'package:mentor_her/features/home/widgets/info_card.dart';
import 'package:mentor_her/features/home/widgets/bottom_nav_bar.dart';
import 'package:mentor_her/features/home/data/mock_home_data.dart';
import 'package:mentor_her/features/settings/view/settings_view.dart';
import 'package:mentor_her/features/settings/viewmodel/settings_viewmodel.dart';
import 'package:mentor_her/features/trainning/view/trainning_center_view.dart';
import 'package:mentor_her/features/trainning/viewmodel/training_viewmodel.dart';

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
      resizeToAvoidBottomInset: false, // Ensure consistent layout when keyboard is visible
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _buildBody()),
            // Bottom Navigation Bar
            BottomNavBar(currentIndex: _currentNavIndex, onTap: _onNavTap),
          ],
        ),
      ),
    );
  }
  
  Widget _buildBody() {
    switch (_currentNavIndex) {
      case 0:
        return _buildHomeContent();
      case 1:
        return ChangeNotifierProvider(
          create: (_) => TrainingViewModel(),
          child: const TrainingCenterView(),
        );
      case 2:
        return const MenteesView();
      case 3:
        return ChangeNotifierProvider(
          create: (_) => SettingsViewModel(),
          child: const SettingsView(),
        );
      default:
        return _buildHomeContent();
    }
  }
  
  Widget _buildHomeContent() {
    return Column(
      children: [
        // App Header
        AppHeader(
          userInitial: 'S', // User's initial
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
                  userName: 'Sarah', // User's display name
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
      ],
    );
  }
}
