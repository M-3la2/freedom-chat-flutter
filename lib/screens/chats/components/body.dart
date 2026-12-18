import 'package:material_ui/material_ui.dart';

import '../../../components/ai_avatar.dart';
import '../../../components/filled_outline_button.dart';
import '../../../constants.dart';
import '../../../models/app_state.dart';
import '../../../models/chat.dart';
import '../../../services/firebase_chat_service.dart';
import '../../../theme.dart';
import '../../messages/cloud_chat_pane.dart';
import '../../messages/message_screen.dart';
import 'chat_card.dart';

class Body extends StatefulWidget {
  const Body({
    super.key,
    this.searchQuery = '',
    this.selectedChat,
    this.selectedCloudRoom,
    this.onSelectChat,
    this.onSelectCloudRoom,
    this.onSearchChanged,
    this.showInlineHeader = false,
    this.archivedOnly = false,
    this.showLocalChats = true,
    this.onOpenArchived,
    this.onAddContact,
    this.onCreateGroup,
  });

  final String searchQuery;
  final Chat? selectedChat;
  final CloudChatroom? selectedCloudRoom;
  final ValueChanged<Chat>? onSelectChat;
  final ValueChanged<CloudChatroom>? onSelectCloudRoom;
  final ValueChanged<String>? onSearchChanged;
  final bool showInlineHeader;
  final bool archivedOnly;
  final bool showLocalChats;
  final VoidCallback? onOpenArchived;
  final VoidCallback? onAddContact;
  final VoidCallback? onCreateGroup;

  @override
  State<Body> createState() => _BodyState();
}

class _BodyState extends State<Body> {
  bool _showActiveOnly = false;
  late Stream<List<CloudChatroom>> _cloudRoomsStream;

  @override
  void initState() {
    super.initState();
    _cloudRoomsStream = FirebaseChatService.watchMyChatrooms();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final query = widget.searchQuery.trim().toLowerCase();
    final visibleChats = (!widget.showLocalChats || widget.archivedOnly)
        ? const <Chat>[]
        : chatsData.where((chat) {
            if (_showActiveOnly && !chat.isActive) return false;
            if (query.isNotEmpty &&
                !chat.name.toLowerCase().contains(query) &&
                !chat.lastMessage.toLowerCase().contains(query)) {
              return false;
            }
            return true;
          }).toList();

    return Container(
      color: colors.surface,
      child: Column(
        children: [
          if (widget.showInlineHeader)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
              child: Row(
                children: [
                  Text(
                    widget.archivedOnly ? "Archived" : "Messages",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                        ),
                  ),
                  const Spacer(),
                  if (!widget.archivedOnly && widget.onCreateGroup != null) ...[
                    IconButton.filledTonal(
                      icon: const Icon(Icons.group_add_outlined, size: 20),
                      tooltip: "Create group",
                      onPressed: widget.onCreateGroup,
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (!widget.archivedOnly && widget.onAddContact != null)
                    IconButton.filledTonal(
                      icon: const Icon(Icons.person_add_alt_1_outlined, size: 20),
                      tooltip: "Add user by email",
                      onPressed: widget.onAddContact,
                    ),
                ],
              ),
            ),
          if (widget.onSearchChanged != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
              child: TextField(
                onChanged: widget.onSearchChanged,
                decoration: InputDecoration(
                  hintText: "Search conversations...",
                  prefixIcon: Icon(Icons.search, size: 20, color: colors.textMuted),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kRadiusPill),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kRadiusPill),
                    borderSide: BorderSide(color: colors.border),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
            child: Row(
              children: [
                FillOutlineButton(
                  press: () => setState(() => _showActiveOnly = false),
                  text: "Recent Message",
                  isFilled: !_showActiveOnly,
                ),
                const SizedBox(width: 8),
                FillOutlineButton(
                  press: () => setState(() => _showActiveOnly = true),
                  text: "Active",
                  isFilled: _showActiveOnly,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.border),
          if (!widget.archivedOnly && widget.onOpenArchived != null) ...[
            InkWell(
              onTap: widget.onOpenArchived,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                child: Row(
                  children: [
                    Icon(
                      Icons.archive_outlined,
                      size: 19,
                      color: colors.textMuted,
                    ),
                    const SizedBox(width: 14),
                    Text(
                      "Archived",
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (appState.archivedRooms.isNotEmpty)
                      Text(
                        "${appState.archivedRooms.length}",
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: colors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: colors.border),
          ],
          Expanded(
            child: StreamBuilder<List<CloudChatroom>>(
              stream: _cloudRoomsStream,
              builder: (context, cloudSnap) {
                final myUid = FirebaseChatService.currentUid ?? '';
                final cloudRooms = (cloudSnap.data ?? const []).where((room) {
                  final isArchived = appState.archivedRooms.contains(room.id);
                  if (widget.archivedOnly != isArchived) return false;
                  if (query.isEmpty) return true;
                  return room
                          .displayName(myUid)
                          .toLowerCase()
                          .contains(query) ||
                      room.lastMessage.toLowerCase().contains(query);
                }).toList();

                if (cloudRooms.isEmpty && visibleChats.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        widget.archivedOnly
                            ? "No archived chats or groups yet.\nArchive any chat from its settings or archive button."
                            : "No conversations yet.\nClick + above to add a user by email!",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.textMuted, height: 1.5),
                      ),
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  children: [
                    if (cloudRooms.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                        child: Row(
                          children: [
                            Icon(
                              Icons.cloud_done_outlined,
                              size: 14,
                              color: colors.online,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "CLOUD CHATROOMS",
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...cloudRooms.map((room) {
                        final isSelected =
                            widget.selectedCloudRoom?.id == room.id;
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          child: Material(
                            color: isSelected
                                ? colors.selectedTile
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(kRadiusMd),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(kRadiusMd),
                              onTap: () {
                                if (widget.onSelectCloudRoom != null) {
                                  widget.onSelectCloudRoom!(room);
                                } else {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          CloudChatScreen(chatroom: room),
                                    ),
                                  );
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius:
                                      BorderRadius.circular(kRadiusMd),
                                  border: Border.all(
                                    color: isSelected
                                        ? kPrimaryColor.withValues(alpha: 0.35)
                                        : Colors.transparent,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    UserAvatar(
                                      radius: 24,
                                      avatarId: room.displayAvatar(myUid),
                                      imageBase64: room.groupImageBase64,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  room.displayName(myUid),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                    color: colors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: (room.isGroup
                                                          ? kPrimaryColor
                                                          : colors.online)
                                                      .withValues(alpha: 0.14),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  room.isGroup
                                                      ? "Group (${room.participants.length})"
                                                      : "Live",
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: room.isGroup
                                                        ? kPrimaryColor
                                                        : colors.online,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            room.lastMessage.isEmpty
                                                ? "Tap to start chatting"
                                                : room.lastMessage,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: colors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: Icon(
                                        widget.archivedOnly
                                            ? Icons.unarchive_outlined
                                            : Icons.archive_outlined,
                                        size: 17,
                                        color: colors.textMuted,
                                      ),
                                      tooltip: widget.archivedOnly
                                          ? "Unarchive"
                                          : "Archive",
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () {
                                        appState.toggleArchived(room.id);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      Divider(height: 16, color: colors.border),
                    ],
                    if (visibleChats.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              size: 14,
                              color: kPrimaryColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "AI ASSISTANT",
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    ...visibleChats.map(
                      (chat) => ChatCard(
                        chat: chat,
                        isSelected: widget.selectedCloudRoom == null &&
                            widget.selectedChat == chat,
                        press: () async {
                          if (widget.onSelectChat != null) {
                            widget.onSelectChat!(chat);
                            return;
                          }
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MessagesScreen(chat: chat),
                            ),
                          );
                          if (mounted) {
                            setState(() {});
                          }
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
