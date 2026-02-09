import 'package:flutter/material.dart';

/// Locked Feature Model
///
/// Represents a feature that is locked and requires certain conditions to unlock.
/// Backend-ready with JSON serialization.
class LockedFeature {
  final String id;
  final String title;
  final String description;
  final String iconName;
  final String unlockCondition;

  const LockedFeature({
    required this.id,
    required this.title,
    required this.description,
    required this.iconName,
    required this.unlockCondition,
  });

  /// Create from JSON (for API responses)
  factory LockedFeature.fromJson(Map<String, dynamic> json) {
    return LockedFeature(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      iconName: json['icon_name'] as String,
      unlockCondition: json['unlock_condition'] as String,
    );
  }

  /// Convert to JSON (for API requests)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'icon_name': iconName,
      'unlock_condition': unlockCondition,
    };
  }

  /// Get icon from icon name
  IconData get icon {
    switch (iconName) {
      case 'lock':
        return Icons.lock_outline;
      case 'person_search':
        return Icons.person_search_outlined;
      case 'analytics':
        return Icons.analytics_outlined;
      default:
        return Icons.lock_outline;
    }
  }
}
