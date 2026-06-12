import 'package:mentor_her/features/home/models/certification_progress.dart';
import 'package:mentor_her/features/home/models/info_item.dart';
import 'package:mentor_her/features/home/models/locked_feature.dart';

/// Static editorial content for the home screen.
/// Dynamic course/progress data is loaded from backend providers.

class StaticHomeData {
  /// Fallback certification progress content.
  static const CertificationProgress
  certificationProgress = CertificationProgress(
    id: 'cert_001',
    title: 'home.cert_title',
    imageUrl:
        'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?w=800',
    badgeText: 'home.cert_badge',
    progressPercentage: 40,
    currentModule: 2,
    totalModules: 5,
    minutesRemaining: 15,
    moduleId: 'module_002',
  );

  /// Feature gates displayed until the user unlocks field-work capabilities.
  static const List<LockedFeature> lockedFeatures = [
    LockedFeature(
      id: 'feature_001',
      title: 'home.locked_impact_title',
      description: 'home.locked_impact_desc',
      iconName: 'lock',
      unlockCondition: 'home.locked_impact_condition',
    ),
    LockedFeature(
      id: 'feature_002',
      title: 'home.locked_analytics_title',
      description: 'home.locked_analytics_desc',
      iconName: 'analytics',
      unlockCondition: 'home.locked_analytics_condition',
    ),
  ];

  /// Static guidance cards shown on the home dashboard.
  static const List<InfoItem> infoItems = [
    InfoItem(
      id: 'info_001',
      title: 'home.info_cert_title',
      content: 'home.info_cert_content',
      iconName: 'verified',
    ),
    InfoItem(
      id: 'info_002',
      title: 'home.info_tip_title',
      content: 'home.info_tip_content',
      iconName: 'lightbulb',
    ),
  ];
}
