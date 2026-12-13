import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../components/filled_outline_button.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../models/chat.dart';
import '../../theme.dart';
import '../messages/message_screen.dart';

class PeopleTab extends StatefulWidget {
  const PeopleTab({
    super.key,
    this.searchQuery = '',
    required this.onChatUpdated,
    this.onOpenChat,
  });

  final String searchQuery;
  final VoidCallback onChatUpdated;
  final ValueChanged<Chat>? onOpenChat;

  @override
  State<PeopleTab> createState() => _PeopleTabState();
}

class _PeopleTabState extends State<PeopleTab> {
  bool _onlineOnly = false;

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
              child: people.isEmpty
                  ? Center(
                      child: Text(
                        "No contacts found",
                        style: TextStyle(color: colors.textMuted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        kSpaceMd,
                        kSpaceXs,
                        kSpaceMd,
                        kSpaceLg,
                      ),
                      itemCount: people.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final person = people[index];
                        return Material(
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
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
