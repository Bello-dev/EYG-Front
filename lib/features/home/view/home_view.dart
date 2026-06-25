import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/access_control.dart';
import '../../../core/di/current_user_provider.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/access_restricted_card.dart';
import '../../mentees/view/mentees_view.dart';
import '../../mentorship/model/mentor_status_model.dart';
import '../../settings/view/settings_view.dart';
import '../../trainning/providers/training_provider.dart';
import '../../trainning/view/trainning_center_view.dart';
import '../data/static_home_data.dart';
import '../models/certification_progress.dart';
import '../models/locked_feature.dart';
import '../providers/home_provider.dart';
import '../widgets/app_header.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/certification_progress_card.dart';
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
    await trainingNotifier.loadCourseDetail(course.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    resizeToAvoidBottomInset: false,
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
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
        AppHeader(unreadNotificationsCount: homeState.unreadNotificationsCount),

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

                  if (homeState.currentQuote != null) ...[
                    const SizedBox(height: 1),
                    _QuoteCard(
                      quote: homeState.currentQuote!.text,
                      author: homeState.currentQuote!.author,
                    ),
                  ],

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

    // Course list
    return Column(
      children: state.courses
          .map(
            (course) => Padding(
              padding: const EdgeInsets.only(bottom: 1),
              child: _CourseCard(
                title: course.title,
                description: course.description ?? '',
                moduleCount: course.moduleCount,
                sectionCount: course.sectionCount,
                minGlobalProgress: course.minGlobalProgress,
                onTap: () =>
                    context.push(RoutePaths.courseDetailPath(course.id)),
              ),
            ),
          )
          .toList(),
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

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote, this.author});

  final String quote;
  final String? author;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border(
        top: BorderSide(color: AppColors.primary.withValues(alpha: 0.08)),
        bottom: BorderSide(color: AppColors.primary.withValues(alpha: 0.08)),
        left: BorderSide(color: AppColors.primary.withValues(alpha: 0.16)),
      ),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.pageHorizontalPadding,
        vertical: 18,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.format_quote_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('home.quote_label'),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '"$quote"',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontStyle: FontStyle.italic,
                    height: 1.5,
                  ),
                ),
                if (author != null && author!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    author!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.title,
    required this.description,
    required this.moduleCount,
    required this.sectionCount,
    required this.minGlobalProgress,
    required this.onTap,
  });
  final String title;
  final String description;
  final int moduleCount;
  final int sectionCount;
  final int minGlobalProgress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final compact = context.screenWidth < 380;
    final iconSize = compact ? 46.0 : 54.0;
    final arrowSize = compact ? 34.0 : 38.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.symmetric(
          horizontal: BorderSide(
            color: AppColors.primary.withValues(alpha: 0.07),
          ),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.pageHorizontalPadding,
            vertical: compact ? 16 : 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: iconSize,
                    height: iconSize,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: 0.18),
                          AppColors.equality.withValues(alpha: 0.18),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(compact ? 15 : 18),
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.primary,
                      size: compact ? 22 : 26,
                    ),
                  ),
                  SizedBox(width: compact ? 10 : 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.impact.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            tr('home.open_course'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.impactDark,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w900,
                                height: 1.25,
                                fontSize: compact ? 15 : null,
                              ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: arrowSize,
                    height: arrowSize,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.primary,
                      size: compact ? 17 : 19,
                    ),
                  ),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  description,
                  maxLines: compact ? 3 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _CourseMetaPill(
                    icon: Icons.view_module_outlined,
                    label: tr(
                      'home.modules_count',
                      namedArgs: {'count': '$moduleCount'},
                    ),
                  ),
                  _CourseMetaPill(
                    icon: Icons.layers_outlined,
                    label: tr(
                      'home.sections_count',
                      namedArgs: {'count': '$sectionCount'},
                    ),
                  ),
                  _CourseMetaPill(
                    icon: Icons.lock_open_rounded,
                    label: tr(
                      'home.unlock_at',
                      namedArgs: {'percent': '$minGlobalProgress'},
                    ),
                    emphasized: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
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

class _CourseMetaPill extends StatelessWidget {
  const _CourseMetaPill({
    required this.icon,
    required this.label,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: emphasized
          ? AppColors.equality.withValues(alpha: 0.16)
          : AppColors.surfaceVariant,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: emphasized ? AppColors.equalityDark : AppColors.textSecondary,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: emphasized
                  ? AppColors.equalityDark
                  : AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}
