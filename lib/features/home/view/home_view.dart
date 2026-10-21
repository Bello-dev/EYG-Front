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
import '../../admin/provider/admin_provider.dart';
import '../../auth/model/user_model.dart';
import '../../notifications/providers/notification_provider.dart';
import '../../trainning/model/training_models.dart';
import '../../trainning/providers/training_provider.dart';
import '../providers/home_provider.dart';
import '../widgets/admin_analytics_home.dart';
import '../widgets/admin_network_home.dart';
import '../widgets/become_mentor_home.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/chief_risks_home.dart';
import '../widgets/chief_team_home.dart';
import '../widgets/home_neo_styles.dart';
import '../widgets/learner_formation_home.dart';
import '../widgets/learner_home.dart';
import '../widgets/maquette_drawer.dart';
import '../widgets/maquette_layout.dart';
import '../widgets/mentor_mentees_home.dart';
import '../widgets/mentor_reports_home.dart';
import '../widgets/role_homes.dart';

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
  /// Fond et largeur max de la coque mobile (équivalent `max-w-md` / 28rem).
  static const _shellBackground = MaquetteLayout.shellBackground;
  static const _shellMaxWidth = MaquetteLayout.shellMaxWidth;

  late int _currentNavIndex;
  var _refreshToken = 0;

  @override
  void initState() {
    super.initState();
    _currentNavIndex = widget.initialNavIndex.clamp(0, 3);
    Future.microtask(_loadHomeData);
  }

  void _onNavTap(int index) {
    if (index == 3) {
      context.push(RoutePaths.settings);
      return;
    }
    setState(() {
      _currentNavIndex = index;
    });
  }

  int? _chiefTeamCount(WidgetRef ref) {
    final role = ref.watch(currentUserProvider).valueOrNull?.role;
    if (role != UserRole.sectorChief && role != UserRole.regionalDirector) {
      return null;
    }
    return ref.watch(adminMentorsProvider).valueOrNull?.length;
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

  Widget _buildHomeShellColumn() => Column(
    children: [
      Expanded(child: SafeArea(bottom: false, child: _buildBody())),
      ColoredBox(
        color: const Color(0xFF073D77),
        child: SafeArea(
          top: false,
          child: BottomNavBar(
            currentIndex: _currentNavIndex,
            items: homeNavItems(
              ref.watch(currentUserProvider).valueOrNull?.role,
              teamCount: _chiefTeamCount(ref),
            ),
            onTap: _onNavTap,
          ),
        ),
      ),
    ],
  );

  Widget _maquetteShell(BuildContext context, Widget child) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = context.isExpandedWidth
        ? context.pageMaxWidth
        : _shellMaxWidth;
    final shell = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    );
    if (screenWidth <= _shellMaxWidth + 24) return shell;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(24), child: shell),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: systemBarsOnDarkNav,
    child: Scaffold(
      backgroundColor: _shellBackground,
      resizeToAvoidBottomInset: true,
      body: DecoratedBox(
        decoration: const BoxDecoration(color: _shellBackground),
        child: Center(child: _maquetteShell(context, _buildHomeShellColumn())),
      ),
    ),
  );

  String _roleBadge(UserRole? role, {required bool certified}) =>
      switch (role) {
        UserRole.mentor =>
          certified ? tr('home.role_certified_mentor') : tr('home.role_mentor'),
        UserRole.sectorChief => tr('home.role_sector_chief'),
        UserRole.regionalDirector => tr('home.role_regional_director'),
        UserRole.adminHq || UserRole.superAdmin => tr('home.role_admin_hq'),
        _ => tr('home.role_mentee'),
      };

  bool _showsGerms(UserRole? role) =>
      role == UserRole.mentee || role == UserRole.mentor || role == null;

  CourseModel? _visibleCourse(
    TrainingState trainingState,
    HomeState homeState,
  ) {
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

  Widget _roleHome(
    BuildContext context,
    TrainingState trainingState,
    HomeState homeState,
  ) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final currentQuote = homeState.currentQuote;
    final quote = currentQuote?.displayText(context.locale.languageCode);
    final author = currentQuote?.author;
    final role = user?.role;
    final course = _visibleCourse(trainingState, homeState);
    final modules = course == null
        ? 0
        : (course.moduleCount > 0
              ? course.moduleCount
              : course.sections.length);
    if (role == UserRole.adminHq || role == UserRole.superAdmin) {
      return AdminHome(
        moduleCount: modules,
        refreshToken: _refreshToken,
        quote: quote,
        quoteAuthor: author,
      );
    }
    if (role == UserRole.sectorChief || role == UserRole.regionalDirector) {
      return ChiefHome(
        refreshToken: _refreshToken,
        quote: quote,
        quoteAuthor: author,
      );
    }
    if (role == UserRole.mentor &&
        homeState.mentorStatus?.isCertified == true) {
      return MentorCertifiedHome(
        quote: quote,
        quoteAuthor: author,
        refreshToken: _refreshToken,
      );
    }
    return LearnerHome(
      course: course,
      completedModuleIds: trainingState.completedModuleIds,
      quote: quote,
      quoteAuthor: author,
      progressPercent: (trainingState.progress?.progressPercent ?? 0).round(),
      refreshToken: _refreshToken,
      onLessonValidated: _loadHomeData,
    );
  }

  Widget _buildBody() {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final role = user?.role;
    if (_currentNavIndex == 0) {
      return _buildHomeContent(user);
    }
    final tab = switch (_currentNavIndex) {
      1 => _secondTab(role),
      2 => _thirdTab(role),
      _ => const SizedBox.shrink(),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _homeTopBar(user),
        Expanded(
          child: SizedBox(width: double.infinity, child: tab),
        ),
      ],
    );
  }

  Widget _homeTopBar(UserModel? user) => HomeTopBar(
    germs: _showsGerms(user?.role) ? user?.germsBalance : null,
    onNotifications: () async {
      await context.push(RoutePaths.notifications);
      if (mounted) {
        await ref.read(notificationProvider.notifier).loadUnreadCount();
      }
    },
    onProfile: () => context.push(RoutePaths.editProfile),
    onGerms: () => showGermsSheet(
      context,
      ref,
      onShop: () => context.push(RoutePaths.shop),
    ),
  );

  Widget _secondTab(UserRole? role) {
    if (role != UserRole.adminHq &&
        role != UserRole.superAdmin &&
        role != UserRole.sectorChief &&
        role != UserRole.regionalDirector &&
        role != UserRole.mentor) {
      final trainingState = ref.watch(trainingProvider);
      final homeState = ref.watch(homeDashboardProvider);
      final course = _visibleCourse(trainingState, homeState);
      return LearnerFormationHome(
        course: course,
        completedModuleIds: trainingState.completedModuleIds,
        progressPercent: (trainingState.progress?.progressPercent ?? 0).round(),
      );
    }
    return switch (role) {
      UserRole.adminHq ||
      UserRole.superAdmin => AdminHqAnalyticsHome(refreshToken: _refreshToken),
      UserRole.sectorChief ||
      UserRole.regionalDirector => ChiefTeamHome(refreshToken: _refreshToken),
      UserRole.mentor => MentorReportsHome(refreshToken: _refreshToken),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _thirdTab(UserRole? role) => switch (role) {
    UserRole.adminHq ||
    UserRole.superAdmin => AdminNetworkHome(refreshToken: _refreshToken),
    UserRole.sectorChief ||
    UserRole.regionalDirector => ChiefRisksHome(refreshToken: _refreshToken),
    UserRole.mentor => MentorMenteesHome(refreshToken: _refreshToken),
    _ => _becomeMentorTab(),
  };

  Widget _becomeMentorTab() {
    final trainingState = ref.watch(trainingProvider);
    final homeState = ref.watch(homeDashboardProvider);
    final course = _visibleCourse(trainingState, homeState);
    final sections = [...?course?.sections];
    final completed = sections
        .where(
          (section) =>
              section.modules.isNotEmpty &&
              section.modules.every(
                (module) =>
                    trainingState.completedModuleIds.contains(module.id),
              ),
        )
        .length;
    final total = sections.isNotEmpty
        ? sections.length
        : (course?.moduleCount ?? course?.sectionCount ?? 0);
    return BecomeMentorHome(
      courseId: course?.id,
      completed: completed,
      total: total,
    );
  }

  String _helloName(UserModel? user) {
    final first = user?.firstName?.trim() ?? '';
    if (first.isNotEmpty) return first;
    final display = user?.displayName.trim() ?? '';
    if (display.isEmpty) return '';
    return display.split(RegExp(r'\s+')).first;
  }

  Widget _buildHomeContent(UserModel? user) {
    final trainingState = ref.watch(trainingProvider);
    final homeState = ref.watch(homeDashboardProvider);

    return Column(
      children: [
        _homeTopBar(user),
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
                  const SizedBox(height: MaquetteLayout.contentPaddingTop),
                  Padding(
                    padding: MaquetteLayout.homeContentPaddingFor(context),
                    child: NeoHomeHeader(
                      name: _helloName(user),
                      badge: _roleBadge(
                        user?.role,
                        certified: homeState.mentorStatus?.isCertified == true,
                      ),
                      offlineReady:
                          ref.watch(offlineCacheReadyProvider).valueOrNull ==
                          true,
                    ),
                  ),
                  const SizedBox(height: MaquetteLayout.sectionGap),
                  Padding(
                    padding: MaquetteLayout.homeContentPaddingFor(context),
                    child: _roleHome(context, trainingState, homeState),
                  ),
                  const SizedBox(height: MaquetteLayout.contentPaddingBottom),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
