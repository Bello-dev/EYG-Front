import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/platform/ios_webkit.dart';
import '../../../core/platform/system_bars.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/access_restricted_card.dart';
import '../../auth/model/user_model.dart';
import '../../admin/view/admin_analytics_view.dart';
import '../../admin/view/admin_mentors_view.dart';
import '../../admin/view/admin_users_view.dart';
import '../../mentees/view/mentees_view.dart';
import '../../reporting/view/reports_view.dart';
import '../../reporting/view/risks_view.dart';
import '../../mentorship/model/mentor_status_model.dart';
import '../../notifications/providers/notification_provider.dart';
import '../../trainning/model/training_models.dart';
import '../../trainning/providers/training_provider.dart';
import '../../trainning/ui/course_catalog_cards.dart';
import '../../trainning/view/trainning_center_view.dart';
import '../data/static_home_data.dart';
import '../models/certification_progress.dart';
import '../models/locked_feature.dart';
import '../providers/home_provider.dart';
import '../widgets/become_mentor_home.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/certification_progress_card.dart';
import '../widgets/daily_quote_card.dart';
import '../widgets/home_neo_styles.dart';
import '../widgets/learner_home.dart';
import '../widgets/role_homes.dart';
import '../../settings/view/settings_view.dart';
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
  var _refreshToken = 0;

  @override
  void initState() {
    super.initState();
    _currentNavIndex = widget.initialNavIndex.clamp(0, 3);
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
    if (mounted) setState(() => _refreshToken++);
    await Future.wait([
      homeNotifier.loadDashboard(),
      trainingNotifier.loadCourses(),
      ref.read(notificationProvider.notifier).loadUnreadCount(),
    ]);
    if (!mounted) return;
    ref.invalidate(offlineCacheReadyProvider);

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
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: systemBarsOnDarkNav,
    child: Scaffold(
    backgroundColor: AppColors.background,
    resizeToAvoidBottomInset: true,
    body: DecoratedBox(
      decoration: _currentNavIndex == 0
          ? const BoxDecoration(color: Color(0xFFF2F5FA))
          : BoxDecoration(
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
          Expanded(
            child: SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: _currentNavIndex == 0 ? 480 : context.pageMaxWidth),
                  child: _buildBody(),
                ),
              ),
            ),
          ),
          BottomNavBar(
            currentIndex: _currentNavIndex,
            items: homeNavItems(ref.watch(currentUserProvider).valueOrNull?.role),
            onTap: _onNavTap,
          ),
        ],
      ),
    ),
    ),
  );

  String _roleBadge(UserRole? role, {required bool certified}) {
    return switch (role) {
      UserRole.mentor => certified ? 'Mentore certifiée' : 'Mentore',
      UserRole.sectorChief => 'Chef Secteur',
      UserRole.regionalDirector => 'Directeur régional',
      UserRole.adminHq || UserRole.superAdmin => 'Admin HQ',
      _ => 'Mentorée',
    };
  }

  bool _showsGerms(UserRole? role) => role == UserRole.mentee || role == UserRole.mentor || role == null;

  CourseModel? _visibleCourse(TrainingState trainingState, HomeState homeState) {
    final selected = trainingState.selectedCourse;
    if (selected != null && selected.sections.isNotEmpty) return selected;
    if (trainingState.courses.isEmpty) return selected;
    final preferred = homeState.mentorStatus?.certificationCourseId;
    final listed = preferred == null
        ? trainingState.courses.first
        : trainingState.courses.firstWhere(
            (course) => course.id == preferred,
            orElse: () => trainingState.courses.first,
          );
    if (selected != null && selected.id == listed.id) return selected;
    return listed;
  }

  Widget _roleHome(BuildContext context, TrainingState trainingState, HomeState homeState) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final currentQuote = homeState.currentQuote;
    final quote = currentQuote?.displayText(context.locale.languageCode);
    final author = currentQuote?.author;
    final role = user?.role;
    final course = _visibleCourse(trainingState, homeState);
    final modules = course == null ? 0 : (course.moduleCount > 0 ? course.moduleCount : course.sections.length);
    if (role == UserRole.adminHq || role == UserRole.superAdmin) {
      return AdminHome(
        moduleCount: modules,
        refreshToken: _refreshToken,
        quote: quote,
        quoteAuthor: author,
      );
    }
    if (role == UserRole.sectorChief || role == UserRole.regionalDirector) {
      return ChiefHome(refreshToken: _refreshToken, quote: quote, quoteAuthor: author);
    }
    if (role == UserRole.mentor && homeState.mentorStatus?.isCertified == true) {
      return MentorCertifiedHome(quote: quote, quoteAuthor: author, refreshToken: _refreshToken);
    }
    return LearnerHome(
      course: course,
      completedModuleIds: trainingState.completedModuleIds,
      quote: quote,
      quoteAuthor: author,
      progressPercent: (trainingState.progress?.progressPercent ?? 0).round(),
      refreshToken: _refreshToken,
    );
  }

  Widget _buildBody() {
    final role = ref.watch(currentUserProvider).valueOrNull?.role;
    return switch (_currentNavIndex) {
      1 => _secondTab(role),
      2 => _thirdTab(role),
      3 => const SettingsView(showMainNav: false),
      _ => _buildHomeContent(),
    };
  }

  Widget _secondTab(UserRole? role) {
    return switch (role) {
      UserRole.adminHq || UserRole.superAdmin => const AdminAnalyticsView(),
      UserRole.sectorChief || UserRole.regionalDirector => const AdminMentorsView(),
      UserRole.mentor => const ReportsView(showShell: false),
      _ => const TrainingCenterView(),
    };
  }

  Widget _thirdTab(UserRole? role) {
    return switch (role) {
      UserRole.adminHq || UserRole.superAdmin => const AdminUsersView(),
      UserRole.sectorChief || UserRole.regionalDirector => const RisksView(showShell: false),
      UserRole.mentor => const MenteesView(),
      _ => _becomeMentorTab(),
    };
  }

  Widget _becomeMentorTab() {
    final trainingState = ref.watch(trainingProvider);
    final homeState = ref.watch(homeDashboardProvider);
    final course = _visibleCourse(trainingState, homeState);
    final sections = [...?course?.sections];
    final completed = sections.where((section) => section.modules.isNotEmpty && section.modules.every((module) => trainingState.completedModuleIds.contains(module.id))).length;
    final total = sections.isNotEmpty ? sections.length : (course?.moduleCount ?? course?.sectionCount ?? 0);
    return BecomeMentorHome(courseId: course?.id, completed: completed, total: total);
  }

  String _helloName(UserModel? user) {
    final first = user?.firstName?.trim() ?? '';
    if (first.isNotEmpty) return first;
    final display = user?.displayName.trim() ?? '';
    if (display.isEmpty) return '';
    return display.split(RegExp(r'\s+')).first;
  }

  String _initials(UserModel? user) {
    final source = _helloName(user);
    if (source.isEmpty) return '';
    final parts = (user?.displayName ?? source).trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    final letters = parts.map((part) => part[0]).join();
    if (letters.isEmpty) return source[0].toUpperCase();
    return letters.length > 2 ? letters.substring(0, 2).toUpperCase() : letters.toUpperCase();
  }

  Widget _buildHomeContent() {
    final trainingState = ref.watch(trainingProvider);
    final homeState = ref.watch(homeDashboardProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;

    return Column(
      children: [
        HomeTopBar(
          germs: _showsGerms(user?.role) ? user?.germsBalance : null,
          onNotifications: () async {
            await context.push(RoutePaths.notifications);
            if (mounted) {
              await ref.read(notificationProvider.notifier).loadUnreadCount();
            }
          },
          onProfile: () => _onNavTap(3),
          onGerms: () => showGermsSheet(context, onShop: () => context.push(RoutePaths.shop)),
        ),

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
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: DemoHomeHeader(
                      name: _helloName(user),
                      badge: _roleBadge(user?.role, certified: homeState.mentorStatus?.isCertified == true),
                      offlineReady: ref.watch(offlineCacheReadyProvider).valueOrNull == true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: _roleHome(context, trainingState, homeState),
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
