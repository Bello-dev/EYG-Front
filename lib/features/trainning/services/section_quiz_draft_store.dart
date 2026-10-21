import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persists an unfinished section quiz locally without sending partial answers.
class SectionQuizDraftStore {
  const SectionQuizDraftStore();

  static const _keyPrefix = 'section-quiz-draft-v1';

  Future<SectionQuizDraft?> read({
    required String userId,
    required String courseId,
    required String sectionId,
    required String quizId,
    required String questionFingerprint,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(
      _key(userId, courseId, sectionId, quizId),
    );
    if (raw == null) return null;

    try {
      final draft = SectionQuizDraft.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      if (draft.questionFingerprint != questionFingerprint) {
        await clear(
          userId: userId,
          courseId: courseId,
          sectionId: sectionId,
          quizId: quizId,
        );
        return null;
      }
      return draft;
    } catch (_) {
      await clear(
        userId: userId,
        courseId: courseId,
        sectionId: sectionId,
        quizId: quizId,
      );
      return null;
    }
  }

  Future<void> write({
    required String userId,
    required String courseId,
    required String sectionId,
    required String quizId,
    required SectionQuizDraft draft,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _key(userId, courseId, sectionId, quizId),
      jsonEncode(draft.toJson()),
    );
  }

  Future<void> clear({
    required String userId,
    required String courseId,
    required String sectionId,
    required String quizId,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_key(userId, courseId, sectionId, quizId));
  }

  String _key(
    String userId,
    String courseId,
    String sectionId,
    String quizId,
  ) => '$_keyPrefix:$userId:$courseId:$sectionId:$quizId';
}

class SectionQuizDraft {
  const SectionQuizDraft({
    required this.questionFingerprint,
    required this.answers,
    required this.questionIndex,
  });

  factory SectionQuizDraft.fromJson(Map<String, dynamic> json) {
    final rawAnswers = json['answers'] as Map<String, dynamic>? ?? const {};
    return SectionQuizDraft(
      questionFingerprint: json['questionFingerprint'] as String? ?? '',
      answers: rawAnswers.map((key, value) => MapEntry(key, value.toString())),
      questionIndex: (json['questionIndex'] as num?)?.toInt() ?? 0,
    );
  }

  final String questionFingerprint;
  final Map<String, String> answers;
  final int questionIndex;

  Map<String, dynamic> toJson() => {
    'questionFingerprint': questionFingerprint,
    'answers': answers,
    'questionIndex': questionIndex,
  };
}
