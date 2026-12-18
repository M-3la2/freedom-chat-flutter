import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../constants.dart';
import '../../../models/app_state.dart';
import '../../../models/chat.dart';
import '../../../models/chat_message.dart';
import '../../../models/chat_theme.dart';
import '../../../services/smart_reply_service.dart';
import '../../../services/storage_service.dart';
import '../../../theme.dart';
import 'chat_input_field.dart';
import 'message.dart';

class Body extends StatefulWidget {
  const Body({
    super.key,
    required this.chat,
    this.onMessageActivity,
    this.onTypingChanged,
    this.onUnblock,
  });

  final Chat chat;
  final VoidCallback? onMessageActivity;
  final ValueChanged<bool>? onTypingChanged;
  final VoidCallback? onUnblock;

  @override
  State<Body> createState() => _BodyState();
}

class _BodyState extends State<Body> {
  final ScrollController _scrollController = ScrollController();
  Timer? _replyTimer;
  bool _autoReplyEnabled = true;

  static const List<String> _quickReceiverRepliesEn = [
    "Sounds great! 👍",
    "On my way!",
    "Can we talk in 10 mins?",
    "Haha love that 😂",
    "Thanks a lot! 🙏",
    "Let me check and get back to you.",
    "Awesome, see you soon!",
    "Wait, tell me more!",
  ];

  static const List<String> _quickReceiverRepliesArEg = [
    "تمام أوي! 👍",
    "أنا في الطريق!",
    "ممكن نتكلم بعد 10 دقايق؟",
    "هههه جامدة أوي دي 😂",
    "تسلم يا كبير 🙏",
    "ثواني هبص وأرد عليك.",
    "يلا بينا، أشوفك قريب!",
    "استنى احكيلي أكتر!",
  ];

  static const Map<String, List<String>> _categorizedReceiverReplies = {
    "Friendly & Greetings": [
      "Hey! Good to hear from you 😊",
      "Doing great, how about you?",
      "Missed talking to you!",
      "Hope your day is going awesome!",
      "Always happy to chat with you!",
    ],
    "Agree & Confirm": [
      "Sounds great! 👍",
      "100% agree with you!",
      "Done! Already took care of it.",
      "Perfect, let's do it!",
      "Count me in!",
    ],
    "Questions & Follow-ups": [
      "What time works best for you?",
      "Can you send me more details?",
      "Where should we meet?",
      "Wait, tell me more about that!",
      "Do you need any help with it?",
    ],
    "Busy & Later": [
      "In a meeting right now, text you soon!",
      "Can we talk in 10 mins?",
      "Let me check and get back to you.",
      "I'll look at it tonight and reply!",
      "Driving right now, call you later!",
    ],
    "Reactions & Fun": [
      "Haha love that 😂",
      "No way!! Really?! 😮",
      "That's hilarious 🤣",
      "OMG that looks amazing 🔥",
      "You made my day! 🙌",
    ],
    "Thanks & Bye": [
      "Thanks a lot! 🙏",
      "Appreciate it so much!",
      "You're the best!",
      "Talk to you later, take care!",
      "Goodnight! Catch up tomorrow 🌙",
    ],
  };

  @override
  void dispose() {
    _replyTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _addReceiverMessage(ChatMessage message, String previewText) {
    setState(() {
      widget.chat.messages.add(message);
      widget.chat.lastMessage = previewText;
      widget.chat.time = "Just now";
      bumpChatToTop(widget.chat);
    });
    StorageService.saveAll();
    widget.onMessageActivity?.call();
    _scrollToBottom();
  }

  void _sendMessage(ChatMessage message, String previewText) {
    if (widget.chat.isBlocked) return;

    setState(() {
      widget.chat.messages.add(message);
      widget.chat.lastMessage = previewText;
      widget.chat.time = "Just now";
      bumpChatToTop(widget.chat);
    });
    StorageService.saveAll();
    widget.onMessageActivity?.call();
    _scrollToBottom();

    if (!_autoReplyEnabled || widget.chat.isMuted) return;

    _replyTimer?.cancel();
    widget.onTypingChanged?.call(true);
    _replyTimer = Timer(const Duration(milliseconds: 650), () async {
      if (!mounted) return;
      final replyText = await SmartReplyService.generateReply(
        chat: widget.chat,
        incomingMessage: message,
      );
      if (!mounted) return;
      widget.onTypingChanged?.call(false);
      if (widget.chat.isBlocked) return;
      _addReceiverMessage(
        ChatMessage(
          text: replyText,
          messageType: ChatMessageType.text,
          messageStatus: MessageStatus.viewed,
          isSender: false,
        ),
        replyText,
      );
    });
  }

  void _showAllQuickSendOptions() {
    final customController = TextEditingController();
    final isAr = widget.chat.replyLanguage == 'ar_eg';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (context, scrollController) => SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: kDefaultPadding,
              right: kDefaultPadding,
              top: kDefaultPadding,
              bottom: MediaQuery.of(context).viewInsets.bottom + kDefaultPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.flash_on, color: kPrimaryColor, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isAr ? "ردود سريعة تبعتها" : "Quick Messages to Send",
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: customController,
                        decoration: InputDecoration(
                          hintText: isAr
                              ? "اكتب رسالة سريعة..."
                              : "Type a quick message to send...",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        onSubmitted: (value) {
                          final text = value.trim();
                          if (text.isEmpty) return;
                          _sendMessage(
                            ChatMessage(
                              text: text,
                              messageType: ChatMessageType.text,
                              messageStatus: MessageStatus.viewed,
                              isSender: true,
                            ),
                            text,
                          );
                          Navigator.pop(context);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        final text = customController.text.trim();
                        if (text.isEmpty) return;
                        _sendMessage(
                          ChatMessage(
                            text: text,
                            messageType: ChatMessageType.text,
                            messageStatus: MessageStatus.viewed,
                            isSender: true,
                          ),
                          text,
                        );
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryColor,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text("Send"),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    children: _categorizedReceiverReplies.entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.key,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: kPrimaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: entry.value.map((reply) {
                                return ActionChip(
                                  label: Text(reply),
                                  onPressed: () {
                                    _sendMessage(
                                      ChatMessage(
                                        text: reply,
                                        messageType: ChatMessageType.text,
                                        messageStatus: MessageStatus.viewed,
                                        isSender: true,
                                      ),
                                      reply,
                                    );
                                    Navigator.pop(context);
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final brightness = Theme.of(context).brightness;
    final chatTheme = chatThemeById(appState.themeFor('ai_assistant'));
    final messages = widget.chat.messages;
    return Container(
      color: chatTheme.canvasFor(brightness),
      child: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(
                kSpaceMd,
                kSpaceMd,
                kSpaceMd,
                kSpaceMd,
              ),
              itemCount: messages.length,
              itemBuilder: (context, index) => Message(
                message: messages[index],
                senderImage: widget.chat.image,
                senderFilePath: widget.chat.imageFilePath,
              ),
            ),
          ),
          if (widget.chat.isBlocked)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(kSpaceMd),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    const Icon(Icons.block, color: kErrorColor, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "You blocked ${widget.chat.name}. Unblock to send messages.",
                        style: TextStyle(color: colors.textMuted),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        setState(() => widget.chat.isBlocked = false);
                        StorageService.saveAll();
                        widget.onUnblock?.call();
                        widget.onMessageActivity?.call();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                      ),
                      child: const Text("Unblock"),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Container(
              height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(
                top: BorderSide(color: colors.border),
              ),
            ),
            child: Row(
              children: [
                ActionChip(
                  avatar: Icon(
                    _autoReplyEnabled
                        ? Icons.auto_awesome
                        : Icons.auto_awesome_outlined,
                    size: 16,
                    color: _autoReplyEnabled ? kPrimaryColor : colors.textMuted,
                  ),
                  label: Text(
                    _autoReplyEnabled ? "Auto: ON" : "Auto: OFF",
                    style: const TextStyle(fontSize: 12),
                  ),
                  onPressed: () {
                    setState(() {
                      _autoReplyEnabled = !_autoReplyEnabled;
                    });
                  },
                ),
                const SizedBox(width: 6),
                ActionChip(
                  avatar: const Icon(
                    Icons.translate,
                    size: 15,
                    color: kPrimaryColor,
                  ),
                  label: Text(
                    widget.chat.replyLanguage == 'ar_eg'
                        ? "مصري"
                        : widget.chat.replyLanguage == 'en'
                            ? "EN"
                            : "Auto",
                    style: const TextStyle(fontSize: 12),
                  ),
                  onPressed: () {
                    setState(() {
                      if (widget.chat.replyLanguage == 'auto') {
                        widget.chat.replyLanguage = 'ar_eg';
                      } else if (widget.chat.replyLanguage == 'ar_eg') {
                        widget.chat.replyLanguage = 'en';
                      } else {
                        widget.chat.replyLanguage = 'auto';
                      }
                    });
                    StorageService.saveAll();
                  },
                ),
                const SizedBox(width: 6),
                ActionChip(
                  avatar: const Icon(
                    Icons.flash_on,
                    size: 16,
                    color: kPrimaryColor,
                  ),
                  label: Text(
                    widget.chat.replyLanguage == 'ar_eg'
                        ? "ردود سريعة"
                        : "Quick Replies",
                    style: const TextStyle(fontSize: 12),
                  ),
                  onPressed: _showAllQuickSendOptions,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final quickReplies = widget.chat.replyLanguage == 'ar_eg'
                          ? _quickReceiverRepliesArEg
                          : _quickReceiverRepliesEn;
                      return ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: quickReplies.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (context, index) {
                          final reply = quickReplies[index];
                          return ActionChip(
                            label: Text(
                              reply,
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () => _sendMessage(
                              ChatMessage(
                                text: reply,
                                messageType: ChatMessageType.text,
                                messageStatus: MessageStatus.viewed,
                                isSender: true,
                              ),
                              reply,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          ChatInputField(
            onSendText: (text) => _sendMessage(
              ChatMessage(
                text: text,
                messageType: ChatMessageType.text,
                messageStatus: MessageStatus.viewed,
                isSender: true,
              ),
              text,
            ),
            onSendVoice: (voice) => _sendMessage(
              ChatMessage(
                text: "",
                messageType: ChatMessageType.audio,
                messageStatus: MessageStatus.viewed,
                isSender: true,
                filePath: voice.path,
                audioDurationSeconds: voice.durationSeconds,
              ),
              "Voice message (${voice.durationSeconds}s)",
            ),
            onSendAttachment: (attachment) => _sendMessage(
              ChatMessage(
                text: "",
                messageType: attachment.isImage
                    ? ChatMessageType.image
                    : ChatMessageType.file,
                messageStatus: MessageStatus.viewed,
                isSender: true,
                filePath: attachment.path,
                fileName: attachment.name,
                fileSizeBytes: attachment.size,
              ),
              attachment.isImage
                  ? "Photo: ${attachment.name}"
                  : "File: ${attachment.name}",
            ),
            onSendSticker: (sticker) => _sendMessage(
              ChatMessage(
                text: sticker.id,
                messageType: ChatMessageType.sticker,
                messageStatus: MessageStatus.viewed,
                isSender: true,
                fileName: sticker.meaning,
              ),
              "Sticker: ${sticker.label}",
            ),
          ),
          ],
        ],
      ),
    );
  }
}
