import 'package:flutter/foundation.dart';
import '../model/message_model.dart';

/// Chat ViewModel
class ChatViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;
  List<ConversationModel> _conversations = [];
  List<MessageModel> _messages = [];
  ConversationModel? _activeConversation;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<ConversationModel> get conversations => _conversations;
  List<MessageModel> get messages => _messages;
  ConversationModel? get activeConversation => _activeConversation;
  int get totalUnreadCount => _conversations.fold(0, (sum, c) => sum + c.unreadCount);

  Future<void> loadConversations() async {
    _isLoading = true;
    notifyListeners();
    try {
      await Future.delayed(const Duration(seconds: 1));
      _conversations = [];
    } catch (e) {
      _errorMessage = 'Failed to load conversations';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadMessages(String conversationId) async {
    _isLoading = true;
    notifyListeners();
    try {
      await Future.delayed(const Duration(seconds: 1));
      _messages = [];
    } catch (e) {
      _errorMessage = 'Failed to load messages';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> sendMessage(String content) async {
    try {
      // TODO: Send via repository
      await Future.delayed(const Duration(milliseconds: 300));
      return true;
    } catch (e) {
      _errorMessage = 'Failed to send message';
      notifyListeners();
      return false;
    }
  }

  void setActiveConversation(ConversationModel conversation) {
    _activeConversation = conversation;
    notifyListeners();
  }

  void clearActiveConversation() {
    _activeConversation = null;
    _messages = [];
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
