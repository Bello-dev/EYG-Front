import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/training_models.dart';
import '../providers/training_provider.dart';

/// Training Center View
///
/// Displays the user's current course progress, module filters,
/// and a list of all learning modules.
/// Reads state from [trainingProvider] using Riverpod.
class TrainingCenterView extends ConsumerStatefulWidget {
  const TrainingCenterView({super.key});

  @override
  ConsumerState<TrainingCenterView> createState() => _TrainingCenterViewState();
}

class _TrainingCenterViewState extends ConsumerState<TrainingCenterView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(trainingProvider.notifier).loadTrainingData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Bar ──────────────────────────────────────────────
            const _TrainingHeader(),

            const SizedBox(height: 20),

            // ── Body ─────────────────────────────────────────────────
            Expanded(
              child: state.isLoading && state.state == TrainingState.loading
                  ? const Center(child: CircularProgressIndicator())
                  : state.state == TrainingState.error
                      ? _ErrorBody(
                          message: state.errorMessage ?? 'Something went wrong',
                          onRetry: () =>
                              ref.read(trainingProvider.notifier).loadTrainingData(),
                        )
                      : _TrainingBody(state: state, ref: ref),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Top Bar ──────────────────────────────────────────────────────────────────

class _TrainingHeader extends StatelessWidget {
  const _TrainingHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.volunteer_activism,
                    color: Color(0xFF2CB5EA),
                    size: 22,
                  ),
                  const SizedBox(width: 6),
                  RichText(
                    text: const TextSpan(
                      children: [
                        TextSpan(
                          text: 'Mentor',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        TextSpan(
                          text: 'Her',
                          style: TextStyle(
                            color: Color(0xFF2CB5EA),
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const Text(
                'Training Center',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Notification bell
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.notifications_outlined,
              color: Colors.black87,
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          // Avatar
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0xFF2CB5EA),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text(
                'S',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Scrollable Body ──────────────────────────────────────────────────────────

class _TrainingBody extends ConsumerWidget {
  const _TrainingBody({required this.state, required this.ref});

  final TrainingUIState state;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Current Course Card ────────────────────────────────────
          if (state.hasCurrentCourse)
            _CurrentCourseCard(
              course: state.currentCourse!,
              onResume: () =>
                  ref.read(trainingProvider.notifier).resumeCurrentCourse(),
            ),

          const SizedBox(height: 20),

          // ── Filter Chips ───────────────────────────────────────────
          _FilterChipBar(
            filters: state.filters,
            selectedFilter: state.selectedFilter,
            onFilterSelected: (filter) =>
                ref.read(trainingProvider.notifier).setFilter(filter),
          ),

          const SizedBox(height: 20),

          // ── Your Modules heading ───────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Your Modules',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              GestureDetector(
                onTap: () {
                  // TODO: Navigate to full module list
                  debugPrint('VIEW ALL tapped');
                },
                child: const Text(
                  'VIEW ALL',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2CB5EA),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Module List ────────────────────────────────────────────
          ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemCount: state.filteredModules.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, index) {
              final module = state.filteredModules[index];
              return _ModuleCard(
                module: module,
                onTap: () =>
                    ref.read(trainingProvider.notifier).openModule(module),
              );
            },
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ── Error Body ───────────────────────────────────────────────────────────────

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2CB5EA),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Filter Chip Bar ──────────────────────────────────────────────────────────

class _FilterChipBar extends StatelessWidget {
  const _FilterChipBar({
    required this.filters,
    required this.selectedFilter,
    required this.onFilterSelected,
  });

  final List<ModuleFilter> filters;
  final ModuleFilter selectedFilter;
  final ValueChanged<ModuleFilter> onFilterSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final filter = filters[index];
          final selected = filter == selectedFilter;
          return GestureDetector(
            onTap: () => onFilterSelected(filter),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: selected ? Colors.black : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected ? Colors.black : Colors.grey.shade300,
                ),
              ),
              child: Text(
                filter.label,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Current Course Card ──────────────────────────────────────────────────────

class _CurrentCourseCard extends StatelessWidget {
  const _CurrentCourseCard({
    required this.course,
    required this.onResume,
  });

  final CurrentCourse course;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // IN PROGRESS badge
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF7C3AED),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'IN PROGRESS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF7C3AED),
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              _CircularProgressWidget(progress: course.progress),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            course.title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            course.lessonTitle,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onResume,
                  icon: const Icon(Icons.play_circle_outline,
                      color: Colors.white, size: 20),
                  label: const Text('Resume Lesson'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2CB5EA),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: const Icon(
                  Icons.cloud_upload_outlined,
                  color: Color(0xFF2CB5EA),
                  size: 22,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Circular Progress Widget ─────────────────────────────────────────────────

class _CircularProgressWidget extends StatelessWidget {
  const _CircularProgressWidget({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 4,
              backgroundColor: Colors.grey.shade200,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFF7C3AED)),
              strokeCap: StrokeCap.round,
            ),
          ),
          Text(
            '${(progress * 100).toInt()}%',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Module Card ──────────────────────────────────────────────────────────────

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.module, required this.onTap});

  final TrainingModule module;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isLocked = module.status == ModuleStatus.locked;
    final isInProgress = module.status == ModuleStatus.inProgress;

    return GestureDetector(
      onTap: isLocked ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isInProgress
              ? Border.all(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
                  width: 1.5,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon box
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: module.iconBgColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(module.icon, color: module.iconColor, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Text(
                              module.title,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: isLocked
                                    ? Colors.grey.shade400
                                    : Colors.black,
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (!isLocked)
                              Icon(
                                module.isDownloaded
                                    ? Icons.cloud_done_outlined
                                    : Icons.cloud_off_outlined,
                                size: 16,
                                color: Colors.grey.shade400,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    module.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: isLocked
                          ? Colors.grey.shade400
                          : Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _ModuleStatusWidget(module: module),
                ],
              ),
            ),
            if (module.status == ModuleStatus.completed ||
                module.status == ModuleStatus.notStarted)
              Icon(
                Icons.chevron_right,
                color: Colors.grey.shade400,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

// ── Module Status Badge ──────────────────────────────────────────────────────

class _ModuleStatusWidget extends StatelessWidget {
  const _ModuleStatusWidget({required this.module});

  final TrainingModule module;

  @override
  Widget build(BuildContext context) {
    switch (module.status) {
      case ModuleStatus.completed:
        return const Row(
          children: [
            Icon(Icons.check_circle_outline,
                color: Color(0xFF27AE60), size: 15),
            SizedBox(width: 4),
            Text(
              'COMPLETED',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF27AE60),
                letterSpacing: 0.5,
              ),
            ),
          ],
        );

      case ModuleStatus.inProgress:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  module.lessonProgressText,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF7C3AED),
                  ),
                ),
                Text(
                  module.progressText,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF7C3AED),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: module.progress ?? 0,
                backgroundColor: Colors.grey.shade200,
                valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF7C3AED)),
                minHeight: 6,
              ),
            ),
          ],
        );

      case ModuleStatus.notStarted:
        return Text(
          'NOT STARTED',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.grey.shade400,
            letterSpacing: 0.5,
          ),
        );

      case ModuleStatus.locked:
        return const SizedBox.shrink();
    }
  }
}
