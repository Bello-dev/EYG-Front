/// Message Model
///
/// Represents a chat message.
class MessageModel {
  const MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    this.type = MessageType.text,
    this.status = MessageStatus.sent,
    required this.createdAt,
    this.readAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) => MessageModel(
    id: json['id'] as String,
    conversationId: json['conversationId'] as String,
    senderId: json['senderId'] as String,
    content: json['content'] as String,
    type: MessageType.fromString(json['type'] as String? ?? 'text'),
    status: MessageStatus.fromString(json['status'] as String? ?? 'sent'),
    createdAt: DateTime.parse(json['createdAt'] as String),
    readAt: json['readAt'] != null
        ? DateTime.parse(json['readAt'] as String)
        : null,
  );
  final String id;
  final String conversationId;
  final String senderId;
  final String content;
  final MessageType type;
  final MessageStatus status;
  final DateTime createdAt;
  final DateTime? readAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'conversationId': conversationId,
    'senderId': senderId,
    'content': content,
    'type': type.value,
    'status': status.value,
    'createdAt': createdAt.toIso8601String(),
    'readAt': readAt?.toIso8601String(),
  };

  bool get isRead => readAt != null;
}

/// Conversation Model
class ConversationModel {
  const ConversationModel({
    required this.id,
    required this.participantIds,
    this.lastMessage,
    this.unreadCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) =>
      ConversationModel(
        id: json['id'] as String,
        participantIds: (json['participantIds'] as List<dynamic>)
            .map((e) => e as String)
            .toList(),
        lastMessage: json['lastMessage'] != null
            ? MessageModel.fromJson(json['lastMessage'] as Map<String, dynamic>)
            : null,
        unreadCount: json['unreadCount'] as int? ?? 0,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
  final String id;
  final List<String> participantIds;
  final MessageModel? lastMessage;
  final int unreadCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'participantIds': participantIds,
    'lastMessage': lastMessage?.toJson(),
    'unreadCount': unreadCount,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

enum MessageType {
  text('text'),
  image('image'),
  file('file'),
  system('system');

  const MessageType(this.value);

  final String value;

  static MessageType fromString(String value) => MessageType.values.firstWhere(
    (t) => t.value == value,
    orElse: () => MessageType.text,
  );
}

enum MessageStatus {
  sending('sending'),
  sent('sent'),
  delivered('delivered'),
  read('read'),
  failed('failed');

  const MessageStatus(this.value);

  final String value;

  static MessageStatus fromString(String value) => MessageStatus.values
      .firstWhere((s) => s.value == value, orElse: () => MessageStatus.sent);
}
