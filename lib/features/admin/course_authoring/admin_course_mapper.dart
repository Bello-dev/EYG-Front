import '../../trainning/model/training_models.dart';
import '../model/admin_models.dart';

/// Maps admin course payloads to learner-facing models for preview UI.
class AdminCourseMapper {
  const AdminCourseMapper._();

  static CourseModel toCourse(AdminCourseModel course) => CourseModel(
    id: course.id,
    title: course.title,
    description: course.description.isEmpty ? null : course.description,
    minGlobalProgress: course.minGlobalProgress,
    minPassScore: course.minPassScore,
    rewardGerms: course.rewardGerms,
    isCertificationCourse: course.isCertificationCourse,
    isPublished: course.isPublished,
    sectionCount: course.sectionCount,
    moduleCount: course.moduleCount,
    sections: course.sections.map(toSection).toList(),
    createdAt: DateTime.now(),
  );

  static SectionModel toSection(AdminSectionModel section) => SectionModel(
    id: section.id,
    title: section.title,
    description: section.description.isEmpty ? null : section.description,
    orderIndex: section.orderIndex,
    moduleCount: section.moduleCount,
    modules: section.modules.map(toModule).toList(),
    quiz: section.quiz.exists ? toQuiz(section.quiz) : null,
  );

  static ModuleModel toModule(AdminModuleModel module) => ModuleModel(
    id: module.id,
    title: module.title,
    type: module.type,
    assetProvider: module.assetProvider.isEmpty ? null : module.assetProvider,
    assetStatus: module.assetStatus.isEmpty ? null : module.assetStatus,
    originalFilename: module.originalFilename.isEmpty
        ? null
        : module.originalFilename,
    mimeType: module.mimeType.isEmpty ? null : module.mimeType,
    textContent: module.textContent.isEmpty ? null : module.textContent,
    fileSize: module.fileSize,
    externalAssetId: module.externalAssetId.isEmpty
        ? null
        : module.externalAssetId,
    accessType: module.accessType?.isEmpty ?? true ? null : module.accessType,
    accessUrl: module.accessUrl?.isEmpty ?? true ? null : module.accessUrl,
    expiresAt: module.expiresAt,
    streamVideoId: module.streamVideoId?.isEmpty ?? true
        ? null
        : module.streamVideoId,
    streamLibraryId: module.streamLibraryId?.isEmpty ?? true
        ? null
        : module.streamLibraryId,
    orderIndex: module.orderIndex,
    durationMinutes: module.durationMinutes > 0 ? module.durationMinutes : null,
  );

  static QuizModel toQuiz(AdminQuizModel quiz) => QuizModel(
    id: quiz.id,
    quizType: quiz.quizType.isEmpty ? 'SECTION' : quiz.quizType,
    quizTypeDisplay: quiz.quizType,
    minPassScore: quiz.minPassScore == 0 ? 80 : quiz.minPassScore,
    questionCount: quiz.questionCount,
    questions: quiz.questions.map(toQuestion).toList(),
  );

  static QuizQuestionModel toQuestion(AdminQuizQuestionModel question) =>
      QuizQuestionModel(
        id: question.id,
        questionText: question.questionText,
        optionA: question.optionA,
        optionB: question.optionB,
        optionC: question.optionC,
        optionD: question.optionD,
        orderIndex: question.orderIndex,
        durationSeconds: question.durationSeconds,
      );
}
