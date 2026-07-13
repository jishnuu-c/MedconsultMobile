import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';

class ChatMessageState {
  final bool isLoading;
  final String? errorMessage;
  final List<dynamic> messages;
  final bool isConnected;

  ChatMessageState({
    this.isLoading = false,
    this.errorMessage,
    this.messages = const [],
    this.isConnected = false,
  });

  ChatMessageState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<dynamic>? messages,
    bool? isConnected,
  }) {
    return ChatMessageState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      messages: messages ?? this.messages,
      isConnected: isConnected ?? this.isConnected,
    );
  }
}

class ChatNotifier extends StateNotifier<ChatMessageState> {
  final Ref _ref;
  void Function()? _unsubscribeCallback;

  ChatNotifier(this._ref) : super(ChatMessageState());

  void initWebSocket(String token, String consultationId) {
    final wsService = _ref.read(webSocketServiceProvider);
    
    wsService.connect(token, onConnected: () {
      state = state.copyWith(isConnected: true);
      
      _unsubscribeCallback = wsService.subscribeToConsultation(consultationId, (msg) {
        // Append message to list
        final list = List<dynamic>.from(state.messages)..add(msg);
        state = state.copyWith(messages: list);
      });
    });
  }

  Future<void> fetchMessages(String consultationId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final response = await _ref.read(webSocketServiceProvider).getMessages(consultationId);
      state = state.copyWith(isLoading: false, messages: response.data as List<dynamic>? ?? []);
      // Mark consultation as read
      await _ref.read(webSocketServiceProvider).markConsultationAsRead(consultationId);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void sendMessage(String consultationId, String content, {String? fileUrl, String? fileName, String type = 'TEXT'}) {
    final payload = {
      'consultationId': consultationId,
      'content': content,
      'messageType': type,
      if (fileUrl != null) 'fileUrl': fileUrl,
      if (fileName != null) 'fileName': fileName,
    };
    _ref.read(webSocketServiceProvider).sendMessage(payload);
  }

  Future<void> sendFileMessage(String consultationId, String filePath) async {
    try {
      // Upload file first
      final response = await _ref.read(webSocketServiceProvider).uploadConsultationFile(filePath, consultationId);
      final fileData = response.data as Map<String, dynamic>;
      
      // Publish STOMP message
      sendMessage(
        consultationId,
        fileData['fileName'] as String? ?? filePath.split('/').last,
        fileUrl: fileData['fileUrl'] as String?,
        fileName: fileData['fileName'] as String?,
        type: 'FILE',
      );
    } catch (e) {
      state = state.copyWith(errorMessage: 'Failed to send file: $e');
    }
  }

  void markMessageAsRead(String messageId) {
    try {
      _ref.read(webSocketServiceProvider).markMessageRead(messageId);
    } catch (_) {}
  }

  @override
  void dispose() {
    if (_unsubscribeCallback != null) {
      _unsubscribeCallback!();
    }
    _ref.read(webSocketServiceProvider).disconnect();
    super.dispose();
  }
}

// Auto-dispose so it automatically disconnects when navigating away from chat
final chatProvider = StateNotifierProvider.autoDispose<ChatNotifier, ChatMessageState>((ref) {
  return ChatNotifier(ref);
});
