import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../components/filled_outline_button.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../models/chat.dart';
import '../../services/firebase_chat_service.dart';
import '../../theme.dart';
import '../messages/cloud_chat_pane.dart';
import '../messages/message_screen.dart';

class PeopleTab extends StatefulWidget {
  const PeopleTab({
    super.key,
    this.searchQuery = '',
    required this.onChatUpdated,
    this.onOpenChat,
    this.onOpenCloudChat,
  });

  final String searchQuery;
  final VoidCallback onChatUpdated;
  final ValueChanged<Chat>? onOpenChat;
  final ValueChanged<CloudChatroom>? onOpenCloudChat;

  @override
  State<PeopleTab> createState() => _PeopleTabState();
}

class _PeopleTabState extends State<PeopleTab> {
  bool _onlineOnly = false;
  final TextEditingController _addByEmailController = TextEditingController();

  @override
  void dispose() {
    _addByEmailController.dispose();
    super.dispose();
  }

  Future<void> _addUserByEmailOrUsername() async {
    final query = _addByEmailController.text.trim();
    if (query.isEmpty) return;
    final found = await FirebaseChatService.findUserByEmailOrUsername(query);
    if (!mounted) return;
    if (found == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("No user found for \"$query\"")),
      );
      return;
    }
    await FirebaseChatService.sendFriendRequest(found);
    _addByEmailController.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Friend request sent to ${found.name} (${found.email})")),
      );
    }
  }

  void _startCall(BuildContext context, Chat contact, {required bool isVideo}) {
    appState.addCall(
      name: contact.name,
      image: contact.image,
      isVideo: isVideo,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isVideo
              ? "Starting video call with ${contact.name}..."
              : "Calling ${contact.name}...",
        ),
      ),
    );
  }

  Future<void> _openChat(BuildContext context, Chat person) async {
    if (widget.onOpenChat != null) {
      widget.onOpenChat!(person);
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MessagesScreen(chat: person),
      ),
    );
    widget.onChatUpdated();
  }

  Future<void> _openCloudChat(BuildContext context, CloudUser user) async {
    final room = await FirebaseChatService.getOrCreateChatroom(user);
    if (!context.mounted) return;
    if (widget.onOpenCloudChat != null) {
      widget.onOpenCloudChat!(room);
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CloudChatScreen(chatroom: room),
      ),
    );
  }

  Widget _buildFirebaseDirectory(BuildContext context, AppColors colors) {
    if (!FirebaseChatService.isReady || FirebaseChatService.currentUid == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<CloudUser?>(
      stream: FirebaseChatService.watchCurrentUserDoc(),
      builder: (context, meSnap) {
        final myFriends = meSnap.data?.friends ?? const <String>[];
        return StreamBuilder<List<FriendRequestModel>>(
          stream: FirebaseChatService.watchIncomingRequests(),
          builder: (context, inSnap) {
            final incoming = inSnap.data ?? const [];
            return StreamBuilder<List<FriendRequestModel>>(
              stream: FirebaseChatService.watchOutgoingRequests(),
              builder: (context, outSnap) {
                final outgoingIds = (outSnap.data ?? const [])
                    .map((r) => r.toUid)
                    .toSet();
                return StreamBuilder<List<CloudUser>>(
                  stream: FirebaseChatService.watchAllUsers(),
                  builder: (context, usersSnap) {
                    final query = widget.searchQuery.trim().toLowerCase();
                    final users = (usersSnap.data ?? const []).where((u) {
                      if (_onlineOnly && !u.isOnline) return false;
                      if (query.isNotEmpty &&
                          !u.name.toLowerCase().contains(query) &&
                          !u.email.toLowerCase().contains(query) &&
                          !u.username.toLowerCase().contains(query)) {
                        return false;
                      }
                      return true;
                    }).toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Material(
                          color: colors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(kRadiusLg),
                            side: BorderSide(color: colors.border),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _addByEmailController,
                                    onSubmitted: (_) =>
                                        _addUserByEmailOrUsername(),
                                    decoration: const InputDecoration(
                                      labelText:
                                          "Add user by phone, email, or @username",
                                      hintText:
                                          "e.g. +201012345678, mo@gmail.com, or @mo",
                                      prefixIcon:
                                          Icon(Icons.person_search_outlined),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  onPressed: _addUserByEmailOrUsername,
                                  icon: const Icon(Icons.person_add_alt_1,
                                      size: 16),
                                  label: const Text("Add"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: kPrimaryColor,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (incoming.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              "Friend Requests (${incoming.length})",
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: kPrimaryColor,
                                  ),
                            ),
                          ),
                          ...incoming.map((req) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Material(
                                  color: colors.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(kRadiusLg),
                                    side: BorderSide(
                                      color: kPrimaryColor.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: ListTile(
                                    leading: UserAvatar(
                                      radius: 22,
                                      avatarId: req.fromAvatar,
                                    ),
                                    title: Text(
                                      req.fromName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: const Text("Sent you a friend request"),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ElevatedButton(
                                          onPressed: () async {
                                            await FirebaseChatService
                                                .acceptFriendRequest(req);
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    "Accepted ${req.fromName}! Chatroom created.",
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: kPrimaryColor,
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                          ),
                                          child: const Text("Accept"),
                                        ),
                                        const SizedBox(width: 6),
                                        OutlinedButton(
                                          onPressed: () => FirebaseChatService
                                              .declineFriendRequest(req),
                                          child: const Text("Decline"),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )),
                          const SizedBox(height: 12),
                        ],
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.cloud_done_outlined,
                                size: 16,
                                color: kPrimaryColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "Firebase Users (${users.length})",
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                        if (users.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Text(
                              "No other registered Firebase users yet. Sign up a second account to add & chat real-time!",
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.textMuted,
                              ),
                            ),
                          )
                        else
                          ...users.map((user) {
                            final isFriend = myFriends.contains(user.uid);
                            final isPending = outgoingIds.contains(user.uid);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: colors.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(kRadiusLg),
                                  side: BorderSide(color: colors.border),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: kSpaceMd,
                                    vertical: 6,
                                  ),
                                  leading: Stack(
                                    children: [
                                      UserAvatar(
                                        radius: 24,
                                        avatarId: user.avatarId,
                                      ),
                                      if (user.isOnline)
                                        Positioned(
                                          right: 0,
                                          bottom: 0,
                                          child: Container(
                                            height: 14,
                                            width: 14,
                                            decoration: BoxDecoration(
                                              color: colors.online,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: colors.surface,
                                                width: 2.5,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  title: Text(
                                    user.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  subtitle: Text(
                                    "${user.username} • ${user.email}",
                                    style: TextStyle(
                                      color: colors.textMuted,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (isFriend)
                                        ElevatedButton.icon(
                                          onPressed: () =>
                                              _openCloudChat(context, user),
                                          icon: const Icon(
                                            Icons.chat_bubble_outline,
                                            size: 16,
                                          ),
                                          label: const Text("Message"),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: kPrimaryColor,
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                          ),
                                        )
                                      else ...[
                                        if (isPending)
                                          const OutlinedButton(
                                            onPressed: null,
                                            child: Text("Requested"),
                                          )
                                        else
                                          ElevatedButton.icon(
                                            onPressed: () async {
                                              await FirebaseChatService
                                                  .sendFriendRequest(user);
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      "Friend request sent to ${user.name}",
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                            icon: const Icon(
                                              Icons.person_add_alt_1,
                                              size: 16,
                                            ),
                                            label: const Text("Add"),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: kPrimaryColor,
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                            ),
                                          ),
                                        const SizedBox(width: 6),
                                        IconButton.filledTonal(
                                          icon: const Icon(
                                            Icons.chat_bubble_outline,
                                            size: 18,
                                          ),
                                          tooltip: "Message directly",
                                          onPressed: () =>
                                              _openCloudChat(context, user),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            "AI Assistant",
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final query = widget.searchQuery.trim().toLowerCase();
    final people = chatsData.where((person) {
      if (_onlineOnly && !person.isActive) return false;
      if (query.isNotEmpty && !person.name.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                kSpaceMd,
                kSpaceMd,
                kSpaceMd,
                kSpaceSm + 4,
              ),
              child: Row(
                children: [
                  FillOutlineButton(
                    press: () => setState(() => _onlineOnly = false),
                    text: "All (${chatsData.length})",
                    isFilled: !_onlineOnly,
                  ),
                  const SizedBox(width: kSpaceSm),
                  FillOutlineButton(
                    press: () => setState(() => _onlineOnly = true),
                    text:
                        "Online (${chatsData.where((c) => c.isActive).length})",
                    isFilled: _onlineOnly,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  kSpaceMd,
                  kSpaceXs,
                  kSpaceMd,
                  kSpaceLg,
                ),
                children: [
                  _buildFirebaseDirectory(context, colors),
                  if (people.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Center(
                        child: Text(
                          "No contacts found",
                          style: TextStyle(color: colors.textMuted),
                        ),
                      ),
                    )
                  else
                    ...people.map((person) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: colors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(kRadiusLg),
                              side: BorderSide(color: colors.border),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: kSpaceMd,
                                vertical: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(kRadiusLg),
                              ),
                              leading: Stack(
                                children: [
                                  UserAvatar(
                                    radius: 24,
                                    avatarId: person.image,
                                    filePath: person.imageFilePath,
                                    fallbackAsset: person.image,
                                  ),
                                  if (person.isActive)
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        height: 14,
                                        width: 14,
                                        decoration: BoxDecoration(
                                          color: colors.online,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: colors.surface,
                                            width: 2.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              title: Text(
                                person.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Text(
                                person.isActive
                                    ? "Active now"
                                    : "Last seen ${person.time}",
                                style: TextStyle(
                                  color: person.isActive
                                      ? colors.online
                                      : colors.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton.filledTonal(
                                    icon: const Icon(
                                      Icons.chat_bubble_outline,
                                      size: 19,
                                    ),
                                    tooltip: "Message",
                                    onPressed: () => _openChat(context, person),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton.filledTonal(
                                    icon: const Icon(
                                      Icons.call_outlined,
                                      size: 19,
                                    ),
                                    tooltip: "Audio call",
                                    onPressed: () => _startCall(
                                      context,
                                      person,
                                      isVideo: false,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton.filledTonal(
                                    icon: const Icon(
                                      Icons.videocam_outlined,
                                      size: 19,
                                    ),
                                    tooltip: "Video call",
                                    onPressed: () => _startCall(
                                      context,
                                      person,
                                      isVideo: true,
                                    ),
                                  ),
                                ],
                              ),
                              onTap: () => _openChat(context, person),
                            ),
                          ),
                        )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
