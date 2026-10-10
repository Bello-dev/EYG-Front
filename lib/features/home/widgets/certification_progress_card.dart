import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:omundu/core/layout/responsive.dart';
import 'package:omundu/core/platform/ios_webkit.dart';
import 'package:omundu/core/theme/app_colors.dart';
import 'package:omundu/core/widgets/local_cached_image.dart';
import 'package:omundu/features/home/models/certification_progress.dart';

/// Displays the user's current certification progress.
class CertificationProgressCard extends StatelessWidget {
  const CertificationProgressCard({
    super.key,
    required this.progress,
    this.onResumeTap,
  });

  final CertificationProgress progress;
  final VoidCallback? onResumeTap;

  @override
  Widget build(BuildContext context) {
    final imageHeight = context.responsiveValue(
      compact: context.screenWidth < 380 ? 140.0 : 160.0,
      medium: 190.0,
      expanded: 210.0,
    );
    final stackActions = context.screenWidth < 420;
    final lite = isIosWebKitBrowser;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.symmetric(
          horizontal: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              if (lite)
                Container(
                  height: 72,
                  width: double.infinity,
                  color: AppColors.primary,
                )
              else
                LocalCachedImage(
                  url: progress.imageUrl,
                  cacheKey: 'home-certification-${progress.id}',
                  height: imageHeight,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  fallback: Container(
                    height: imageHeight,
                    color: Colors.grey.shade200,
                    child: const Icon(
                      Icons.image,
                      size: 48,
                      color: Colors.grey,
                    ),
                  ),
                ),
              Positioned(
                left: 16,
                bottom: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tr(progress.badgeText),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.pageHorizontalPadding,
              vertical: context.responsiveValue(compact: 18.0, medium: 22.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: stackActions
                          ? double.infinity
                          : (context.screenWidth * 0.58).clamp(180.0, 520.0),
                      child: Text(
                        progress.title.contains('.')
                            ? tr(progress.title)
                            : progress.title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    Text(
                      '${progress.progressPercentage}%',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress.progressPercentage / 100,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'home.module_info',
                    namedArgs: {
                      'current': progress.currentModule.toString(),
                      'total': progress.totalModules.toString(),
                    },
                  ),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.blueGrey),
                ),
                const SizedBox(height: 20),
                if (stackActions)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time,
                            size: 18,
                            color: Colors.blueGrey,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              tr(
                                'home.time_left',
                                namedArgs: {
                                  'minutes': progress.minutesRemaining
                                      .toString(),
                                },
                              ),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: Colors.blueGrey),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: onResumeTap,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          tr(
                            'home.resume_module',
                            namedArgs: {
                              'module': progress.currentModule.toString(),
                            },
                          ),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(
                              Icons.access_time,
                              size: 18,
                              color: Colors.blueGrey,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                tr(
                                  'home.time_left',
                                  namedArgs: {
                                    'minutes': progress.minutesRemaining
                                        .toString(),
                                  },
                                ),
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: Colors.blueGrey),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 180,
                        child: ElevatedButton(
                          onPressed: onResumeTap,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            tr(
                              'home.resume_module',
                              namedArgs: {
                                'module': progress.currentModule.toString(),
                              },
                            ),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
