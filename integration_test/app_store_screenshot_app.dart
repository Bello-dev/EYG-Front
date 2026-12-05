import 'dart:io';
import 'dart:ui';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:omundu/core/di/current_user_provider.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/core/models/core_models.dart';
import 'package:omundu/core/theme/app_theme.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/features/home/providers/home_provider.dart';
import 'package:omundu/features/home/view/home_view.dart';
import 'package:omundu/features/home/widgets/course_daily_actions.dart';
import 'package:omundu/features/home/widgets/weekly_guide_card.dart';
import 'package:omundu/features/notifications/providers/notification_provider.dart';
import 'package:omundu/features/onboarding/view/onboarding_view.dart';
import 'package:omundu/features/trainning/model/training_models.dart';
import 'package:omundu/features/trainning/providers/training_provider.dart';
import 'package:omundu/features/trainning/view/certificates_view.dart';
import 'package:omundu/features/trainning/view/course_detail_view.dart';
import 'package:omundu/features/trainning/view/courses_view.dart';
import 'package:omundu/features/trainning/view/module_detail_view.dart';
import 'package:omundu/features/trainning/view/quiz_view.dart';
import 'package:omundu/repositories/training_repository.dart';
import 'package:path_provider/path_provider.dart';

const _courseId = 'store-demo-course';
const _sectionId = 'store-demo-section';
const _lessonId = 'store-demo-listening';

Future<void> main() async {
  if (!Platform.isIOS ||
      !const bool.fromEnvironment('OMUNDU_STORE_SCREENSHOTS')) {
    throw StateError('This entry point is for the iOS screenshot job only.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  final route = PlatformDispatcher.instance.defaultRouteName;
  final parts = Uri.parse(route).pathSegments;
  if (parts.length != 3 || parts.first != 'omundu-store-screenshot') {
    throw StateError('Missing Omundu screenshot launch route: $route');
  }
  final scene = parts[2];
  final locale = switch (parts[1]) {
    'fr-FR' => const Locale('fr'),
    'en-GB' => const Locale('en'),
    _ => throw StateError('Unsupported screenshot locale.'),
  };
  final screen = switch (scene) {
    '00-welcome' => const OnboardingView(),
    '00-home' => const HomeView(),
    '01-catalogue' => const CoursesView(),
    '02-course' => const CourseDetailView(courseId: _courseId),
    '03-lesson' => const ModuleDetailView(
      courseId: _courseId,
      sectionId: _sectionId,
      moduleId: _lessonId,
    ),
    '04-quiz' => const QuizView(courseId: _courseId, sectionId: _sectionId),
    '05-certificate' => const CertificatesView(),
    _ => throw StateError('Unsupported screenshot scene.'),
  };
  final token = '${parts[1]}-$scene';
  await initializeDateFormatting(locale.languageCode);
  final fixtures = _demo(locale.languageCode == 'fr');
  // This app does not load a previously saved language from user preferences.
  var renderFailed = false;
  final renderNotes = <String>[];
  final previousBuilder = ErrorWidget.builder;
  ErrorWidget.builder = (details) {
    renderFailed = true;
    return previousBuilder(details);
  };
  final previousHandler = FlutterError.onError;
  FlutterError.onError = (details) {
    renderNotes.add(details.exceptionAsString());
    previousHandler?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    return true;
  };
  final router = GoRouter(
    initialLocation: '/',
    overridePlatformDefaultLocation: true,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            await Future<void>.delayed(const Duration(seconds: 2));
            final documents = await getApplicationDocumentsDirectory();
            await documents.create(recursive: true);
            if (renderNotes.isNotEmpty) {
              await File(
                '${documents.path}/store-screenshot-$token.issues',
              ).writeAsString(renderNotes.join('\n'), flush: true);
            }
            if (!renderFailed) {
              await File(
                '${documents.path}/store-screenshot-$token.ready',
              ).writeAsString('ready', flush: true);
            }
          });
          return screen;
        },
      ),
    ],
  );

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('fr')],
      startLocale: locale,
      fallbackLocale: const Locale('en'),
      saveLocale: false,
      path: 'assets/translations',
      child: ProviderScope(
        overrides: [
          trainingProvider.overrideWith(
            (ref) => _ScreenshotTraining(ref, fixtures),
          ),
          currentUserProvider.overrideWith((ref) async {
            if (scene != '00-home') return null;
            final date = DateTime.utc(2026, 11, 9);
            return UserModel(
              id: 'store-demo-learner',
              phone: '',
              displayName: 'Naya',
              firstName: 'Naya',
              role: UserRole.mentee,
              createdAt: date,
              updatedAt: date,
              profileComplete: true,
            );
          }),
          homeDashboardProvider.overrideWith(_ScreenshotHome.new),
          notificationProvider.overrideWith(_ScreenshotNotifications.new),
          apiClientProvider.overrideWith(
            (ref) => throw StateError('No API client in screenshot mode.'),
          ),
          offlineCacheReadyProvider.overrideWith((ref) async => false),
          weeklyGuidesProvider.overrideWith((ref) async => const {}),
          courseDailyActionsProvider.overrideWith(
            (ref) async => [
              (course: fixtures.courses.first, progress: fixtures.progress!),
            ],
          ),
        ],
        child: Builder(
          builder: (context) => MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            routerConfig: router,
          ),
        ),
      ),
    ),
  );
}

class _ScreenshotHome extends HomeNotifier {
  _ScreenshotHome(super.ref) {
    state = const HomeState(
      quotes: [
        QuoteModel(
          text: 'Listening is the first step to supporting someone.',
          textEn: 'Listening is the first step to supporting someone.',
          textFr: 'Accompagner, c’est d’abord écouter.',
          author: 'Omundu',
        ),
      ],
    );
  }

  @override
  Future<void> loadDashboard() async {}
}

class _ScreenshotNotifications extends NotificationNotifier {
  _ScreenshotNotifications(super.ref);

  @override
  Future<void> loadUnreadCount() async {}
}

class _ScreenshotTraining extends TrainingNotifier {
  _ScreenshotTraining(Ref ref, TrainingState fixtures)
    : super(_UnusedRepository(), ref) {
    state = fixtures;
  }

  @override
  Future<void> loadCourses({bool silent = false}) async {}

  @override
  Future<void> loadCourseDetail(String courseId, {bool silent = false}) async {}

  @override
  Future<void> loadCertificates() async {}

  @override
  Future<bool> saveModuleProgress({
    required String courseId,
    required String moduleId,
    int? positionSeconds,
    int? durationSeconds,
    int? lastPageViewed,
    int? totalPages,
    int? scrollPercent,
    List<int>? pagesViewed,
    int? timeSpentSeconds,
  }) async => true;
}

class _UnusedRepository implements TrainingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError(
    'The screenshot app must not call the API: ${invocation.memberName}',
  );
}

TrainingState _demo(bool french) {
  String copy(String en, String fr) => french ? fr : en;
  final date = DateTime.utc(2026, 11, 9);
  final lesson = ModuleModel(
    id: _lessonId,
    title: copy('Listening with empathy', 'Écouter avec empathie'),
    type: 'TEXT_ARTICLE',
    durationMinutes: 6,
    textContent: copy(
      '# Give the other person room to speak\n\n'
          'A good mentor listens to understand, not to prepare an answer. '
          'Leave time for silence and let the other person finish speaking.\n\n'
          '## Try this in your next session\n\n'
          '1. Ask an open question.\n2. Listen without interrupting.\n'
          '3. Repeat what you understood in your own words.\n\n'
          '> What would help you feel heard today?',
      '# Laisser la place à la parole\n\n'
          'Une bonne mentore écoute pour comprendre, pas pour préparer sa réponse. '
          'Laissez une place au silence et laissez l’autre personne finir.\n\n'
          '## À essayer lors de votre prochaine séance\n\n'
          '1. Posez une question ouverte.\n2. Écoutez sans interrompre.\n'
          '3. Reformulez ce que vous avez compris.\n\n'
          '> Qu’est-ce qui vous aiderait à vous sentir écoutée aujourd’hui ?',
    ),
  );
  final questions = [
    QuizQuestionModel(
      id: 'store-demo-question',
      questionText: copy(
        'How can you show a mentee that you are listening?',
        'Comment montrer à une filleule que vous l’écoutez ?',
      ),
      optionA: copy(
        'Listen and restate what you heard.',
        'Écouter et reformuler ses propos.',
      ),
      optionB: copy(
        'Offer advice before she finishes.',
        'Donner un conseil avant la fin.',
      ),
      optionC: copy('Change the subject.', 'Changer de sujet.'),
      optionD: copy(
        'Tell her what she should feel.',
        'Lui dire ce qu’elle devrait ressentir.',
      ),
    ),
  ];
  final section = SectionModel(
    id: _sectionId,
    title: copy('Mentorship Foundations', 'Les bases du mentorat'),
    description: copy(
      'Build trust through active listening.',
      'Développer la confiance par l’écoute active.',
    ),
    moduleCount: 2,
    modules: [
      lesson,
      ModuleModel(
        id: 'store-demo-boundaries',
        title: copy('Setting healthy boundaries', 'Poser des limites saines'),
        type: 'TEXT_ARTICLE',
        durationMinutes: 8,
      ),
    ],
    quiz: QuizModel(
      id: 'store-demo-quiz',
      quizType: 'SECTION',
      quizTypeDisplay: copy('Section quiz', 'Quiz de section'),
      questionCount: questions.length,
      questions: questions,
    ),
  );
  final course = CourseModel(
    id: _courseId,
    title: 'Peer Mentorship 101',
    description: copy(
      'Learn practical skills to support adolescents through peer mentoring.',
      'Apprenez à accompagner les adolescentes grâce au mentorat par les pairs.',
    ),
    createdAt: date,
    isCertificationCourse: true,
    minGlobalProgress: 100,
    moduleCount: 3,
    sectionCount: 2,
    sections: [
      section,
      SectionModel(
        id: 'store-demo-followup',
        title: copy(
          'Planning a mentoring session',
          'Préparer une séance de mentorat',
        ),
        orderIndex: 1,
        moduleCount: 1,
        modules: [
          ModuleModel(
            id: 'store-demo-plan',
            title: copy('Set a practical goal', 'Choisir un objectif concret'),
            type: 'TEXT_ARTICLE',
            durationMinutes: 7,
          ),
        ],
      ),
    ],
  );
  return TrainingState(
    courses: [course],
    selectedCourse: course,
    activeSectionId: _sectionId,
    moduleProgresses: section.modules
        .map(
          (module) => ModuleProgressModel.fromJson({
            'id': '${module.id}-progress',
            'module': module.id,
            'is_completed': true,
          }),
        )
        .toList(),
    progress: ProgressTrackingModel.fromJson({
      'course': _courseId,
      'total_modules': 3,
      'completed_modules': 2,
      'progress_percent': 67,
      'section_progress': {_sectionId: 100},
    }),
    certificates: [
      CertificateModel(
        id: 'store-demo-certificate',
        certificateNumber: 'OMUNDU-DEMO-001',
        courseId: _courseId,
        courseTitle: course.title,
        status: 'ISSUED',
        createdAt: date,
      ),
    ],
  );
}
