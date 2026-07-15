import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/zoomable_image_viewer.dart';
import '../../providers/auth_provider.dart';
import '../../providers/providers.dart';
import '../../providers/chat_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../core/untils/image_untils.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String consultationId;
  const ChatScreen({Key? key, required this.consultationId}) : super(key: key);

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _messageFocusNode = FocusNode();

  // Case room form inputs
  final _caseTitleController = TextEditingController();
  final _caseDescController = TextEditingController();
  String _selectedPriority = 'NORMAL';
  String? _selectedSpecialty;
  final List<String> _selectedDoctorIds = [];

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
        ref
            .read(chatProvider.notifier)
            .initWebSocket(token, widget.consultationId);
        await ref
            .read(chatProvider.notifier)
            .fetchMessages(widget.consultationId);
        await ref
            .read(doctorProvider.notifier)
            .loadConsultationDetails(widget.consultationId);
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _messageFocusNode.dispose();
    _caseTitleController.dispose();
    _caseDescController.dispose();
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

    final chatNotifier = ref.read(chatProvider.notifier);

    if (_attachedFile != null) {
      final path = _attachedFile!.path;
      if (path != null) {
        await chatNotifier.sendFileMessage(widget.consultationId, path);
      }
      setState(() {
        _attachedFile = null;
      });
    } else {
      chatNotifier.sendMessage(widget.consultationId, text);
    }

    _messageController.clear();
    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
  }

  void _showCreateCaseRoomDialog(Map<String, dynamic> consultation) {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final docState = ref.watch(doctorProvider);
            final specs = docState.doctors
                .map((d) => d.specialization)
                .where((s) => s != null)
                .toSet()
                .toList();

            return AlertDialog(
              title: const Text('Create Case Discussion Room'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CustomTextField(
                        controller: _caseTitleController,
                        labelText: 'Case Title *',
                        placeholder: 'Critical Patient Review',
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _caseDescController,
                        labelText: 'Description *',
                        placeholder: 'Describe key issues or symptoms...',
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Specialty Focus *',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<String>(
                        value: _selectedSpecialty,
                        hint: const Text('Select Specialty'),
                        items: specs
                            .map(
                              (s) =>
                                  DropdownMenuItem(value: s, child: Text(s!)),
                            )
                            .toList(),
                        onChanged: (val) {
                          setModalState(() => _selectedSpecialty = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Priority',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<String>(
                        value: _selectedPriority,
                        items: ['NORMAL', 'HIGH', 'CRITICAL'].map((p) {
                          return DropdownMenuItem(value: p, child: Text(p));
                        }).toList(),
                        onChanged: (val) =>
                            setModalState(() => _selectedPriority = val!),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Invite Collaborative Doctors *',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Doctors Checklist
                      ...docState.doctors.map((doc) {
                        return CheckboxListTile(
                          title: Text('Dr. ${doc.name}'),
                          subtitle: Text(doc.specialization ?? ''),
                          value: _selectedDoctorIds.contains(doc.id),
                          controlAffinity: ListTileControlAffinity.leading,
                          dense: true,
                          onChanged: (val) {
                            setModalState(() {
                              if (val == true) {
                                _selectedDoctorIds.add(doc.id);
                              } else {
                                _selectedDoctorIds.remove(doc.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (_caseTitleController.text.trim().isEmpty ||
                        _caseDescController.text.trim().isEmpty ||
                        _selectedDoctorIds.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please fill all required fields and invite at least one doctor',
                          ),
                        ),
                      );
                      return;
                    }

                    final payload = {
                      'patientId':
                          consultation['appointment']?['patient']?['patientId'],
                      'specialty': _selectedSpecialty ?? '',
                      'title': _caseTitleController.text.trim(),
                      'description': _caseDescController.text.trim(),
                      'priority': _selectedPriority,
                      'doctorIds': _selectedDoctorIds,
                      'consultationId': widget.consultationId,
                    };

                    final response = await ref
                        .read(webSocketServiceProvider)
                        .createRoom(payload);
                    final caseId = response.data['caseId']?.toString();

                    if (mounted) {
                      Navigator.pop(context);
                      if (caseId != null) {
                        context.push(
                          '/layout/case-discussion/${widget.consultationId}/$caseId',
                        );
                      }
                    }
                  },
                  child: const Text('Create Room'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openFileUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // FIX: now also falls back to checking the fileUrl (not just fileName),
  // and strips query params (?...) before matching the extension.
  // This handles cases where fileName is missing/has no extension
  // (e.g. random S3/object-storage keys) but the URL itself reveals the type.
  bool _isImageFile(String? name, [String? url]) {
    final candidates = <String>[
      if (name != null && name.isNotEmpty) name,
      if (url != null && url.isNotEmpty) url,
    ];
    for (final source in candidates) {
      final withoutQuery = source.split('?').first;
      if (RegExp(
        r'\.(jpg|jpeg|png|gif|webp|svg)$',
        caseSensitive: false,
      ).hasMatch(withoutQuery)) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final chatState = ref.watch(chatProvider);
    final docState = ref.watch(doctorProvider);

    final isDoctor = authState.user?.role.trim().toUpperCase() == 'DOCTOR';
    final consultation = docState.selectedConsultation;

    // Trigger auto-scroll on new message
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

    return Scaffold(
      body: Column(
        children: [
          // Header (replaces the old AppBar) — keeps the title and the
          // Create Case Room / Prescription Form actions that used to
          // live in appBar.actions, so no functionality is lost.
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Text(
                      isDoctor
                          ? 'Patient: ${consultation?['appointment']?['patient']?['user']?['fullName'] ?? "Loading..."}'
                          : 'Dr. ${consultation?['appointment']?['doctor']?['name'] ?? "Loading..."}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isDoctor && consultation != null) ...[
                    IconButton(
                      icon: const Icon(
                        Icons.create_new_folder_rounded,
                        color: AppColors.primary,
                      ),
                      tooltip: 'Create Case Room',
                      onPressed: () => _showCreateCaseRoomDialog(consultation),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.description_rounded,
                        color: AppColors.primary,
                      ),
                      tooltip: 'Prescription Form',
                      onPressed: () => context.push(
                        '/layout/prescription/${widget.consultationId}',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Consultation info banner (Vitals overview, age, gender)
          if (consultation != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: AppColors.primary.withOpacity(0.05),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Primary: ${consultation['appointment']?['doctor']?['specialization'] ?? "Consultation"}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Gender: ${consultation['appointment']?['patient']?['gender'] ?? "N/A"} • Blood Type: ${consultation['vitals']?['bloodType'] ?? consultation['appointment']?['patient']?['bloodType'] ?? "N/A"}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (consultation['vitals'] != null)
                    Flexible(
                      child: Text(
                        'BMI: ${consultation['vitals']?['bmi'] ?? "N/A"} • BP: ${consultation['vitals']?['bpSystolic'] ?? "N/A"}/${consultation['vitals']?['bpDiastolic'] ?? "N/A"}',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // Messages list
          Expanded(
            child: chatState.isLoading
                ? const LoadingWidget(message: 'Loading Consultations logs...')
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: chatState.messages.length,
                    itemBuilder: (context, index) {
                      final msg = chatState.messages[index];
                      final isSelf = msg['senderId'] == authState.user?.id;
                      // Sender's display name — backend payload shapes vary
                      // (flat field vs nested sender/user object), so fall
                      // back through the likely keys. Adjust the keys below
                      // if your backend uses a different field name.
                      final senderName =
                          (msg['senderName'] ??
                                  msg['senderFullName'] ??
                                  msg['sender']?['fullName'] ??
                                  msg['sender']?['user']?['fullName'] ??
                                  'Unknown')
                              .toString();
                      // FIX: normalize to uppercase so casing differences from
                      // the backend (e.g. "file"/"File") don't break matching.
                      final type = (msg['messageType'] ?? 'TEXT')
                          .toString()
                          .toUpperCase();
                      final text = msg['content'] ?? '';

                      // FIX: previously only `type == 'FILE'` was treated as
                      // an attachment, so any message sent with type 'IMAGE'
                      // never rendered its content at all. Now both are handled.
                      final isAttachment = type == 'FILE' || type == 'IMAGE';
                      final rawFileUrl = msg['fileUrl'] as String?;
                      final resolvedFileUrl = resolveFileUrl(rawFileUrl) ?? '';
                      final isImage = _isImageFile(
                        msg['fileName'],
                        resolvedFileUrl,
                      );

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
                              if (isAttachment) ...[
                                GestureDetector(
                                  onTap: () {
                                    if (resolvedFileUrl.isNotEmpty) {
                                      if (isImage) {
                                        openZoomableImage(
                                          context,
                                          resolvedFileUrl,
                                        );
                                      } else {
                                        _openFileUrl(resolvedFileUrl);
                                      }
                                    }
                                  },
                                  child: isImage
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Image.network(
                                            resolvedFileUrl,
                                            fit: BoxFit.cover,
                                            loadingBuilder:
                                                (context, child, progress) {
                                                  if (progress == null)
                                                    return child;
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
                                                  Icons
                                                      .image_not_supported_outlined,
                                                ),
                                                SizedBox(width: 6),
                                                Flexible(
                                                  child: Text(
                                                    'Image link expired/broken',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    maxLines: 2,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.insert_drive_file_outlined,
                                              color: AppColors.primary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                msg['fileName'] ??
                                                    'Document File',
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
                                const SizedBox(height: 6),
                              ],
                              if (text.toString().isNotEmpty)
                                Text(
                                  text,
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

          // Input bar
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
                              hintText: 'Type your message...',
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
