import 'package:flutter/material.dart';

/// Info Item Model
///
/// Represents an informational card with a title, content, and icon.
/// Backend-ready with JSON serialization.
class InfoItem {
  final String id;
  final String title;
  final String content;
  final String iconName;

  const InfoItem({
    required this.id,
    required this.title,
    required this.content,
    required this.iconName,
  });

  /// Create from JSON (for API responses)
  factory InfoItem.fromJson(Map<String, dynamic> json) {
    return InfoItem(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      iconName: json['icon_name'] as String,
    );
  }

  /// Convert to JSON (for API requests)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'icon_name': iconName,
    };
  }

  /// Get icon from icon name
  IconData get icon {
    switch (iconName) {
      case 'lightbulb':
        return Icons.lightbulb_outline;
      case 'info':
        return Icons.info_outline;
      case 'verified':
        return Icons.verified_outlined;
      default:
        return Icons.info_outline;
    }
  }
}
