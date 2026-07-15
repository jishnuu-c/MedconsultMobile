import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/zoomable_image_viewer.dart';
import '../../providers/auth_provider.dart';
import '../../providers/providers.dart';
import '../../providers/case_room_provider.dart';
import '../../core/untils/image_untils.dart';

class CaseRoomChatScreen extends ConsumerStatefulWidget {
  final String consultationId;
  final String caseId;
  const CaseRoomChatScreen({
    Key? key,
    required this.consultationId,
    required this.caseId,
  }) : super(key: key);

  @override
  ConsumerState<CaseRoomChatScreen> createState() => _CaseRoomChatScreenState();
}

class _CaseRoomChatScreenState extends ConsumerState<CaseRoomChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _messageFocusNode = FocusNode();
  PlatformFile? _attachedFile;

  @override
  void initState() {
    super.initState();
    _messageFocusNode.addListener(() {
      if (_messageFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 300), _scrollToBottom);
      }
    });
    Future.microtask(() async {
      final token = ref.read(authProvider).user?.id != null
          ? await ref.read(secureStorageProvider).getToken()
          : null;

      if (token != null) {
        ref.read(caseRoomProvider.notifier).initWebSocket(token, widget.caseId);
        await ref
            .read(caseRoomProvider.notifier)
            .fetchMessagesAndFiles(widget.caseId);
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _messageFocusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _selectFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _attachedFile = result.files.first;
      });
    }
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty && _attachedFile == null) return;

    final caseNotifier = ref.read(caseRoomProvider.notifier);

    if (_attachedFile != null) {
      final path = _attachedFile!.path;
      if (path != null) {
        await caseNotifier.sendFileMessage(widget.caseId, path);
      }
      setState(() {
        _attachedFile = null;
      });
    } else {
      caseNotifier.sendMessage(widget.caseId, text);
    }

    _messageController.clear();
    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
  }

  void _openFileUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // FIX: mirrors the working Angular client's isImage()/isDocument() logic.
  // The case-room backend does not reliably round-trip messageType/fileUrl/
  // fileName back to the client — only `content` survives the save/load
  // cycle. Angular's file-send payload sets content to the fileUrl itself,
  // then detects image/document purely from that content string. We do the
  // same here instead of trusting messageType/fileUrl/fileName.
  bool _isImageContent(String content) {
    if (content.isEmpty) return false;
    return RegExp(
      r'\.(jpe?g|gif|png|webp)(\?.*)?$',
      caseSensitive: false,
    ).hasMatch(content);
  }

  bool _isDocumentContent(String content) {
    if (content.isEmpty) return false;
    return RegExp(
      r'\.(pdf|docx?|txt|xlsx?|csv)(\?.*)?$',
      caseSensitive: false,
    ).hasMatch(content);
  }

  void _showCaseFilesDrawer() {
    final state = ref.read(caseRoomProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.7,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Shared Case Files',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                if (state.files.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Text(
                        'No files shared in this case study yet',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: state.files.length,
                      itemBuilder: (context, index) {
                        final file = state.files[index];
                        final name = file['fileName'] ?? 'Document File';
                        final url = file['fileUrl'] ?? '';

                        return ListTile(
                          leading: const Icon(
                            Icons.insert_drive_file_rounded,
                            color: AppColors.primary,
                          ),
                          title: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(
                            Icons.download_rounded,
                            color: AppColors.primary,
                          ),
                          onTap: () {
                            if (url.isNotEmpty) {
                              final resolved = resolveFileUrl(url) ?? url;
                              _openFileUrl(resolved);
                            }
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final caseState = ref.watch(caseRoomProvider);

    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Clinical Case Study'),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.folder_copy_rounded,
              color: AppColors.primary,
            ),
            tooltip: 'View Shared Files',
            onPressed: _showCaseFilesDrawer,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blueGrey.withOpacity(0.05),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: Colors.blueGrey),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Case Collaboration Board',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'This room is restricted to invited consultation members.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: caseState.isLoading
                ? const LoadingWidget(
                    message: 'Syncing Case study discussions...',
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: caseState.messages.length,
                    itemBuilder: (context, index) {
                      final msg = caseState.messages[index];
                      final isSelf = msg['senderId'] == authState.user?.id;
                      // Sender's display name — matches the Angular client
                      // exactly: backend sends it as `doctorName`.
                      final senderName = (msg['doctorName'] ?? 'Colleague')
                          .toString();
                      final content = (msg['content'] ?? '').toString();
                      final resolvedUrl = resolveFileUrl(content) ?? content;

                      // FIX: the case-room backend only reliably returns
                      // `content` (messageType/fileUrl/fileName do not
                      // round-trip). File messages are sent with content set
                      // to the file's URL itself, so we detect image/document
                      // straight from that URL string — same approach the
                      // working Angular client uses.
                      final isImage = _isImageContent(resolvedUrl);
                      final isDocument = _isDocumentContent(resolvedUrl);

                      return Align(
                        alignment: isSelf
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            gradient: isSelf
                                ? const LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.primaryDark,
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            color: isSelf ? null : AppColors.surface,
                            border: isSelf
                                ? null
                                : Border.all(color: AppColors.border, width: 1),
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: isSelf
                                  ? const Radius.circular(16)
                                  : Radius.zero,
                              bottomRight: isSelf
                                  ? Radius.zero
                                  : const Radius.circular(16),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.015),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isSelf)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    senderName,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              if (isImage) ...[
                                GestureDetector(
                                  onTap: () =>
                                      openZoomableImage(context, resolvedUrl),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      resolvedUrl,
                                      fit: BoxFit.cover,
                                      loadingBuilder:
                                          (context, child, progress) {
                                            if (progress == null) return child;
                                            return const SizedBox(
                                              height: 120,
                                              width: 120,
                                              child: Center(
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                              ),
                                            );
                                          },
                                      errorBuilder: (_, __, ___) => Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: const [
                                          Icon(
                                            Icons.image_not_supported_outlined,
                                          ),
                                          SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              'Image expired/broken',
                                              overflow: TextOverflow.ellipsis,
                                              maxLines: 2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ] else if (isDocument) ...[
                                GestureDetector(
                                  onTap: () => _openFileUrl(resolvedUrl),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.insert_drive_file_outlined,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          resolvedUrl
                                              .split('/')
                                              .last
                                              .split('?')
                                              .first,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            decoration:
                                                TextDecoration.underline,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else
                                Text(
                                  content,
                                  style: TextStyle(
                                    color: isSelf
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                    fontSize: 14,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_attachedFile != null)
                    Container(
                      padding: const EdgeInsets.all(8),
                      margin: const EdgeInsets.only(bottom: 8),
                      color: Colors.grey[100],
                      child: Row(
                        children: [
                          const Icon(
                            Icons.attach_file,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _attachedFile!.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close,
                              color: AppColors.error,
                            ),
                            onPressed: () =>
                                setState(() => _attachedFile = null),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.attach_file_rounded,
                          color: AppColors.primary,
                        ),
                        onPressed: _selectFile,
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: AppColors.border,
                              width: 1,
                            ),
                          ),
                          child: TextField(
                            controller: _messageController,
                            focusNode: _messageFocusNode,
                            decoration: const InputDecoration(
                              hintText: 'Type diagnostic feedback...',
                              fillColor: Colors.transparent,
                              filled: false,
                              contentPadding: EdgeInsets.symmetric(vertical: 8),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                            ),
                            maxLines: 5,
                            minLines: 1,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.send_rounded,
                          color: AppColors.primary,
                        ),
                        onPressed: _sendMessage,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
