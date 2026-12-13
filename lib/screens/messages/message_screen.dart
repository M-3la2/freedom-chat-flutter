import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../models/chat.dart';
import '../../services/storage_service.dart';
import '../../theme.dart';
import 'components/body.dart';
import 'components/contact_profile_sheet.dart';

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key, required this.chat});

  final Chat chat;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: MessagesPane(
          chat: chat,
          showBackButton: true,
          onChatDeleted: () {
            chatsData.remove(chat);
            StorageService.saveAll();
            Navigator.pop(context);
          },
        ),
      ),
    );
  }
}

class MessagesPane extends StatefulWidget {
  const MessagesPane({
    super.key,
    required this.chat,
    this.showBackButton = false,
    this.onMessageActivity,
    this.onChatDeleted,
  });

  final Chat chat;
  final bool showBackButton;
  final VoidCallback? onMessageActivity;
  final VoidCallback? onChatDeleted;

  @override
  State<MessagesPane> createState() => _MessagesPaneState();
}

class _MessagesPaneState extends State<MessagesPane> {
  bool _isTyping = false;

  void _openContactProfile() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => ContactProfileSheet(
        chat: widget.chat,
        onUpdated: () {
          StorageService.saveAll();
          if (mounted) setState(() {});
          widget.onMessageActivity?.call();
        },
        onDeleted: () {
          widget.onChatDeleted?.call();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final chat = widget.chat;

    return Column(
      children: [
        Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(
              bottom: BorderSide(color: colors.border),
            ),
          ),
          child: Row(
            children: [
              if (widget.showBackButton) ...[
                const BackButton(),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: InkWell(
                  onTap: _openContactProfile,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: Row(
                      children: [
                        Stack(
                          children: [
                            UserAvatar(
                              radius: 20,
                              avatarId: chat.image,
                              filePath: chat.imageFilePath,
                              fallbackAsset: chat.image,
                            ),
                            if (chat.isActive && !chat.isBlocked)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    color: colors.online,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: colors.surface,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      chat.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (chat.isMuted) ...[
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.notifications_off_outlined,
                                      size: 14,
                                      color: colors.textMuted,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                chat.isBlocked
                                    ? "Blocked"
                                    : _isTyping
                                        ? "Typing..."
                                        : (chat.isActive
                                            ? "Active now • Tap for profile"
                                            : "Active ${chat.time} • Tap for profile"),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: chat.isBlocked
                                      ? kErrorColor
                                      : (_isTyping
                                          ? kPrimaryColor
                                          : (chat.isActive
                                              ? colors.online
                                              : colors.textMuted)),
                                  fontWeight: FontWeight.w500,
                                ),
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
                onPressed: chat.isBlocked
                    ? null
                    : () {
                        appState.addCall(
                          name: chat.name,
                          image: chat.image,
                          isVideo: false,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Calling ${chat.name}...")),
                        );
                      },
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                icon: const Icon(Icons.videocam_outlined, size: 20),
                tooltip: "Video call",
                onPressed: chat.isBlocked
                    ? null
                    : () {
                        appState.addCall(
                          name: chat.name,
                          image: chat.image,
                          isVideo: true,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content:
                                Text("Starting video call with ${chat.name}..."),
                          ),
                        );
                      },
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                icon: const Icon(Icons.info_outline, size: 20),
                tooltip: "Contact profile & controls",
                onPressed: _openContactProfile,
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
        Expanded(
          child: Body(
            key: ValueKey(chat),
            chat: chat,
            onMessageActivity: widget.onMessageActivity,
            onTypingChanged: (typing) {
              if (mounted) setState(() => _isTyping = typing);
            },
            onUnblock: () {
              if (mounted) setState(() {});
            },
          ),
        ),
      ],
    );
  }
}
