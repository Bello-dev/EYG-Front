import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/chat/model/message_model.dart';

void main() {
  group('MessageModel', () {
    final testJson = {
      'id': 'msg_1',
      'conversationId': 'conv_1',
      'senderId': 'user_1',
      'content': 'Hello there!',
      'type': 'text',
      'status': 'sent',
      'createdAt': '2024-06-15T14:00:00.000Z',
      'readAt': '2024-06-15T14:05:00.000Z',
    };

    test('fromJson creates valid MessageModel', () {
      final message = MessageModel.fromJson(testJson);

      expect(message.id, 'msg_1');
      expect(message.conversationId, 'conv_1');
      expect(message.senderId, 'user_1');
      expect(message.content, 'Hello there!');
      expect(message.type, MessageType.text);
      expect(message.status, MessageStatus.sent);
      expect(message.readAt, isNotNull);
    });

    test('toJson produces valid map', () {
      final message = MessageModel.fromJson(testJson);
      final json = message.toJson();

      expect(json['id'], 'msg_1');
      expect(json['content'], 'Hello there!');
      expect(json['type'], 'text');
    });

    test('isRead returns true when readAt is set', () {
      final message = MessageModel.fromJson(testJson);
      expect(message.isRead, isTrue);
    });

    test('isRead returns false when readAt is null', () {
      final json = Map<String, dynamic>.from(testJson);
      json.remove('readAt');
      final message = MessageModel.fromJson(json);
      expect(message.isRead, isFalse);
    });

    test('fromJson handles missing optional fields', () {
      final minimalJson = {
        'id': 'msg_2',
        'conversationId': 'conv_1',
        'senderId': 'user_1',
        'content': 'Test',
        'createdAt': '2024-06-15T14:00:00.000Z',
      };

      final message = MessageModel.fromJson(minimalJson);

      expect(message.type, MessageType.text);
      expect(message.status, MessageStatus.sent);
      expect(message.readAt, isNull);
    });
  });

  group('ConversationModel', () {
    test('fromJson creates valid ConversationModel', () {
      final json = {
        'id': 'conv_1',
        'participantIds': ['user_1', 'user_2'],
        'unreadCount': 3,
        'createdAt': '2024-01-01T00:00:00.000Z',
        'updatedAt': '2024-06-15T14:00:00.000Z',
      };

      final conversation = ConversationModel.fromJson(json);

      expect(conversation.id, 'conv_1');
      expect(conversation.participantIds, hasLength(2));
      expect(conversation.unreadCount, 3);
      expect(conversation.lastMessage, isNull);
    });

    test('fromJson with lastMessage', () {
      final json = {
        'id': 'conv_1',
        'participantIds': ['user_1', 'user_2'],
        'lastMessage': {
          'id': 'msg_1',
          'conversationId': 'conv_1',
          'senderId': 'user_1',
          'content': 'Hey!',
          'createdAt': '2024-06-15T14:00:00.000Z',
        },
        'unreadCount': 1,
        'createdAt': '2024-01-01T00:00:00.000Z',
        'updatedAt': '2024-06-15T14:00:00.000Z',
      };

      final conversation = ConversationModel.fromJson(json);
      expect(conversation.lastMessage, isNotNull);
      expect(conversation.lastMessage!.content, 'Hey!');
    });
  });

  group('MessageType', () {
    test('fromString returns correct type', () {
      expect(MessageType.fromString('text'), MessageType.text);
      expect(MessageType.fromString('image'), MessageType.image);
      expect(MessageType.fromString('file'), MessageType.file);
      expect(MessageType.fromString('system'), MessageType.system);
    });

    test('fromString returns text for unknown', () {
      expect(MessageType.fromString('unknown'), MessageType.text);
    });
  });

  group('MessageStatus', () {
    test('fromString returns correct status', () {
      expect(MessageStatus.fromString('sending'), MessageStatus.sending);
      expect(MessageStatus.fromString('sent'), MessageStatus.sent);
      expect(MessageStatus.fromString('delivered'), MessageStatus.delivered);
      expect(MessageStatus.fromString('read'), MessageStatus.read);
      expect(MessageStatus.fromString('failed'), MessageStatus.failed);
    });

    test('fromString returns sent for unknown', () {
      expect(MessageStatus.fromString('unknown'), MessageStatus.sent);
    });
  });
}
