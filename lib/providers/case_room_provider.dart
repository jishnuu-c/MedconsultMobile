import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';

class CaseRoomState {
  final bool isLoading;
  final String? errorMessage;
  final List<dynamic> cases;
  final List<dynamic> messages;
  final List<dynamic> files;
  final bool isConnected;

  CaseRoomState({
    this.isLoading = false,
    this.errorMessage,
    this.cases = const [],
    this.messages = const [],
    this.files = const [],
    this.isConnected = false,
  });

  CaseRoomState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<dynamic>? cases,
    List<dynamic>? messages,
    List<dynamic>? files,
    bool? isConnected,
  }) {
    return CaseRoomState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      cases: cases ?? this.cases,
      messages: messages ?? this.messages,
      files: files ?? this.files,
      isConnected: isConnected ?? this.isConnected,
    );
  }
}

class CaseRoomNotifier extends StateNotifier<CaseRoomState> {
  final Ref _ref;
  void Function()? _unsubscribeCallback;

  CaseRoomNotifier(this._ref) : super(CaseRoomState());

  Future<void> fetchCaseList() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _ref.read(caseRepositoryProvider).getCaseList();
      state = state.copyWith(isLoading: false, cases: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void initWebSocket(String token, String caseId) {
    final wsService = _ref.read(webSocketServiceProvider);

    wsService.connect(
      token,
      onConnected: () {
        state = state.copyWith(isConnected: true);

        _unsubscribeCallback = wsService.subscribeToCaseRoom(caseId, (msg) {
          final list = List<dynamic>.from(state.messages)..add(msg);
          state = state.copyWith(messages: list);
        });
      },
    );
  }

  Future<void> fetchMessagesAndFiles(String caseId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final messagesResponse = await _ref
          .read(webSocketServiceProvider)
          .getCaseRoomMessages(caseId);
      final filesResponse = await _ref
          .read(webSocketServiceProvider)
          .getCaseFiles(caseId);
      state = state.copyWith(
        isLoading: false,
        messages: messagesResponse.data as List<dynamic>? ?? [],
        files: filesResponse.data as List<dynamic>? ?? [],
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void sendMessage(
    String caseId,
    String content, {
    String? fileUrl,
    String? fileName,
    String type = 'TEXT',
  }) {
    final payload = {
      'caseId': caseId,
      'content': content,
      'messageType': type,
      if (fileUrl != null) 'fileUrl': fileUrl,
      if (fileName != null) 'fileName': fileName,
    };
    _ref.read(webSocketServiceProvider).sendCaseMessage(payload);
  }

  Future<void> sendFileMessage(String caseId, String filePath) async {
    try {
      final response = await _ref
          .read(webSocketServiceProvider)
          .uploadCaseFile(filePath, caseId);
      final fileData = response.data as Map<String, dynamic>;

      sendMessage(
        caseId,
        fileData['fileUrl'] as String? ?? '',
        fileUrl: fileData['fileUrl'] as String?,
        fileName: fileData['fileName'] as String?,
        type: 'FILE',
      );

      // Refresh files list
      final filesResponse = await _ref
          .read(webSocketServiceProvider)
          .getCaseFiles(caseId);
      state = state.copyWith(files: filesResponse.data as List<dynamic>? ?? []);
    } catch (e) {
      state = state.copyWith(errorMessage: 'Failed to upload case file: $e');
    }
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

final caseRoomProvider =
    StateNotifierProvider.autoDispose<CaseRoomNotifier, CaseRoomState>((ref) {
      return CaseRoomNotifier(ref);
    });
