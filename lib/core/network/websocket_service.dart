import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';
import 'api_client.dart';

class WebSocketService {
  StompClient? _stompClient;
  final ApiClient _apiClient;

  // IMPORTANT: must point to the SAME host as ApiClient.baseUrl, or the
  // socket will never connect on a real device / emulator even when REST
  // calls work fine (previously this was hardcoded to 'localhost', which
  // means "the phone itself", not your backend machine).
  static String get wsUrl =>
      '${ApiClient.baseUrl.replaceFirst('http', 'ws')}/ws/websocket';

  WebSocketService(this._apiClient);

  void connect(String token, {void Function()? onConnected}) {
    _stompClient = StompClient(
      config: StompConfig(
        url: wsUrl,
        reconnectDelay: const Duration(seconds: 5),
        stompConnectHeaders: {'Authorization': 'Bearer $token'},
        webSocketConnectHeaders: {'Authorization': 'Bearer $token'},
        onConnect: (frame) {
          if (onConnected != null) {
            onConnected();
          }
        },
        onWebSocketError: (error) {
          print('WebSocket connect error: $error');
        },
        onStompError: (frame) {
          print('STOMP broker error: ${frame.body}');
        },
      ),
    );

    _stompClient?.activate();
  }

  // Consultation Chat
  void Function() subscribeToConsultation(
    String consultationId,
    void Function(Map<String, dynamic>) callback,
  ) {
    if (_stompClient == null) return () {};
    return _stompClient!.subscribe(
      destination: '/topic/chat/$consultationId',
      callback: (frame) {
        if (frame.body != null) {
          callback(jsonDecode(frame.body!) as Map<String, dynamic>);
        }
      },
    );
  }

  void sendMessage(Map<String, dynamic> message) {
    if (_stompClient == null || !_stompClient!.connected) {
      print('WebSocket is not connected');
      return;
    }
    _stompClient!.send(
      destination: '/app/chat.send',
      body: jsonEncode(message),
    );
  }

  // Case Room Discussion
  void Function() subscribeToCaseRoom(
    String caseRoomId,
    void Function(Map<String, dynamic>) callback,
  ) {
    if (_stompClient == null) return () {};
    return _stompClient!.subscribe(
      destination: '/topic/case-room/$caseRoomId',
      callback: (frame) {
        if (frame.body != null) {
          callback(jsonDecode(frame.body!) as Map<String, dynamic>);
        }
      },
    );
  }

  void sendCaseMessage(Map<String, dynamic> message) {
    if (_stompClient == null || !_stompClient!.connected) {
      print('WebSocket is not connected');
      return;
    }
    _stompClient!.send(
      destination: '/app/case-chat.send',
      body: jsonEncode(message),
    );
  }

  void disconnect() {
    _stompClient?.deactivate();
    _stompClient = null;
  }

  bool get isConnected => _stompClient?.connected ?? false;

  // HTTP endpoints linked to real-time chat/cases
  Future<Response> getMessages(String consultationId) async {
    return await _apiClient.get('/api/chat/$consultationId/messages');
  }

  Future<Response> getCaseRoomMessages(String caseRoomId) async {
    return await _apiClient.get(
      '/api/consultation/case/$caseRoomId/load-messages',
    );
  }

  Future<Response> createRoom(Map<String, dynamic> data) async {
    return await _apiClient.post('/api/consultation/create', data: data);
  }

  Future<Response> markConsultationAsRead(String consultationId) async {
    return await _apiClient.post('/api/chat/$consultationId/read', data: {});
  }

  Future<Response> markMessageRead(String messageId) async {
    return await _apiClient.post('/api/chat/message/$messageId/read', data: {});
  }

  Future<Response> uploadConsultationFile(
    String filePath,
    String consultationId,
  ) async {
    final fileName = filePath.split('/').last;
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
      'consultationId': consultationId,
    });
    return await _apiClient.post('/api/chat/upload', data: formData);
  }

  Future<Response> uploadCaseFile(String filePath, String caseRoomId) async {
    final fileName = filePath.split('/').last;
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
      'caseId': caseRoomId,
    });
    return await _apiClient.post('/api/chat/case/upload', data: formData);
  }

  Future<Response> getCaseFiles(String caseRoomId) async {
    return await _apiClient.get('/api/consultation/caseroom/files/$caseRoomId');
  }
}
