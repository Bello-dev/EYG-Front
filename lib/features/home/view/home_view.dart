import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/access_control.dart';
import '../../../core/di/current_user_provider.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/platform/ios_webkit.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/access_restricted_card.dart';
import '../../mentees/view/mentees_view.dart';
import '../../mentorship/model/mentor_status_model.dart';
import '../../notifications/providers/notification_provider.dart';
import '../../settings/view/settings_view.dart';
import '../../trainning/providers/training_provider.dart';
import '../../trainning/ui/course_catalog_cards.dart';
import '../../trainning/view/trainning_center_view.dart';
import '../data/static_home_data.dart';
import '../models/certification_progress.dart';
import '../models/locked_feature.dart';
import '../providers/home_provider.dart';
import '../widgets/app_header.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/certification_progress_card.dart';
import '../widgets/daily_quote_card.dart';
import '../widgets/greeting_section.dart';
import '../widgets/info_card.dart';
import '../widgets/locked_feature_card.dart';

/// Home View
///
/// Main home screen displaying available courses, locked features, and info cards
class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key, this.initialNavIndex = 0});

  final int initialNavIndex;

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  late int _currentNavIndex;

  @override
  void initState() {
    super.initState();
    _currentNavIndex = widget.initialNavIndex;
    Future.microtask(_loadHomeData);
  }

  void _onNavTap(int index) {
    setState(() {
      _currentNavIndex = index;
    });
  }

  Future<void> _loadHomeData() async {
    final trainingNotifier = ref.read(trainingProvider.notifier);
    final homeNotifier = ref.read(homeDashboardProvider.notifier);
    await Future.wait([
      homeNotifier.loadDashboard(),
      trainingNotifier.loadCourses(),
      ref.read(notificationProvider.notifier).loadUnreadCount(),
    ]);
    if (!mounted) return;

    final trainingState = ref.read(trainingProvider);
    if (trainingState.courses.isEmpty) return;

    final mentorStatus = ref.read(homeDashboardProvider).mentorStatus;
    final preferredCourseId = mentorStatus?.certificationCourseId;
    final course = preferredCourseId == null
        ? trainingState.courses.first
        : trainingState.courses.firstWhere(
            (course) => course.id == preferredCourseId,
            orElse: () => trainingState.courses.first,
          );
    if (isIosWebKitBrowser) return;
    await trainingNotifier.loadCourseDetail(course.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    resizeToAvoidBottomInset: false,
    body: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        gradient: isIosWebKitBrowser
            ? null
            : const LinearGradient(
                colors: [
                  AppColors.background,
                  AppColors.surfaceTint,
                  AppColors.backgroundWarm,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
      ),
      child: Column(
        children: [
          Expanded(child: SafeArea(bottom: false, child: _buildBody())),
          BottomNavBar(currentIndex: _currentNavIndex, onTap: _onNavTap),
        ],
      ),
    ),
  );

  Widget _buildBody() {
    switch (_currentNavIndex) {
      case 0:
        return _buildHomeContent();
      case 1:
        return const TrainingCenterView();
      case 2:
        final currentUser = ref.watch(currentUserProvider);
        return currentUser.when(
          data: (user) {
            if (user != null && AccessControl.hasMentorWorkspace(user)) {
              return const MenteesView();
            }
            return const AccessRestrictedCard();
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const AccessRestrictedCard(),
        );
      case 3:
        return const SettingsView();
      default:
        return _buildHomeContent();
    }
  }

  Widget _buildHomeContent() {
    final trainingState = ref.watch(trainingProvider);
    final homeState = ref.watch(homeDashboardProvider);
    final mentorStatus = homeState.mentorStatus;
    final lockedFeatures = _visibleLockedFeatures(mentorStatus);
    final certProgress = _buildCertificationProgress(homeState, trainingState);

    return Column(
      children: [
        const AppHeader(),

        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              await _loadHomeData();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 6),
                  const GreetingSection(),

                  if (homeState.currentQuote != null)
                    DailyQuoteCard(
                      quote: homeState.currentQuote!.text,
                      author: homeState.currentQuote!.author,
                      currentIndex: homeState.currentQuoteIndex,
                      quoteCount: homeState.quotes.length,
                      onPrevious: homeState.quotes.length > 1
                          ? ref
                                .read(homeDashboardProvider.notifier)
                                .showPreviousQuote
                          : null,
                      onNext: homeState.quotes.length > 1
                          ? ref
                                .read(homeDashboardProvider.notifier)
                                .showNextQuote
                          : null,
                    ),

                  if (certProgress != null) ...[
                    const SizedBox(height: 1),
                    CertificationProgressCard(
                      progress: certProgress,
                      onResumeTap: () => setState(() => _currentNavIndex = 1),
                    ),
                  ],

                  const SizedBox(height: 28),

                  // Available Courses Section
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.pageHorizontalPadding,
                    ),
                    child: _SectionTitle(
                      eyebrow: tr('home.learning_path_eyebrow'),
                      title: tr('home.available_courses'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildCoursesSection(trainingState, context),

                  const SizedBox(height: 28),

                  // Locked Features
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.pageHorizontalPadding,
                    ),
                    child: _SectionTitle(
                      eyebrow: tr('home.unlock_eyebrow'),
                      title: tr('home.features'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...lockedFeatures.map(
                    (feature) => Padding(
                      padding: const EdgeInsets.only(bottom: 1),
                      child: LockedFeatureCard(feature: feature),
                    ),
                  ),

                  if (lockedFeatures.isEmpty) ...[
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.pageHorizontalPadding,
                      ),
                      child: Text(
                        tr('home.all_features_unlocked'),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 28),

                  // Info Cards
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.pageHorizontalPadding,
                    ),
                    child: _SectionTitle(
                      eyebrow: tr('home.field_guidance_eyebrow'),
                      title: tr('home.tips_resources'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...StaticHomeData.infoItems.map(
                    (info) => Padding(
                      padding: const EdgeInsets.only(bottom: 1),
                      child: InfoCard(info: info),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<LockedFeature> _visibleLockedFeatures(MentorStatusModel? status) =>
      StaticHomeData.lockedFeatures.where((feature) {
        if (feature.id == 'feature_001' && status?.canSubmitReports == true) {
          return false;
        }
        if (feature.id == 'feature_002' && status?.isCertified == true) {
          return false;
        }
        return true;
      }).toList();

  CertificationProgress? _buildCertificationProgress(
    HomeState homeState,
    TrainingState trainingState,
  ) {
    final status = homeState.mentorStatus;
    if (status?.isCertified == true || trainingState.courses.isEmpty) {
      return null;
    }

    final progress = trainingState.progress;
    final course = progress == null
        ? trainingState.courses.first
        : trainingState.courses.firstWhere(
            (course) => course.id == progress.courseId,
            orElse: () => trainingState.courses.first,
          );
    final totalModules = progress?.totalModules ?? course.moduleCount;
    final safeTotalModules = totalModules > 0 ? totalModules : 1;
    final completedModules = (progress?.completedModules ?? 0).clamp(
      0,
      safeTotalModules,
    );
    final currentModule = completedModules >= safeTotalModules
        ? safeTotalModules
        : completedModules + 1;
    final progressPercentage =
        progress?.progressPercent.round().clamp(0, 100) ??
        ((completedModules / safeTotalModules) * 100).round().clamp(0, 100);
    final minutesRemaining = ((safeTotalModules - completedModules) * 15).clamp(
      0,
      999,
    );

    return CertificationProgress(
      id: status?.certificationCourseId ?? course.id,
      title: status?.certificationCourseTitle ?? course.title,
      imageUrl:
          'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?w=800',
      badgeText: 'home.cert_badge',
      progressPercentage: progressPercentage,
      currentModule: currentModule,
      totalModules: safeTotalModules,
      minutesRemaining: minutesRemaining,
      moduleId: course.id,
    );
  }

  Widget _buildCoursesSection(TrainingState state, BuildContext context) {
    // Error state
    if (state.errorMessage != null && state.courses.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: context.pageHorizontalPadding,
          vertical: 18,
        ),
        decoration: BoxDecoration(
          color: AppColors.errorLight,
          border: Border.symmetric(
            horizontal: BorderSide(
              color: AppColors.error.withValues(alpha: 0.14),
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red.shade700),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    state.errorMessage!,
                    style: TextStyle(
                      color: Colors.red.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () =>
                    ref.read(trainingProvider.notifier).loadCourses(),
                icon: const Icon(Icons.refresh),
                label: Text(tr('home.retry')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Loading state
    if (state.isLoading && state.courses.isEmpty) {
      return Column(
        children: [
          _buildCourseCardSkeleton(),
          const SizedBox(height: 12),
          _buildCourseCardSkeleton(),
        ],
      );
    }

    // Empty state
    if (state.courses.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          vertical: 34,
          horizontal: context.pageHorizontalPadding,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.symmetric(
            horizontal: BorderSide(
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.school_outlined,
              size: 48,
              color: AppColors.primary.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 12),
            Text(
              tr('home.no_courses_title'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr('home.no_courses_subtitle'),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // Course list — certification featured card matches Formation tab
    final certIndex = state.courses.indexWhere(
      (course) => course.isCertificationCourse,
    );
    final featuredCertification = certIndex == -1
        ? null
        : state.courses[certIndex];
    final listCourses = featuredCertification == null
        ? state.courses
        : state.courses
              .where((course) => course.id != featuredCertification.id)
              .toList();

    return Column(
      children: [
        if (featuredCertification != null)
          FeaturedCertificationCourseCard(
            title: featuredCertification.title,
            description: featuredCertification.description ?? '',
            moduleCount: featuredCertification.moduleCount,
            sectionCount: featuredCertification.sectionCount,
            minGlobalProgress: featuredCertification.minGlobalProgress,
            onTap: () => context.push(
              RoutePaths.courseDetailPath(featuredCertification.id),
            ),
          ),
        ...listCourses.map(
          (course) => CourseCatalogListCard(
            title: course.title,
            description: course.description ?? '',
            moduleCount: course.moduleCount,
            sectionCount: course.sectionCount,
            minGlobalProgress: course.minGlobalProgress,
            isCertification: course.isCertificationCourse,
            onTap: () => context.push(RoutePaths.courseDetailPath(course.id)),
          ),
        ),
      ],
    );
  }

  Widget _buildCourseCardSkeleton() => Container(
    width: double.infinity,
    padding: EdgeInsets.symmetric(
      horizontal: context.pageHorizontalPadding,
      vertical: 18,
    ),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.symmetric(
        horizontal: BorderSide(
          color: AppColors.primary.withValues(alpha: 0.06),
        ),
      ),
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 14,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 12,
                width: 100,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            shape: BoxShape.circle,
          ),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.eyebrow, required this.title});

  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w900,
        ),
      ),
    ],
  );
}
