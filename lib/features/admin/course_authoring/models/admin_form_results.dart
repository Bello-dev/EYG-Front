class CourseFormResult {
  const CourseFormResult({
    required this.title,
    required this.description,
    required this.minGlobalProgress,
    required this.minPassScore,
    required this.rewardGerms,
    required this.isCertificationCourse,
    required this.requiredForMentorCertification,
  });

  final String title;
  final String description;
  final int minGlobalProgress;
  final int minPassScore;
  final int rewardGerms;
  final bool isCertificationCourse;
  final bool requiredForMentorCertification;
}

class SectionFormResult {
  const SectionFormResult({required this.title, required this.description});

  final String title;
  final String description;
}

class ModuleFormResult {
  const ModuleFormResult({
    required this.title,
    required this.type,
    required this.textContent,
    required this.durationMinutes,
  });

  final String title;
  final String type;
  final String textContent;
  final int? durationMinutes;
}

class QuizFormResult {
  const QuizFormResult({required this.minPassScore, required this.questions});

  final int minPassScore;
  final List<Map<String, dynamic>> questions;
}
