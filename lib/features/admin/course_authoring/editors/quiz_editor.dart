import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../trainning/ui/final_exam/final_exam_constants.dart';
import '../../model/admin_models.dart';
import '../models/admin_form_results.dart';

class QuizQuestionDraft {
  QuizQuestionDraft({
    String question = '',
    String optionA = '',
    String optionB = '',
    String optionC = '',
    String optionD = '',
    this.correctOption = 'A',
    int durationSeconds = FinalExamConstants.questionSeconds,
  }) : questionController = TextEditingController(text: question),
       optionAController = TextEditingController(text: optionA),
       optionBController = TextEditingController(text: optionB),
       optionCController = TextEditingController(text: optionC),
       optionDController = TextEditingController(text: optionD),
       durationController = TextEditingController(text: '$durationSeconds');

  factory QuizQuestionDraft.fromModel(
    AdminQuizQuestionModel model, {
    bool includeDuration = false,
  }) => QuizQuestionDraft(
    question: model.questionText,
    optionA: model.optionA,
    optionB: model.optionB,
    optionC: model.optionC,
    optionD: model.optionD,
    correctOption: model.correctOption,
    durationSeconds: includeDuration
        ? model.durationSeconds
        : FinalExamConstants.questionSeconds,
  );

  final TextEditingController questionController;
  final TextEditingController optionAController;
  final TextEditingController optionBController;
  final TextEditingController optionCController;
  final TextEditingController optionDController;
  final TextEditingController durationController;
  String correctOption;

  bool get isBlank =>
      questionController.text.trim().isEmpty &&
      optionAController.text.trim().isEmpty &&
      optionBController.text.trim().isEmpty &&
      optionCController.text.trim().isEmpty &&
      optionDController.text.trim().isEmpty;

  Map<String, dynamic> toJson({
    required int orderIndex,
    required bool includeDuration,
  }) {
    final payload = {
      'question_text': questionController.text.trim(),
      'option_a': optionAController.text.trim(),
      'option_b': optionBController.text.trim(),
      'option_c': optionCController.text.trim(),
      'option_d': optionDController.text.trim(),
      'correct_option': correctOption,
      'order_index': orderIndex,
    };
    if (includeDuration) {
      payload['duration_seconds'] = int.parse(durationController.text.trim());
    }
    return payload;
  }

  void dispose() {
    questionController.dispose();
    optionAController.dispose();
    optionBController.dispose();
    optionCController.dispose();
    optionDController.dispose();
    durationController.dispose();
  }
}

class QuizEditor extends StatefulWidget {
  const QuizEditor({
    super.key,
    required this.quiz,
    this.initialDraft,
    this.isFinalQuiz = false,
  });

  final AdminQuizModel quiz;
  final QuizFormResult? initialDraft;
  final bool isFinalQuiz;

  @override
  QuizEditorState createState() => QuizEditorState();
}

class QuizEditorState extends State<QuizEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _scoreController;
  late final List<QuizQuestionDraft> _questions;

  @override
  void initState() {
    super.initState();
    _scoreController = TextEditingController(
      text:
          '${widget.initialDraft?.minPassScore ?? (widget.quiz.minPassScore == 0 ? 80 : widget.quiz.minPassScore)}',
    );
    if (widget.initialDraft != null) {
      _questions = widget.initialDraft!.questions
          .map(
            (q) => QuizQuestionDraft(
              question: q['question_text']?.toString() ?? '',
              optionA: q['option_a']?.toString() ?? '',
              optionB: q['option_b']?.toString() ?? '',
              optionC: q['option_c']?.toString() ?? '',
              optionD: q['option_d']?.toString() ?? '',
              correctOption: q['correct_option']?.toString() ?? 'A',
              durationSeconds:
                  int.tryParse('${q['duration_seconds']}') ??
                  FinalExamConstants.questionSeconds,
            ),
          )
          .toList();
    } else {
      _questions = widget.quiz.questions.isEmpty
          ? [QuizQuestionDraft()]
          : widget.quiz.questions
                .map(
                  (q) => QuizQuestionDraft.fromModel(
                    q,
                    includeDuration: widget.isFinalQuiz,
                  ),
                )
                .toList();
    }
    if (_questions.isEmpty || !_questions.last.isBlank) {
      _questions.add(QuizQuestionDraft());
    }
  }

  @override
  void dispose() {
    _scoreController.dispose();
    for (final question in _questions) {
      question.dispose();
    }
    super.dispose();
  }

  QuizFormResult? buildResult() {
    final form = _formKey.currentState;
    if (form == null) return null;
    if (!form.validate()) return null;

    final completed = _questions.where((q) => !q.isBlank).toList();
    if (completed.isEmpty) return null;

    for (final question in completed) {
      if (widget.isFinalQuiz) {
        final parsed = int.tryParse(question.durationController.text.trim());
        if (parsed == null ||
            parsed < FinalExamConstants.questionSecondsMin ||
            parsed > FinalExamConstants.questionSecondsMax) {
          return null;
        }
      }
    }

    return QuizFormResult(
      minPassScore: int.parse(_scoreController.text),
      questions: [
        for (var i = 0; i < completed.length; i++)
          completed[i].toJson(
            orderIndex: i + 1,
            includeDuration: widget.isFinalQuiz,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _scoreController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: tr('admin.courses_min_score')),
          validator: (v) {
            final parsed = int.tryParse(v ?? '');
            if (parsed == null || parsed < 0 || parsed > 100) {
              return tr('admin.courses_invalid_number');
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        for (var index = 0; index < _questions.length; index++)
          _QuestionCard(
            index: index,
            draft: _questions[index],
            canRemove: _questions.length > 1,
            showDuration: widget.isFinalQuiz,
            onRemove: () => setState(() {
              _questions.removeAt(index).dispose();
              if (_questions.isEmpty) _questions.add(QuizQuestionDraft());
            }),
          ),
        TextButton.icon(
          onPressed: () => setState(() => _questions.add(QuizQuestionDraft())),
          icon: const Icon(Icons.add),
          label: Text(tr('admin.courses_add_question')),
        ),
      ],
    ),
  );
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.index,
    required this.draft,
    required this.canRemove,
    required this.showDuration,
    required this.onRemove,
  });

  final int index;
  final QuizQuestionDraft draft;
  final bool canRemove;
  final bool showDuration;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(
                    'admin.courses_question_number',
                    namedArgs: {'number': '${index + 1}'},
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(
                onPressed: canRemove ? onRemove : null,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          TextFormField(
            controller: draft.questionController,
            decoration: InputDecoration(
              labelText: tr('admin.courses_question_text'),
            ),
            validator: (v) => draft.isBlank
                ? null
                : ((v ?? '').trim().isEmpty
                      ? tr('admin.courses_required')
                      : null),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: draft.optionAController,
            decoration: const InputDecoration(labelText: 'A'),
          ),
          TextFormField(
            controller: draft.optionBController,
            decoration: const InputDecoration(labelText: 'B'),
          ),
          TextFormField(
            controller: draft.optionCController,
            decoration: const InputDecoration(labelText: 'C'),
          ),
          TextFormField(
            controller: draft.optionDController,
            decoration: const InputDecoration(labelText: 'D'),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: draft.correctOption,
            decoration: InputDecoration(
              labelText: tr('admin.courses_correct_option'),
            ),
            items: const [
              DropdownMenuItem(value: 'A', child: Text('A')),
              DropdownMenuItem(value: 'B', child: Text('B')),
              DropdownMenuItem(value: 'C', child: Text('C')),
              DropdownMenuItem(value: 'D', child: Text('D')),
            ],
            onChanged: (v) {
              if (v != null) draft.correctOption = v;
            },
          ),
          if (showDuration) ...[
            const SizedBox(height: 8),
            TextFormField(
              controller: draft.durationController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('admin.courses_question_duration'),
              ),
              validator: (v) {
                if (draft.isBlank) return null;
                final parsed = int.tryParse(v ?? '');
                if (parsed == null ||
                    parsed < FinalExamConstants.questionSecondsMin ||
                    parsed > FinalExamConstants.questionSecondsMax) {
                  return tr(
                    'admin.courses_question_duration_invalid',
                    namedArgs: {
                      'min': '${FinalExamConstants.questionSecondsMin}',
                      'max': '${FinalExamConstants.questionSecondsMax}',
                    },
                  );
                }
                return null;
              },
            ),
          ],
        ],
      ),
    ),
  );
}
