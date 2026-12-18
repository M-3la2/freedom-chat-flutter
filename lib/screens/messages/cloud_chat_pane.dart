import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import '../../components/ai_avatar.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../models/chat_message.dart';
import '../../models/chat_theme.dart';
import '../../services/firebase_chat_service.dart';
import '../../services/storage_service.dart';
import '../../theme.dart';
import '../calls/live_call_screen.dart';
import '../media/media_gallery_screen.dart';
import 'components/audio_message.dart';
import 'components/emoji_picker_panel.dart';
import 'components/file_message.dart';
import 'components/image_message.dart';
import 'components/sticker_pack.dart';

class CloudChatScreen extends StatelessWidget {
  const CloudChatScreen({super.key, required this.chatroom});

  final CloudChatroom chatroom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CloudChatPane(
          chatroom: chatroom,
          showBackButton: true,
          onRoomDeleted: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}

class CloudChatPane extends StatefulWidget {
  const CloudChatPane({
    super.key,
    required this.chatroom,
    this.showBackButton = false,
    this.onRoomDeleted,
  });

  final CloudChatroom chatroom;
  final bool showBackButton;
  final VoidCallback? onRoomDeleted;

  @override
  State<CloudChatPane> createState() => _CloudChatPaneState();
}

class _CloudChatPaneState extends State<CloudChatPane> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _hasTextNotifier = ValueNotifier<bool>(false);
  final Map<String, String> _cachedVoiceFiles = {};
  final Map<String, String> _cachedAttachments = {};

  static const Set<String> _imageExtensions = {
    'png',
    'jpg',
    'jpeg',
    'gif',
    'webp',
    'bmp',
    'heic',
  };

  late Stream<CloudChatroom?> _roomStream;
  late Stream<List<CloudMessage>> _messagesStream;
  late Stream<CloudCallRecord?> _activeCallStream;
  AudioRecorder? _recorder;
  Timer? _recordTimer;

  bool _showEmojiPicker = false;
  bool _showStickerPicker = false;
  bool _isRecording = false;
  int _recordSeconds = 0;
  String? _recordingPath;
  int _lastMessageCount = 0;

  // WhatsApp features: live typing, reply-to, in-chat search
  Timer? _typingTimer;
  bool _isTypingSent = false;
  CloudMessage? _replyingTo;
  bool _isSearchingInChat = false;
  String _inChatSearchQuery = '';
  final TextEditingController _inChatSearchController = TextEditingController();

  static const List<String> _quickReactions = ['👍', '❤️', '😂', '😮', '😢', '🙏'];

  @override
  void initState() {
    super.initState();
    _roomStream = FirebaseChatService.watchChatroom(widget.chatroom.id);
    _messagesStream = FirebaseChatService.watchMessages(widget.chatroom.id);
    _activeCallStream =
        FirebaseChatService.watchActiveCallForRoom(widget.chatroom.id);
  }

  @override
  void didUpdateWidget(covariant CloudChatPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chatroom.id != widget.chatroom.id) {
      _roomStream = FirebaseChatService.watchChatroom(widget.chatroom.id);
      _messagesStream = FirebaseChatService.watchMessages(widget.chatroom.id);
      _activeCallStream =
          FirebaseChatService.watchActiveCallForRoom(widget.chatroom.id);
      _lastMessageCount = 0;
    }
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    if (_isTypingSent) {
      FirebaseChatService.setTyping(widget.chatroom.id, false);
    }
    _recordTimer?.cancel();
    _recorder?.dispose();
    _hasTextNotifier.dispose();
    _controller.dispose();
    _inChatSearchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleTypingChanged(String value) {
    final hasText = value.trim().isNotEmpty;
    _hasTextNotifier.value = hasText;
    if (hasText && !_isTypingSent) {
      _isTypingSent = true;
      FirebaseChatService.setTyping(widget.chatroom.id, true);
    }
    _typingTimer?.cancel();
    if (hasText) {
      _typingTimer = Timer(const Duration(seconds: 2), () {
        if (_isTypingSent) {
          _isTypingSent = false;
          FirebaseChatService.setTyping(widget.chatroom.id, false);
        }
      });
    } else if (_isTypingSent) {
      _isTypingSent = false;
      FirebaseChatService.setTyping(widget.chatroom.id, false);
    }
  }

  String _formatClockTime(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$min $period';
  }

  String _messagePreviewLabel(CloudMessage msg) {
    if (msg.isDeleted) return 'This message was deleted';
    return switch (msg.type) {
      'audio' => '🎤 Voice message (${msg.audioDurationSeconds ?? 0}s)',
      'image' => '📷 ${msg.fileName ?? "Photo"}',
      'file' => '📎 ${msg.fileName ?? "File"}',
      'sticker' => 'Sticker',
      _ => msg.text,
    };
  }

  void _showMessageActions(CloudMessage msg) {
    if (msg.isDeleted) return;
    final myUid = FirebaseChatService.currentUid ?? '';
    final isMine = msg.senderUid == myUid;
    final myReaction = msg.reactions[myUid];
    final isStarred = msg.starredBy.contains(myUid);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        bool showAllEmojis = false;
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final colors = AppColors.of(sheetCtx);
            Future<void> applyReaction(String emoji) async {
              Navigator.pop(sheetCtx);
              await FirebaseChatService.toggleReaction(
                roomId: widget.chatroom.id,
                messageId: msg.id,
                emoji: emoji,
                currentEmoji: myReaction,
              );
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // WhatsApp-style quick emoji reaction bar + "+" full emoji picker
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ..._quickReactions.map((emoji) {
                          final selected = myReaction == emoji;
                          return InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () => applyReaction(emoji),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: selected
                                    ? kPrimaryColor.withValues(alpha: 0.18)
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: Text(emoji,
                                  style: const TextStyle(fontSize: 25)),
                            ),
                          );
                        }),
                        InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => setSheetState(
                            () => showAllEmojis = !showAllEmojis,
                          ),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: showAllEmojis
                                  ? kPrimaryColor
                                  : colors.surfaceMuted,
                              shape: BoxShape.circle,
                              border: Border.all(color: colors.border),
                            ),
                            child: Icon(
                              showAllEmojis ? Icons.close : Icons.add,
                              size: 20,
                              color: showAllEmojis
                                  ? Colors.white
                                  : colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (showAllEmojis) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 260,
                        child: EmojiPickerPanel(
                          onEmojiSelected: applyReaction,
                          onBackspace: () {},
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.reply_rounded),
                        title: const Text("Reply"),
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          setState(() => _replyingTo = msg);
                        },
                      ),
                      ListTile(
                        leading: Icon(
                          isStarred
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: isStarred ? kWarninngColor : null,
                        ),
                        title: Text(
                          isStarred ? "Unstar message" : "Star message",
                        ),
                        onTap: () async {
                          Navigator.pop(sheetCtx);
                          await FirebaseChatService.toggleStarMessage(
                            roomId: widget.chatroom.id,
                            messageId: msg.id,
                            isCurrentlyStarred: isStarred,
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.visibility_off_outlined,
                          color: kErrorColor,
                        ),
                        title: const Text(
                          "Delete for me",
                          style: TextStyle(color: kErrorColor),
                        ),
                        onTap: () async {
                          Navigator.pop(sheetCtx);
                          await FirebaseChatService.deleteMessageForMe(
                            roomId: widget.chatroom.id,
                            messageId: msg.id,
                          );
                        },
                      ),
                      if (isMine)
                        ListTile(
                          leading: const Icon(
                            Icons.delete_outline,
                            color: kErrorColor,
                          ),
                          title: const Text(
                            "Delete for everyone",
                            style: TextStyle(color: kErrorColor),
                          ),
                          onTap: () async {
                            Navigator.pop(sheetCtx);
                            await FirebaseChatService.deleteMessageForEveryone(
                              roomId: widget.chatroom.id,
                              messageId: msg.id,
                            );
                          },
                        ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String? _materializeVoiceFile(CloudMessage msg) {
    if (kIsWeb) return null;
    final b64 = msg.audioBase64;
    if (b64 == null || b64.isEmpty) return null;
    final cached = _cachedVoiceFiles[msg.id];
    if (cached != null && File(cached).existsSync()) return cached;
    try {
      final path = '${StorageService.voiceDirectory.path}/cloud_${msg.id}.m4a';
      final file = File(path);
      if (!file.existsSync()) {
        file.writeAsBytesSync(base64Decode(b64));
      }
      _cachedVoiceFiles[msg.id] = path;
      return path;
    } catch (_) {
      return null;
    }
  }

  Future<void> _sendText() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final reply = _replyingTo;
    _controller.clear();
    _hasTextNotifier.value = false;
    _typingTimer?.cancel();
    if (_isTypingSent) {
      _isTypingSent = false;
      FirebaseChatService.setTyping(widget.chatroom.id, false);
    }
    if (reply != null) {
      setState(() => _replyingTo = null);
    }
    await FirebaseChatService.sendMessage(
      roomId: widget.chatroom.id,
      text: text,
      type: 'text',
      replyToText: reply != null ? _messagePreviewLabel(reply) : null,
      replyToSender: reply?.senderName,
    );
    _scrollToBottom();
  }

  Future<void> _sendSticker(ChatSticker sticker) async {
    await FirebaseChatService.sendMessage(
      roomId: widget.chatroom.id,
      text: sticker.id,
      type: 'sticker',
      previewText: 'Sticker: ${sticker.label}',
    );
    _scrollToBottom();
  }

  Future<void> _startRecording() async {
    try {
      _recorder ??= AudioRecorder();
      final ok = await _recorder!.hasPermission();
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Microphone permission denied")),
          );
        }
        return;
      }
      final path =
          '${StorageService.voiceDirectory.path}/rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder!.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000),
        path: path,
      );
      _recordTimer?.cancel();
      setState(() {
        _showEmojiPicker = false;
        _showStickerPicker = false;
        _isRecording = true;
        _recordSeconds = 0;
        _recordingPath = path;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSeconds++);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Recording error: $e")),
        );
      }
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    try {
      await _recorder?.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
        _recordingPath = null;
      });
    }
  }

  Future<void> _sendRecording() async {
    _recordTimer?.cancel();
    final duration = _recordSeconds < 1 ? 1 : _recordSeconds;
    String? path;
    try {
      path = await _recorder?.stop();
    } catch (_) {
      path = _recordingPath;
    }
    path ??= _recordingPath;

    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
        _recordingPath = null;
      });
    }

    if (path != null && File(path).existsSync()) {
      await FirebaseChatService.sendVoiceMessage(
        roomId: widget.chatroom.id,
        filePath: path,
        durationSeconds: duration,
      );
      _scrollToBottom();
    }
  }

  void _insertEmoji(String emoji) {
    final text = _controller.text;
    final sel = _controller.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final updated = text.replaceRange(start, end, emoji);
    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
    _hasTextNotifier.value = updated.trim().isNotEmpty;
  }

  void _handleBackspace() {
    final text = _controller.text;
    if (text.isEmpty) return;
    final chars = text.characters.toList()..removeLast();
    final updated = chars.join();
    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
    _hasTextNotifier.value = updated.trim().isNotEmpty;
  }

  String? _materializeAttachment(CloudMessage msg) {
    if (kIsWeb) return null;
    final b64 = msg.fileBase64;
    if (b64 == null || b64.isEmpty) return null;
    final cached = _cachedAttachments[msg.id];
    if (cached != null && File(cached).existsSync()) return cached;
    try {
      final safeName = (msg.fileName ?? 'file').replaceAll('/', '_');
      final path =
          '${StorageService.voiceDirectory.path}/att_${msg.id}_$safeName';
      final file = File(path);
      if (!file.existsSync()) {
        file.writeAsBytesSync(base64Decode(b64));
      }
      _cachedAttachments[msg.id] = path;
      return path;
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickAndSendFile() async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty) return;
    for (final f in files) {
      final path = kIsWeb ? null : f.path;
      final bytes = await f.readAsBytes();
      final ext = (f.extension ?? '').toLowerCase();
      final isImage = _imageExtensions.contains(ext);
      final note = await FirebaseChatService.sendFileMessage(
        roomId: widget.chatroom.id,
        filePath: path,
        fileBytes: bytes,
        fileName: f.name,
        isImage: isImage,
      );
      if (note != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(note)),
        );
      }
    }
    _scrollToBottom();
  }

  Future<void> _placeCall({required bool isVideo}) async {
    final myUid = FirebaseChatService.currentUid ?? '';
    final name = widget.chatroom.displayName(myUid);
    final avatar = widget.chatroom.displayAvatar(myUid);
    appState.addCall(name: name, image: avatar, isVideo: isVideo);
    final call = await FirebaseChatService.startCallSession(
      roomId: widget.chatroom.id,
      calleeName: name,
      calleeAvatar: avatar,
      isVideo: isVideo,
    );
    if (!mounted || call == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LiveCallScreen(
          call: call,
          chatroom: widget.chatroom,
        ),
      ),
    );
  }

  Future<void> _joinActiveCall(CloudCallRecord call) async {
    await FirebaseChatService.joinCallSession(call.id);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LiveCallScreen(
          call: call,
          chatroom: widget.chatroom,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteRoom(CloudChatroom room) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(room.isGroup ? "Delete Group?" : "Delete Chat?"),
        content: Text(
          room.isGroup
              ? "This will permanently delete \"${room.groupName}\" and all its messages for everyone."
              : "This will permanently delete this conversation and all its messages.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: kErrorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await FirebaseChatService.deleteChatroom(room.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            room.isGroup ? "Group deleted" : "Chat deleted",
          ),
        ),
      );
      widget.onRoomDeleted?.call();
    }
  }

  void _showRoomSettingsDialog(CloudChatroom initialRoom) {
    final myUid = FirebaseChatService.currentUid ?? '';
    final nameController = TextEditingController(text: initialRoom.groupName);
    final descController =
        TextEditingController(text: initialRoom.groupDescription);
    final addMemberController = TextEditingController();

    String selectedAvatar = initialRoom.groupAvatar;
    String? previewBase64 = initialRoom.groupImageBase64;
    Uint8List? pickedImageBytes;
    bool removePhoto = false;
    bool isSaving = false;
    String? memberFeedback;
    String? saveError;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final colors = AppColors.of(dialogCtx);
          return StreamBuilder<CloudChatroom?>(
            stream: FirebaseChatService.watchChatroom(initialRoom.id),
            initialData: initialRoom,
            builder: (context, roomSnap) {
              final room = roomSnap.data ?? initialRoom;
              return AlertDialog(
                title: Text(room.isGroup ? "Group Settings" : "Chat Info"),
                content: SizedBox(
                  width: 440,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Stack(
                            children: [
                              UserAvatar(
                                radius: 40,
                                avatarId: room.isGroup
                                    ? selectedAvatar
                                    : room.displayAvatar(myUid),
                                imageBase64: room.isGroup
                                    ? (removePhoto ? null : previewBase64)
                                    : null,
                              ),
                              if (room.isGroup)
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Material(
                                    color: kPrimaryColor,
                                    shape: const CircleBorder(),
                                    child: IconButton(
                                      icon: const Icon(
                                        Icons.camera_alt_outlined,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                      tooltip: "Upload group photo",
                                      constraints: const BoxConstraints.tightFor(
                                        width: 30,
                                        height: 30,
                                      ),
                                      padding: EdgeInsets.zero,
                                      onPressed: () async {
                                        final files =
                                            await FilePicker.pickFiles(
                                          type: FileType.image,
                                        );
                                        if (files.isEmpty) return;
                                        final bytes =
                                            await files.first.readAsBytes();
                                        if (bytes.length > 500 * 1024) {
                                          setDialogState(() {
                                            saveError =
                                                "Photo must be under 500 KB.";
                                          });
                                          return;
                                        }
                                        setDialogState(() {
                                          pickedImageBytes = bytes;
                                          previewBase64 = base64Encode(bytes);
                                          removePhoto = false;
                                          saveError = null;
                                        });
                                      },
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (room.isGroup &&
                            !removePhoto &&
                            previewBase64 != null) ...[
                          const SizedBox(height: 6),
                          Center(
                            child: TextButton(
                              onPressed: () => setDialogState(() {
                                removePhoto = true;
                                previewBase64 = null;
                                pickedImageBytes = null;
                              }),
                              child: const Text(
                                "Remove photo",
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                        if (room.isGroup) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: kAiAvatars.take(8).map((preset) {
                              final selected = (removePhoto ||
                                      previewBase64 == null) &&
                                  selectedAvatar == preset.id;
                              return InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => setDialogState(() {
                                  selectedAvatar = preset.id;
                                  removePhoto = true;
                                  previewBase64 = null;
                                  pickedImageBytes = null;
                                }),
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected
                                          ? kPrimaryColor
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  child: UserAvatar(
                                    radius: 16,
                                    avatarId: preset.id,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: nameController,
                            decoration: const InputDecoration(
                              labelText: "Group Name",
                              prefixIcon: Icon(Icons.group_outlined),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: descController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: "Description",
                              hintText: "What is this group about?",
                              prefixIcon: Icon(Icons.description_outlined),
                            ),
                          ),
                          if (saveError != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              saveError!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: kErrorColor,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    setDialogState(() {
                                      isSaving = true;
                                      saveError = null;
                                    });
                                    final err = await FirebaseChatService
                                        .updateGroupInfo(
                                      roomId: room.id,
                                      groupName: nameController.text,
                                      groupDescription: descController.text,
                                      groupAvatar: selectedAvatar,
                                      groupImageBytes: pickedImageBytes,
                                      removePhoto: removePhoto,
                                    );
                                    if (!dialogCtx.mounted) return;
                                    setDialogState(() {
                                      isSaving = false;
                                      saveError = err;
                                    });
                                    if (err == null && mounted) {
                                      ScaffoldMessenger.of(this.context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text("Group updated!"),
                                        ),
                                      );
                                    }
                                  },
                            icon: isSaving
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined, size: 16),
                            label: Text(
                              isSaving ? "Saving..." : "Save Group Info",
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kPrimaryColor,
                              foregroundColor: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Divider(color: colors.border),
                          const SizedBox(height: 8),
                          Text(
                            "Members (${room.participants.length})",
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: addMemberController,
                                  decoration: const InputDecoration(
                                    labelText: "Add by email or @username",
                                    hintText: "friend@gmail.com",
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: () async {
                                  final q = addMemberController.text.trim();
                                  if (q.isEmpty) return;
                                  final found = await FirebaseChatService
                                      .findUserByEmailOrUsername(q);
                                  if (!dialogCtx.mounted) return;
                                  if (found == null) {
                                    setDialogState(() {
                                      memberFeedback = "User not found: $q";
                                    });
                                    return;
                                  }
                                  if (room.participants.contains(found.uid)) {
                                    setDialogState(() {
                                      memberFeedback =
                                          "${found.name} is already in the group.";
                                    });
                                    return;
                                  }
                                  await FirebaseChatService.addMemberToGroup(
                                    roomId: room.id,
                                    user: found,
                                  );
                                  addMemberController.clear();
                                  if (dialogCtx.mounted) {
                                    setDialogState(() {
                                      memberFeedback =
                                          "Added ${found.name} to the group!";
                                    });
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: kPrimaryColor,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text("Add"),
                              ),
                            ],
                          ),
                          if (memberFeedback != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              memberFeedback!,
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          ...room.participants.map((uid) {
                            final memberName =
                                room.participantNames[uid] ?? 'User';
                            final memberAvatar =
                                room.participantAvatars[uid] ?? 'ai_bot_blue';
                            final isMe = uid == myUid;
                            final isAdmin = uid == room.adminUid;
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: UserAvatar(
                                radius: 16,
                                avatarId: memberAvatar,
                              ),
                              title: Text(
                                isMe ? "$memberName (You)" : memberName,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: isAdmin
                                  ? const Text(
                                      "Admin",
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: kPrimaryColor,
                                      ),
                                    )
                                  : null,
                              trailing: (!isMe && room.participants.length > 2)
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.remove_circle_outline,
                                        size: 18,
                                        color: kErrorColor,
                                      ),
                                      tooltip: "Remove member",
                                      onPressed: () async {
                                        await FirebaseChatService
                                            .removeMemberFromGroup(
                                          roomId: room.id,
                                          memberUid: uid,
                                          memberName: memberName,
                                        );
                                      },
                                    )
                                  : null,
                            );
                          }),
                        ] else ...[
                          const SizedBox(height: 12),
                          Center(
                            child: Text(
                              room.displayName(myUid),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Center(
                            child: Text(
                              "Direct Real-Time Chatroom",
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Divider(color: colors.border),
                        const SizedBox(height: 8),
                        // Per-chat Media, Links & Docs
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.photo_library_outlined,
                            color: kPrimaryColor,
                          ),
                          title: const Text(
                            "Media, Links & Docs",
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            "View photos, videos, links & files in this chat",
                            style: TextStyle(fontSize: 12),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () {
                            Navigator.pop(dialogCtx);
                            showChatMediaDialog(this.context, room);
                          },
                        ),
                        const SizedBox(height: 6),
                        // Per-chat Theme picker
                        const Text(
                          "Chat Theme",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: kChatThemes.map((preset) {
                            final currentId = appState.themeFor(room.id);
                            final isSelected = currentId == preset.id;
                            return Tooltip(
                              message: preset.label,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () {
                                  appState.setChatTheme(room.id, preset.id);
                                  setDialogState(() {});
                                },
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: preset.swatch,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? colors.textPrimary
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: isSelected
                                      ? const Icon(
                                          Icons.check,
                                          size: 16,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        // Pin & Favorite quick actions
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  appState.togglePinned(room.id);
                                  setDialogState(() {});
                                },
                                icon: Icon(
                                  appState.pinnedRooms.contains(room.id)
                                      ? Icons.push_pin
                                      : Icons.push_pin_outlined,
                                  size: 17,
                                ),
                                label: Text(
                                  appState.pinnedRooms.contains(room.id)
                                      ? "Unpin"
                                      : "Pin chat",
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  appState.toggleFavorite(room.id);
                                  setDialogState(() {});
                                },
                                icon: Icon(
                                  appState.favoriteRooms.contains(room.id)
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  size: 17,
                                  color: appState.favoriteRooms.contains(room.id)
                                      ? kErrorColor
                                      : null,
                                ),
                                label: Text(
                                  appState.favoriteRooms.contains(room.id)
                                      ? "Favorited"
                                      : "Favorite",
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Archive & Mute quick actions
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  appState.toggleArchived(room.id);
                                  setDialogState(() {});
                                },
                                icon: Icon(
                                  appState.archivedRooms.contains(room.id)
                                      ? Icons.unarchive_outlined
                                      : Icons.archive_outlined,
                                  size: 17,
                                ),
                                label: Text(
                                  appState.archivedRooms.contains(room.id)
                                      ? "Unarchive"
                                      : "Archive",
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  appState.toggleMuted(room.id);
                                  setDialogState(() {});
                                },
                                icon: Icon(
                                  appState.mutedRooms.contains(room.id)
                                      ? Icons.notifications_active_outlined
                                      : Icons.notifications_off_outlined,
                                  size: 17,
                                ),
                                label: Text(
                                  appState.mutedRooms.contains(room.id)
                                      ? "Unmute"
                                      : "Mute",
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Divider(color: colors.border),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () async {
                            Navigator.pop(dialogCtx);
                            await _confirmDeleteRoom(room);
                          },
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: kErrorColor,
                          ),
                          label: Text(
                            room.isGroup ? "Delete Group" : "Delete Chat",
                            style: const TextStyle(color: kErrorColor),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: kErrorColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogCtx),
                    child: const Text("Close"),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final myUid = FirebaseChatService.currentUid ?? '';

    return StreamBuilder<CloudChatroom?>(
      stream: _roomStream,
      initialData: widget.chatroom,
      builder: (context, roomSnap) {
        final room = roomSnap.data ?? widget.chatroom;
        final title = room.displayName(myUid);
        final avatar = room.displayAvatar(myUid);
        final otherTypingNames = room.typingUsers.entries
            .where((e) => e.key != myUid && e.value.isNotEmpty)
            .map((e) => e.value)
            .toList();
        final subtitle = otherTypingNames.isNotEmpty
            ? "${otherTypingNames.join(', ')} is typing..."
            : (room.isGroup
                ? (room.groupDescription.isNotEmpty
                    ? "${room.participants.length} members • ${room.groupDescription}"
                    : "Group • ${room.participants.length} members • Tap for settings")
                : "Real-Time Chatroom");

        final brightness = Theme.of(context).brightness;
        final chatTheme = chatThemeById(appState.themeFor(room.id));

        return Container(
          color: chatTheme.canvasFor(brightness),
          child: Column(
            children: [
              Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(bottom: BorderSide(color: colors.border)),
                ),
                child: Row(
                  children: [
                    if (widget.showBackButton) ...[
                      const BackButton(),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => _showRoomSettingsDialog(room),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              UserAvatar(
                                radius: 20,
                                avatarId: avatar,
                                imageBase64: room.groupImageBase64,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: colors.online,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            subtitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: colors.online,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      icon: const Icon(Icons.call_outlined, size: 20),
                      tooltip: "Audio call",
                      onPressed: () => _placeCall(isVideo: false),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filledTonal(
                      icon: const Icon(Icons.videocam_outlined, size: 20),
                      tooltip: "Video call",
                      onPressed: () => _placeCall(isVideo: true),
                    ),
                    const SizedBox(width: 6),
                    PopupMenuButton<String>(
                      tooltip: "More options",
                      icon: const Icon(Icons.more_vert, size: 21),
                      onSelected: (value) {
                        if (value == 'search') {
                          setState(() {
                            _isSearchingInChat = !_isSearchingInChat;
                            if (!_isSearchingInChat) {
                              _inChatSearchQuery = '';
                              _inChatSearchController.clear();
                            }
                          });
                        } else if (value == 'media') {
                          showChatMediaDialog(context, room);
                        } else if (value == 'info') {
                          _showRoomSettingsDialog(room);
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'search',
                          child: Row(
                            children: [
                              Icon(
                                _isSearchingInChat ? Icons.close : Icons.search,
                                size: 19,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                _isSearchingInChat
                                    ? "Close search"
                                    : "Search in chat",
                              ),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'media',
                          child: Row(
                            children: [
                              Icon(Icons.photo_library_outlined, size: 19),
                              SizedBox(width: 10),
                              Text("Media, Links & Docs"),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'info',
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline, size: 19),
                              const SizedBox(width: 10),
                              Text(room.isGroup
                                  ? "Group settings"
                                  : "Chat info & theme"),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ),
              if (_isSearchingInChat)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(bottom: BorderSide(color: colors.border)),
                  ),
                  child: TextField(
                    controller: _inChatSearchController,
                    autofocus: true,
                    onChanged: (v) => setState(() => _inChatSearchQuery = v),
                    decoration: const InputDecoration(
                      hintText: "Search messages in this chat...",
                      prefixIcon: Icon(Icons.search, size: 18),
                      isDense: true,
                    ),
                  ),
                ),
          StreamBuilder<CloudCallRecord?>(
            stream: _activeCallStream,
            builder: (context, callSnap) {
              final activeCall = callSnap.data;
              if (activeCall == null) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                color: colors.online.withValues(alpha: 0.14),
                child: Row(
                  children: [
                    Icon(
                      activeCall.isVideo ? Icons.videocam : Icons.call,
                      color: colors.online,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "${activeCall.callerName} started a ${activeCall.isVideo ? 'Video' : 'Audio'} call",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: colors.online,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => _joinActiveCall(activeCall),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.online,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                      ),
                      child: const Text("Join Call"),
                    ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: StreamBuilder<List<CloudMessage>>(
              stream: _messagesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final allMessages = (snapshot.data ?? const <CloudMessage>[])
                    .where((m) => !m.deletedFor.contains(myUid))
                    .toList();
                if (allMessages.isNotEmpty) {
                  FirebaseChatService.markMessagesSeen(
                    widget.chatroom.id,
                    allMessages,
                  );
                }
                final searchLower = _inChatSearchQuery.trim().toLowerCase();
                final messages = searchLower.isEmpty
                    ? allMessages
                    : allMessages
                        .where((m) =>
                            m.text.toLowerCase().contains(searchLower) ||
                            (m.fileName?.toLowerCase().contains(searchLower) ??
                                false) ||
                            m.senderName.toLowerCase().contains(searchLower))
                        .toList();
                if (allMessages.length > _lastMessageCount) {
                  _lastMessageCount = allMessages.length;
                  _scrollToBottom();
                }

                if (messages.isEmpty) {
                  return Center(
                    child: Text(
                      searchLower.isNotEmpty
                          ? "No messages match \"$_inChatSearchQuery\""
                          : "Say hello to $title! Messages & voice notes are saved in Firestore.",
                      style: TextStyle(color: colors.textMuted),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(kSpaceMd),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMine = msg.senderUid == myUid;
                    final isSeenByOther =
                        msg.seenBy.any((uid) => uid != msg.senderUid);
                    final senderAvatar =
                        room.participantAvatars[msg.senderUid] ?? avatar;
                    final sticker = (!msg.isDeleted && msg.type == 'sticker')
                        ? findStickerById(msg.text)
                        : null;
                    final audioPath = (!msg.isDeleted && msg.type == 'audio')
                        ? _materializeVoiceFile(msg)
                        : null;
                    final attachmentPath = (!msg.isDeleted &&
                            (msg.type == 'image' || msg.type == 'file'))
                        ? _materializeAttachment(msg)
                        : null;

                    // Aggregate emoji reaction counts
                    final reactionCounts = <String, int>{};
                    for (final emoji in msg.reactions.values) {
                      reactionCounts[emoji] = (reactionCounts[emoji] ?? 0) + 1;
                    }

                    Widget contentWidget;
                    if (msg.isDeleted) {
                      contentWidget = Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceMuted,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.block, size: 15, color: colors.textMuted),
                            const SizedBox(width: 6),
                            Text(
                              "This message was deleted",
                              style: TextStyle(
                                fontSize: 13.5,
                                fontStyle: FontStyle.italic,
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    } else if (sticker != null) {
                      contentWidget = SvgPicture.string(
                        sticker.svg,
                        width: 120,
                        height: 120,
                      );
                    } else if (msg.type == 'audio') {
                      contentWidget = AudioMessage(
                        message: ChatMessage(
                          messageType: ChatMessageType.audio,
                          messageStatus: MessageStatus.viewed,
                          isSender: isMine,
                          filePath: audioPath,
                          audioDurationSeconds: msg.audioDurationSeconds,
                        ),
                      );
                    } else if (msg.type == 'image' &&
                        kIsWeb &&
                        msg.fileBase64 != null) {
                      contentWidget = ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(
                          base64Decode(msg.fileBase64!),
                          width: 220,
                          height: 180,
                          fit: BoxFit.cover,
                        ),
                      );
                    } else if (msg.type == 'image') {
                      contentWidget = ImageMessage(
                        message: ChatMessage(
                          messageType: ChatMessageType.image,
                          messageStatus: MessageStatus.viewed,
                          isSender: isMine,
                          filePath: attachmentPath,
                          fileName: msg.fileName,
                          fileSizeBytes: msg.fileSizeBytes,
                        ),
                      );
                    } else if (msg.type == 'file') {
                      contentWidget = FileMessage(
                        message: ChatMessage(
                          messageType: ChatMessageType.file,
                          messageStatus: MessageStatus.viewed,
                          isSender: isMine,
                          filePath: attachmentPath,
                          fileName: msg.fileName ?? msg.text,
                          fileSizeBytes: msg.fileSizeBytes,
                        ),
                      );
                    } else {
                      contentWidget = Container(
                        constraints: const BoxConstraints(maxWidth: 440),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: isMine
                              ? chatTheme.sentBubble
                              : chatTheme.receivedFor(brightness),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(18),
                            topRight: const Radius.circular(18),
                            bottomLeft: Radius.circular(isMine ? 18 : 4),
                            bottomRight: Radius.circular(isMine ? 4 : 18),
                          ),
                          border: isMine
                              ? null
                              : Border.all(color: colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (msg.replyToText != null &&
                                msg.replyToText!.isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: isMine
                                      ? Colors.white.withValues(alpha: 0.16)
                                      : colors.surfaceMuted,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border(
                                    left: BorderSide(
                                      color: isMine
                                          ? Colors.white
                                          : kPrimaryColor,
                                      width: 3,
                                    ),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      msg.replyToSender ?? 'Reply',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: isMine
                                            ? Colors.white
                                            : kPrimaryColor,
                                      ),
                                    ),
                                    Text(
                                      msg.replyToText!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isMine
                                            ? Colors.white70
                                            : colors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            Text(
                              msg.text,
                              style: TextStyle(
                                fontSize: 14.5 * appState.chatFontScale,
                                height: 1.4,
                                color: isMine
                                    ? Colors.white
                                    : colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (msg.starredBy.contains(myUid)) ...[
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 12,
                                    color: kWarninngColor,
                                  ),
                                  const SizedBox(width: 3),
                                ],
                                Text(
                                  _formatClockTime(msg.createdAt),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isMine
                                        ? Colors.white70
                                        : colors.textMuted,
                                  ),
                                ),
                                if (isMine) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.done_all,
                                    size: 14,
                                    color: isSeenByOther
                                        ? const Color(0xFF38BDF8)
                                        : Colors.white70,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: isMine
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [
                          if (room.isGroup && !isMine)
                            Padding(
                              padding:
                                  const EdgeInsets.only(left: 34, bottom: 3),
                              child: Text(
                                msg.senderName,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                          Row(
                            mainAxisAlignment: isMine
                                ? MainAxisAlignment.end
                                : MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              if (!isMine) ...[
                                UserAvatar(radius: 12, avatarId: senderAvatar),
                                const SizedBox(width: 8),
                              ],
                              if (isMine && !msg.isDeleted)
                                IconButton(
                                  icon: Icon(
                                    Icons.add_reaction_outlined,
                                    size: 16,
                                    color: colors.textMuted.withValues(alpha: 0.6),
                                  ),
                                  tooltip: "React / Reply / Delete",
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _showMessageActions(msg),
                                ),
                              GestureDetector(
                                onLongPress: () => _showMessageActions(msg),
                                child: contentWidget,
                              ),
                              if (!isMine && !msg.isDeleted)
                                IconButton(
                                  icon: Icon(
                                    Icons.add_reaction_outlined,
                                    size: 16,
                                    color: colors.textMuted.withValues(alpha: 0.6),
                                  ),
                                  tooltip: "React / Reply",
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _showMessageActions(msg),
                                ),
                            ],
                          ),
                          if (reactionCounts.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(
                                top: 3,
                                left: isMine ? 0 : 34,
                              ),
                              child: Wrap(
                                spacing: 4,
                                children: reactionCounts.entries.map((entry) {
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => _showMessageActions(msg),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border:
                                            Border.all(color: colors.border),
                                      ),
                                      child: Text(
                                        entry.value > 1
                                            ? "${entry.key} ${entry.value}"
                                            : entry.key,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_replyingTo != null)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 3,
                    height: 34,
                    decoration: BoxDecoration(
                      color: kPrimaryColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "Replying to ${_replyingTo!.senderName}",
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: kPrimaryColor,
                          ),
                        ),
                        Text(
                          _messagePreviewLabel(_replyingTo!),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() => _replyingTo = null),
                  ),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: SafeArea(
              top: false,
              child: _isRecording
                  ? Row(
                      children: [
                        IconButton.filledTonal(
                          icon: const Icon(Icons.delete_outline,
                              color: kErrorColor),
                          onPressed: _cancelRecording,
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: kErrorColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Recording 0:${_recordSeconds.toString().padLeft(2, '0')}",
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: kErrorColor,
                          ),
                        ),
                        const Spacer(),
                        ElevatedButton.icon(
                          onPressed: _sendRecording,
                          icon: const Icon(Icons.send_rounded, size: 18),
                          label: const Text("Send Voice"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kPrimaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        IconButton.filledTonal(
                          icon: const Icon(Icons.mic_none_rounded,
                              color: kPrimaryColor),
                          tooltip: "Record voice message (saved in Firestore)",
                          onPressed: _startRecording,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              color: colors.surfaceMuted,
                              borderRadius: BorderRadius.circular(kRadiusPill),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  tooltip: "Emojis & Stickers",
                                  icon: Icon(
                                    (_showEmojiPicker || _showStickerPicker)
                                        ? Icons.keyboard_alt_outlined
                                        : Icons
                                            .sentiment_satisfied_alt_outlined,
                                    color:
                                        (_showEmojiPicker || _showStickerPicker)
                                            ? kPrimaryColor
                                            : colors.textMuted,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      if (_showEmojiPicker ||
                                          _showStickerPicker) {
                                        _showEmojiPicker = false;
                                        _showStickerPicker = false;
                                      } else {
                                        _showEmojiPicker = true;
                                        _showStickerPicker = false;
                                      }
                                    });
                                  },
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _controller,
                                    textInputAction: TextInputAction.send,
                                    onChanged: _handleTypingChanged,
                                    onSubmitted: (_) => _sendText(),
                                    decoration: const InputDecoration(
                                      hintText: "Write a message...",
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 12,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.attach_file,
                                    color: colors.textMuted,
                                  ),
                                  tooltip: "Send file or photo",
                                  onPressed: _pickAndSendFile,
                                ),
                                ValueListenableBuilder<bool>(
                                  valueListenable: _hasTextNotifier,
                                  builder: (context, hasText, _) {
                                    if (!hasText) return const SizedBox.shrink();
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 4),
                                      child: IconButton.filled(
                                        style: IconButton.styleFrom(
                                          backgroundColor: kPrimaryColor,
                                          foregroundColor: Colors.white,
                                        ),
                                        icon: const Icon(Icons.send, size: 18),
                                        onPressed: _sendText,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          if (_showEmojiPicker || _showStickerPicker)
            Container(
              color: colors.surface,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: colors.border)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ChoiceChip(
                          label: const Text("Emojis"),
                          avatar: const Icon(
                            Icons.sentiment_satisfied_alt_outlined,
                            size: 16,
                          ),
                          selected: _showEmojiPicker,
                          onSelected: (_) => setState(() {
                            _showEmojiPicker = true;
                            _showStickerPicker = false;
                          }),
                        ),
                        const SizedBox(width: 10),
                        ChoiceChip(
                          label: const Text("Stickers"),
                          avatar: const Icon(
                            Icons.sticky_note_2_outlined,
                            size: 16,
                          ),
                          selected: _showStickerPicker,
                          onSelected: (_) => setState(() {
                            _showEmojiPicker = false;
                            _showStickerPicker = true;
                          }),
                        ),
                      ],
                    ),
                  ),
                  if (_showEmojiPicker)
                    EmojiPickerPanel(
                      onEmojiSelected: _insertEmoji,
                      onBackspace: _handleBackspace,
                    )
                  else
                    StickerPickerPanel(onStickerSelected: _sendSticker),
                ],
              ),
            ),
        ],
      ),
        );
      },
    );
  }
}
