import 'package:mentor_her/features/home/models/certification_progress.dart';
import 'package:mentor_her/features/home/models/locked_feature.dart';
import 'package:mentor_her/features/home/models/info_item.dart';

/// Mock data for home screen development
/// This simulates API responses and will be replaced with actual API calls

class MockHomeData {
  /// Mock certification progress
  static const CertificationProgress
  certificationProgress = CertificationProgress(
    id: 'cert_001',
    title: 'Safeguarding Basics',
    imageUrl:
        'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?w=800',
    badgeText: 'CERTIFICATION IN PROGRESS',
    progressPercentage: 40,
    currentModule: 2,
    totalModules: 5,
    minutesRemaining: 15,
    moduleId: 'module_002',
  );

  /// Mock locked features
  static const List<LockedFeature> lockedFeatures = [
    LockedFeature(
      id: 'feature_001',
      title: 'Impact Reporting',
      description:
          'Complete your certification training to unlock reporting tools and view mentee data.',
      iconName: 'lock',
      unlockCondition: 'Complete certification training',
    ),
    LockedFeature(
      id: 'feature_002',
      title: 'Advanced Analytics',
      description:
          'Track your mentorship impact with detailed analytics and insights.',
      iconName: 'analytics',
      unlockCondition: 'Complete 3 mentorship sessions',
    ),
  ];

  /// Mock info items
  static const List<InfoItem> infoItems = [
    InfoItem(
      id: 'info_001',
      title: 'WHY CERTIFICATION MATTERS',
      content:
          '"Ensuring safety and quality mentorship creates a foundation of trust for every girl we serve."',
      iconName: 'verified',
    ),
    InfoItem(
      id: 'info_002',
      title: 'MENTORSHIP TIP',
      content:
          'Regular check-ins help build stronger relationships with your mentees.',
      iconName: 'lightbulb',
    ),
  ];
}
