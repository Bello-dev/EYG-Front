import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/reporting_provider.dart';

/// Submit Report View — form for weekly mentoring report
class SubmitReportView extends ConsumerStatefulWidget {
  const SubmitReportView({super.key});

  @override
  ConsumerState<SubmitReportView> createState() => _SubmitReportViewState();
}

class _SubmitReportViewState extends ConsumerState<SubmitReportView> {
  final _formKey = GlobalKey<FormState>();
  int _sessionsCount = 0;
  final _summaryCtrl = TextEditingController();
  final _challengesCtrl = TextEditingController();
  final _highlightsCtrl = TextEditingController();

  @override
  void dispose() {
    _summaryCtrl.dispose();
    _challengesCtrl.dispose();
    _highlightsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(reportingProvider.notifier).submitReport(
          sessionsCount: _sessionsCount,
          summary: _summaryCtrl.text.trim().isNotEmpty
              ? _summaryCtrl.text.trim()
              : null,
          challenges: _challengesCtrl.text.trim().isNotEmpty
              ? _challengesCtrl.text.trim()
              : null,
          highlights: _highlightsCtrl.text.trim().isNotEmpty
              ? _highlightsCtrl.text.trim()
              : null,
        );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report submitted successfully!'),
          backgroundColor: AppColors.impact,
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reportingProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Submit Weekly Report'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sessions count
              const Text(
                'Sessions Conducted',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton.filled(
                    onPressed:
                        _sessionsCount > 0 ? () => setState(() => _sessionsCount--) : null,
                    icon: const Icon(Icons.remove),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    '$_sessionsCount',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 16),
                  IconButton.filled(
                    onPressed: () => setState(() => _sessionsCount++),
                    icon: const Icon(Icons.add),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              _buildTextArea('Summary', _summaryCtrl, 'Brief summary of the week...'),
              const SizedBox(height: 16),
              _buildTextArea('Challenges', _challengesCtrl, 'Any challenges faced...'),
              const SizedBox(height: 16),
              _buildTextArea('Highlights', _highlightsCtrl, 'Key achievements or wins...'),

              const SizedBox(height: 32),

              if (state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    state.errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: state.isLoading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: state.isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Submit Report',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextArea(
    String label,
    TextEditingController controller,
    String hint,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
        ),
      ],
    );
  }
}
