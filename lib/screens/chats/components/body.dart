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

enum _ChatFilter { all, unread, favorites, groups }

class _BodyState extends State<Body> {
  _ChatFilter _filter = _ChatFilter.all;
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
            if (_filter == _ChatFilter.groups ||
                _filter == _ChatFilter.unread) {
              return false;
            }
            if (_filter == _ChatFilter.favorites && !chat.isPinned) {
              return false;
            }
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
                      tooltip: "Add user",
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
          if (!widget.archivedOnly)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FillOutlineButton(
                      press: () => setState(() => _filter = _ChatFilter.all),
                      text: "All",
                      isFilled: _filter == _ChatFilter.all,
                    ),
                    const SizedBox(width: 6),
                    FillOutlineButton(
                      press: () => setState(() => _filter = _ChatFilter.unread),
                      text: appState.unreadRooms.isEmpty
                          ? "Unread"
                          : "Unread ${appState.unreadRooms.length}",
                      isFilled: _filter == _ChatFilter.unread,
                    ),
                    const SizedBox(width: 6),
                    FillOutlineButton(
                      press: () =>
                          setState(() => _filter = _ChatFilter.favorites),
                      text: appState.favoriteRooms.isEmpty
                          ? "Favorites"
                          : "Favorites ${appState.favoriteRooms.length}",
                      isFilled: _filter == _ChatFilter.favorites,
                    ),
                    const SizedBox(width: 6),
                    FillOutlineButton(
                      press: () => setState(() => _filter = _ChatFilter.groups),
                      text: "Groups",
                      isFilled: _filter == _ChatFilter.groups,
                    ),
                  ],
                ),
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
                  if (!widget.archivedOnly) {
                    if (_filter == _ChatFilter.unread &&
                        !appState.unreadRooms.contains(room.id)) {
                      return false;
                    }
                    if (_filter == _ChatFilter.favorites &&
                        !appState.favoriteRooms.contains(room.id)) {
                      return false;
                    }
                    if (_filter == _ChatFilter.groups && !room.isGroup) {
                      return false;
                    }
                  }
                  if (query.isEmpty) return true;
                  return room
                          .displayName(myUid)
                          .toLowerCase()
                          .contains(query) ||
                      room.lastMessage.toLowerCase().contains(query);
                }).toList()
                  ..sort((a, b) {
                    final aPinned = appState.pinnedRooms.contains(a.id);
                    final bPinned = appState.pinnedRooms.contains(b.id);
                    if (aPinned != bPinned) return aPinned ? -1 : 1;
                    return b.updatedAt.compareTo(a.updatedAt);
                  });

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
                        final isPinned = appState.pinnedRooms.contains(room.id);
                        final isFavorite =
                            appState.favoriteRooms.contains(room.id);
                        final isUnread = appState.unreadRooms.contains(room.id);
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
                                appState.markRoomRead(room.id);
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
                                              if (isPinned) ...[
                                                Icon(
                                                  Icons.push_pin_rounded,
                                                  size: 13,
                                                  color: colors.textMuted,
                                                ),
                                                const SizedBox(width: 4),
                                              ],
                                              if (isFavorite) ...[
                                                const Icon(
                                                  Icons.favorite,
                                                  size: 13,
                                                  color: kErrorColor,
                                                ),
                                                const SizedBox(width: 4),
                                              ],
                                              Expanded(
                                                child: Text(
                                                  room.displayName(myUid),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: isUnread
                                                        ? FontWeight.w800
                                                        : FontWeight.w600,
                                                    color: colors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              if (isUnread) ...[
                                                Container(
                                                  width: 9,
                                                  height: 9,
                                                  margin: const EdgeInsets.only(
                                                      right: 6),
                                                  decoration:
                                                      const BoxDecoration(
                                                    color: kAccentOnlineColor,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              ],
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
                                              fontWeight: isUnread
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                              color: isUnread
                                                  ? colors.textPrimary
                                                  : colors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    PopupMenuButton<String>(
                                      icon: Icon(
                                        Icons.more_horiz,
                                        size: 18,
                                        color: colors.textMuted,
                                      ),
                                      tooltip: "Chat actions",
                                      padding: EdgeInsets.zero,
                                      onSelected: (action) {
                                        if (action == 'pin') {
                                          appState.togglePinned(room.id);
                                        } else if (action == 'fav') {
                                          appState.toggleFavorite(room.id);
                                        } else if (action == 'unread') {
                                          appState.toggleUnread(room.id);
                                        } else if (action == 'archive') {
                                          appState.toggleArchived(room.id);
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        PopupMenuItem(
                                          value: 'pin',
                                          child: Row(
                                            children: [
                                              Icon(
                                                isPinned
                                                    ? Icons.push_pin_outlined
                                                    : Icons.push_pin,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 10),
                                              Text(isPinned
                                                  ? "Unpin chat"
                                                  : "Pin chat"),
                                            ],
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'fav',
                                          child: Row(
                                            children: [
                                              Icon(
                                                isFavorite
                                                    ? Icons.favorite
                                                    : Icons.favorite_border,
                                                size: 18,
                                                color: isFavorite
                                                    ? kErrorColor
                                                    : null,
                                              ),
                                              const SizedBox(width: 10),
                                              Text(isFavorite
                                                  ? "Remove from Favorites"
                                                  : "Add to Favorites"),
                                            ],
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'unread',
                                          child: Row(
                                            children: [
                                              Icon(
                                                isUnread
                                                    ? Icons.mark_chat_read_outlined
                                                    : Icons.mark_chat_unread_outlined,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 10),
                                              Text(isUnread
                                                  ? "Mark as read"
                                                  : "Mark as unread"),
                                            ],
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'archive',
                                          child: Row(
                                            children: [
                                              Icon(
                                                widget.archivedOnly
                                                    ? Icons.unarchive_outlined
                                                    : Icons.archive_outlined,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 10),
                                              Text(widget.archivedOnly
                                                  ? "Unarchive"
                                                  : "Archive"),
                                            ],
                                          ),
                                        ),
                                      ],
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
