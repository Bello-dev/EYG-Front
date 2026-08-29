/// Notification Model
class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    this.type = NotificationType.general,
    this.backendType = 'SYSTEM',
    this.referenceId,
    this.actionUrl,
    this.data,
    this.isRead = false,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] ?? 'SYSTEM').toString();
    return NotificationModel(
      id: json['id'].toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      type: NotificationType.fromString(rawType),
      backendType: rawType,
      referenceId: (json['reference_id'] ?? json['referenceId'])?.toString(),
      actionUrl:
          json['actionUrl'] as String? ??
          json['action_url'] as String? ??
          (json['reference_id'] ?? json['referenceId'])?.toString(),
      data: json['data'] as Map<String, dynamic>?,
      isRead: json['isRead'] as bool? ?? json['is_read'] as bool? ?? false,
      createdAt: _readDate(json['createdAt'] ?? json['created_at']),
    );
  }
  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final String backendType;
  final String? referenceId;
  final String? actionUrl;
  final Map<String, dynamic>? data;
  final bool isRead;
  final DateTime createdAt;

  bool get hasTitle => title.trim().isNotEmpty;

  /// Shade and in-app list use the body when the payload has no title,
  /// so we do not repeat the app name already shown by Android.
  String get listTitle => hasTitle ? title : body;

  bool get hasListSubtitle => hasTitle && body.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'type': backendType,
    'referenceId': referenceId,
    'actionUrl': actionUrl,
    'data': data,
    'isRead': isRead,
    'createdAt': createdAt.toIso8601String(),
  };

  NotificationModel copyWith({bool? isRead}) => NotificationModel(
    id: id,
    title: title,
    body: body,
    type: type,
    backendType: backendType,
    referenceId: referenceId,
    actionUrl: actionUrl,
    data: data,
    isRead: isRead ?? this.isRead,
    createdAt: createdAt,
  );
}

enum NotificationType {
  general('general'),
  session('session'),
  message('message'),
  goal('goal'),
  reminder('reminder'),
  system('system'),
  progress('progress'),
  quote('quote'),
  alert('alert'),
  community('community');

  const NotificationType(this.value);

  final String value;

  static NotificationType fromString(String value) {
    final normalized = value.toLowerCase();
    if (normalized == 'certification') {
      return NotificationType.goal;
    }
    if (normalized.startsWith('report_')) {
      return NotificationType.session;
    }
    switch (normalized) {
      case 'course_started':
      case 'module_completed':
      case 'quiz_passed':
      case 'quiz_failed':
      case 'course_completed':
        return NotificationType.progress;
      case 'course_reminder':
        return NotificationType.reminder;
      case 'new_quote':
        return NotificationType.quote;
      case 'risk_alert':
      case 'risk_resolved':
        return NotificationType.alert;
      case 'new_user':
      case 'claim_account':
      case 'mentee_added':
        return NotificationType.message;
      case 'shop_purchase':
        return NotificationType.community;
      case 'event_registration':
        return NotificationType.reminder;
    }
    return NotificationType.values.firstWhere(
      (type) => type.value == normalized,
      orElse: () => NotificationType.general,
    );
  }
}

DateTime _readDate(dynamic value) {
  final parsed = DateTime.tryParse(value?.toString() ?? '');
  return parsed ?? DateTime.now();
}
