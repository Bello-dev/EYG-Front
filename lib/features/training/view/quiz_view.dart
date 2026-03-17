import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/course_model.dart';
import '../providers/training_provider.dart';

/// Quiz View — presents quiz questions for a course and submits answers
class QuizView extends ConsumerStatefulWidget {
  final String courseId;

  const QuizView({super.key, required this.courseId});

  @override
  ConsumerState<QuizView> createState() => _QuizViewState();
}

class _QuizViewState extends ConsumerState<QuizView> {
  final Map<String, String> _answers = {};
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final state = ref.read(trainingProvider);
      if (state.selectedCourse?.id != widget.courseId) {
        ref.read(trainingProvider.notifier).loadCourseDetail(widget.courseId);
      }
    });
  }

  List<QuizQuestionModel> get _questions {
    final course = ref.read(trainingProvider).selectedCourse;
    if (course == null) return [];
    return course.modules.expand((m) => m.quizQuestions).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final questions = _questions;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Course Quiz'),
        centerTitle: true,
        elevation: 0,
      ),
      body: _buildBody(state, questions),
    );
  }

  Widget _buildBody(TrainingState state, List<QuizQuestionModel> questions) {
    if (state.isLoading && questions.isEmpty) {
      return const CourseDetailSkeleton();
    }

    if (state.errorMessage != null && questions.isEmpty) {
      return ErrorStateWidget(
        message: state.errorMessage!,
        onRetry: () => ref
            .read(trainingProvider.notifier)
            .loadCourseDetail(widget.courseId),
      );
    }

    if (questions.isEmpty) {
      return const EmptyStateWidget(
        title: 'No Quiz Available',
        subtitle: 'This course does not have any quiz questions yet.',
        icon: Icons.quiz_outlined,
      );
    }

    // Quiz result
    if (_submitted && state.lastQuizResult != null) {
      return _buildResult(state);
    }

    // Quiz form
    return Column(
      children: [
        // Progress header
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Row(
            children: [
              Icon(Icons.quiz_rounded, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_answers.length} of ${questions.length} answered',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: questions.isEmpty
                          ? 0
                          : _answers.length / questions.length,
                      borderRadius: BorderRadius.circular(4),
                      backgroundColor: Colors.grey.shade200,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Questions
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: questions.length,
            itemBuilder: (context, index) {
              return _QuestionCard(
                index: index + 1,
                question: questions[index],
                selectedAnswer: _answers[questions[index].id],
                onSelected: (answer) {
                  setState(() {
                    _answers[questions[index].id] = answer;
                  });
                },
              );
            },
          ),
        ),

        // Submit button
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: _answers.length == questions.length && !state.isLoading
                  ? _submitQuiz
                  : null,
              icon: state.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(
                state.isLoading
                    ? 'Submitting…'
                    : 'Submit (${_answers.length}/${questions.length})',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResult(TrainingState state) {
    final result = state.lastQuizResult!;
    final passed = result.passed;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              passed ? Icons.celebration_rounded : Icons.sentiment_dissatisfied,
              size: 80,
              color: passed ? Colors.green : Colors.orange,
            ),
            const SizedBox(height: 24),
            Text(
              passed ? 'Congratulations!' : 'Keep Trying!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: passed ? Colors.green.shade700 : Colors.orange.shade700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'You scored ${result.score}%',
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 8),
            Text(
              passed
                  ? 'You passed! A certificate has been issued.'
                  : 'You need at least 70% to pass. Try again!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 32),
            if (!passed)
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _answers.clear();
                    _submitted = false;
                  });
                  ref.read(trainingProvider.notifier).clearQuizResult();
                },
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(180, 48),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Back to Course'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size(180, 48),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitQuiz() async {
    await ref.read(trainingProvider.notifier).submitQuiz(
          courseId: widget.courseId,
          answers: _answers,
        );
    setState(() => _submitted = true);
  }
}

class _QuestionCard extends StatelessWidget {
  final int index;
  final QuizQuestionModel question;
  final String? selectedAnswer;
  final ValueChanged<String> onSelected;

  const _QuestionCard({
    required this.index,
    required this.question,
    required this.selectedAnswer,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selectedAnswer != null
              ? AppColors.primary.withValues(alpha: 0.3)
              : Colors.grey.shade200,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Question header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$index',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    question.question,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Options
            ...question.options.map((entry) {
              final isSelected = selectedAnswer == entry.key;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => onSelected(entry.key),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: 0.08)
                          : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? AppColors.primary
                                : Colors.grey.shade200,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            entry.key,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            entry.value,
                            style: TextStyle(
                              fontSize: 14,
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.grey.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
