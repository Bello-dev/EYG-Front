/// Notification Model
class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    this.type = NotificationType.general,
    this.actionUrl,
    this.data,
    this.isRead = false,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      NotificationModel(
        id: json['id'].toString(),
        title: (json['title'] ?? '').toString(),
        body: (json['body'] ?? '').toString(),
        type: NotificationType.fromString(json['type'] as String? ?? 'general'),
        actionUrl:
            json['actionUrl'] as String? ??
            json['action_url'] as String? ??
            json['reference_id']?.toString(),
        data: json['data'] as Map<String, dynamic>?,
        isRead: json['isRead'] as bool? ?? json['is_read'] as bool? ?? false,
        createdAt: _readDate(json['createdAt'] ?? json['created_at']),
      );
  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final String? actionUrl;
  final Map<String, dynamic>? data;
  final bool isRead;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'type': type.value,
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
  system('system');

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
