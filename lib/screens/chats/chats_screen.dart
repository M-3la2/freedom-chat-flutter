import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../models/chat.dart';
import '../../services/firebase_chat_service.dart';
import '../../theme.dart';
import '../calls/calls_tab.dart';
import '../media/media_gallery_screen.dart';
import '../messages/cloud_chat_pane.dart';
import '../messages/message_screen.dart';
import '../people/people_tab.dart';
import '../profile/profile_tab.dart';
import '../settings/whatsapp_settings_dialog.dart';
import '../starred/starred_messages_pane.dart';
import '../stories/stories_widgets.dart';
import 'components/body.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  int _selectedIndex = 0;
  bool _isSearching = false;
  bool _showMoreSection = true;
  String _searchQuery = '';
  Chat? _selectedChat = chatsData.isNotEmpty ? chatsData.first : null;
  CloudChatroom? _selectedCloudRoom;
  final TextEditingController _searchController = TextEditingController();

  static const List<String> _titles = [
    "Chats",
    "People",
    "Calls",
    "Profile",
    "Media",
    "AI Assistant",
    "Archived",
    "Stories",
    "Starred",
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddContactDialog() {
    if (!FirebaseChatService.isReady || FirebaseChatService.currentUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Sign in with a Firebase account first to add a user."),
        ),
      );
      return;
    }

    final emailController = TextEditingController();
    String? errorMessage;
    bool isSearching = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> submitAddUser() async {
            final query = emailController.text.trim();
            if (query.isEmpty) {
              setDialogState(
                () => errorMessage = "Please enter the user's email or @username.",
              );
              return;
            }
            setDialogState(() {
              isSearching = true;
              errorMessage = null;
            });

            final found =
                await FirebaseChatService.findUserByEmailOrUsername(query);
            if (!dialogContext.mounted) return;

            if (found == null) {
              setDialogState(() {
                isSearching = false;
                errorMessage = "No user found for \"$query\".";
              });
              return;
            }

            await FirebaseChatService.sendFriendRequest(found);
            final room = await FirebaseChatService.getOrCreateChatroom(found);
            if (!dialogContext.mounted) return;
            Navigator.pop(dialogContext);

            if (mounted) {
              setState(() {
                _selectedCloudRoom = room;
                _selectedIndex = 0;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    "Added ${found.name} (${found.email}) and opened chat!",
                  ),
                ),
              );
            }
          }

          return AlertDialog(
            title: const Text("Add User"),
            content: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    "Enter the other user's phone number, email, or @username to add them and start chatting.",
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.of(dialogContext).textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: emailController,
                    autofocus: true,
                    keyboardType: TextInputType.text,
                    onSubmitted: (_) => isSearching ? null : submitAddUser(),
                    decoration: const InputDecoration(
                      labelText: "Phone, Email, or @username",
                      hintText: "e.g. +201012345678 or friend@gmail.com",
                      prefixIcon: Icon(Icons.person_search_outlined),
                    ),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: kErrorColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed:
                    isSearching ? null : () => Navigator.pop(dialogContext),
                child: const Text("Cancel"),
              ),
              ElevatedButton.icon(
                onPressed: isSearching ? null : submitAddUser,
                icon: isSearching
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.person_add_alt_1, size: 16),
                label: Text(isSearching ? "Adding..." : "Add User"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showCreateGroupDialog() {
    if (!FirebaseChatService.isReady || FirebaseChatService.currentUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Sign in with a Firebase account first to create a group."),
        ),
      );
      return;
    }

    final groupNameController = TextEditingController();
    final memberSearchController = TextEditingController();
    String selectedAvatar = 'ai_cyber_purple';
    String? customGroupPhotoPath;
    String? searchFeedback;
    final selectedUsers = <String, CloudUser>{};
    final usersStream = FirebaseChatService.watchAllUsers();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final canCreate = groupNameController.text.trim().isNotEmpty &&
              selectedUsers.length >= 2;

          return AlertDialog(
            title: const Text("Create Group"),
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
                            radius: 38,
                            avatarId: selectedAvatar,
                            filePath: customGroupPhotoPath,
                          ),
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
                                  final files = await FilePicker.pickFiles(
                                    type: FileType.image,
                                  );
                                  if (files.isNotEmpty &&
                                      files.first.path != null) {
                                    setDialogState(() {
                                      customGroupPhotoPath = files.first.path;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: kAiAvatars.take(8).map((preset) {
                        final isSel = customGroupPhotoPath == null &&
                            selectedAvatar == preset.id;
                        return InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => setDialogState(() {
                            selectedAvatar = preset.id;
                            customGroupPhotoPath = null;
                          }),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color:
                                    isSel ? kPrimaryColor : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: UserAvatar(radius: 16, avatarId: preset.id),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: groupNameController,
                      autofocus: true,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: const InputDecoration(
                        labelText: "Group Name *",
                        hintText: "e.g. DIS Project Team",
                        prefixIcon: Icon(Icons.groups_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: memberSearchController,
                            decoration: const InputDecoration(
                              labelText: "Add by phone, email, or @username",
                              hintText: "+2010..., user@gmail.com, or @ali",
                              prefixIcon: Icon(Icons.person_search_outlined),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () async {
                            final q = memberSearchController.text.trim();
                            if (q.isEmpty) return;
                            final found = await FirebaseChatService
                                .findUserByEmailOrUsername(q);
                            setDialogState(() {
                              if (found == null) {
                                searchFeedback =
                                    "No registered user found for \"$q\"";
                              } else if (selectedUsers.containsKey(found.uid)) {
                                searchFeedback =
                                    "${found.name} is already added";
                              } else {
                                selectedUsers[found.uid] = found;
                                memberSearchController.clear();
                                searchFeedback = null;
                              }
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kPrimaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                          ),
                          child: const Text("Add"),
                        ),
                      ],
                    ),
                    if (searchFeedback != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          searchFeedback!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: kErrorColor,
                          ),
                        ),
                      ),
                    if (selectedUsers.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: selectedUsers.values.map((u) {
                          return Chip(
                            avatar: UserAvatar(radius: 12, avatarId: u.avatarId),
                            label: Text(u.name),
                            onDeleted: () => setDialogState(
                              () => selectedUsers.remove(u.uid),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      "Available Users (select at least 2 members for a group)",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selectedUsers.length < 2
                            ? kWarninngColor
                            : kAccentOnlineColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 140,
                      child: StreamBuilder<List<CloudUser>>(
                        stream: usersStream,
                        builder: (context, snapshot) {
                          final users = (snapshot.data ?? const [])
                              .where((u) => !selectedUsers.containsKey(u.uid))
                              .toList();
                          if (users.isEmpty) {
                            return Center(
                              child: Text(
                                selectedUsers.isEmpty
                                    ? "No other users registered yet. Create more accounts to make a 3+ member group."
                                    : "All available users are already added above.",
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            );
                          }
                          return ListView.builder(
                            itemCount: users.length,
                            itemBuilder: (context, index) {
                              final u = users[index];
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: UserAvatar(
                                  radius: 18,
                                  avatarId: u.avatarId,
                                ),
                                title: Text(u.name),
                                subtitle: Text("${u.username} • ${u.email}"),
                                trailing: TextButton(
                                  onPressed: () => setDialogState(() {
                                    selectedUsers[u.uid] = u;
                                    searchFeedback = null;
                                  }),
                                  child: const Text("Add"),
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
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: !canCreate
                    ? null
                    : () async {
                        final name = groupNameController.text.trim();
                        final room =
                            await FirebaseChatService.createGroupChatroom(
                          groupName: name,
                          groupAvatar: selectedAvatar,
                          groupImagePath: customGroupPhotoPath,
                          members: selectedUsers.values.toList(),
                        );
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        if (room != null && mounted) {
                          setState(() {
                            _selectedCloudRoom = room;
                            _selectedIndex = 0;
                          });
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                ),
                child: const Text("Create Group"),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDesktopWorkspace(BuildContext context, AppColors colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget mainContent;
    if (_selectedIndex == 0 || _selectedIndex == 6) {
      final isArchivedView = _selectedIndex == 6;
      mainContent = Row(
        children: [
          SizedBox(
            width: 340,
            child: Body(
              key: ValueKey('chats_list_$isArchivedView'),
              searchQuery: _searchQuery,
              selectedChat: _selectedChat,
              selectedCloudRoom: _selectedCloudRoom,
              showInlineHeader: true,
              archivedOnly: isArchivedView,
              showLocalChats: false,
              onOpenArchived: () => setState(() => _selectedIndex = 6),
              onAddContact: _showAddContactDialog,
              onCreateGroup: _showCreateGroupDialog,
              onSearchChanged: (value) => setState(() => _searchQuery = value),
              onSelectChat: (chat) => setState(() {
                _selectedCloudRoom = null;
                _selectedChat = chat;
              }),
              onSelectCloudRoom: (room) => setState(() {
                _selectedCloudRoom = room;
              }),
            ),
          ),
          VerticalDivider(width: 1, color: colors.border),
          Expanded(
            child: _selectedCloudRoom != null
                ? CloudChatPane(
                    key: ValueKey(_selectedCloudRoom!.id),
                    chatroom: _selectedCloudRoom!,
                    showBackButton: false,
                    onRoomDeleted: () => setState(() {
                      _selectedCloudRoom = null;
                    }),
                  )
                : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isArchivedView
                              ? Icons.archive_outlined
                              : Icons.forum_outlined,
                          size: 48,
                          color: colors.textMuted.withValues(alpha: 0.45),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isArchivedView
                              ? "Select an archived conversation"
                              : "Select a conversation or open AI Assistant on the left",
                          style: TextStyle(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      );
    } else if (_selectedIndex == 4) {
      mainContent = const MediaGalleryPane();
    } else if (_selectedIndex == 5) {
      final aiChat =
          chatsData.isNotEmpty ? chatsData.first : createDefaultAiAssistantChat();
      mainContent = MessagesPane(
        chat: aiChat,
        showBackButton: false,
        onMessageActivity: () {
          if (mounted) setState(() {});
        },
      );
    } else if (_selectedIndex == 7) {
      mainContent = const StoriesTabPane();
    } else if (_selectedIndex == 8) {
      mainContent = StarredMessagesPane(
        onOpenRoom: (room) {
          setState(() {
            _selectedCloudRoom = room;
            _selectedIndex = 0;
          });
        },
      );
    } else {
      mainContent = Column(
        children: [
          Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: kSpaceLg),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: Row(
              children: [
                Text(
                  _titles[_selectedIndex],
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                ),
                const Spacer(),
                if (_selectedIndex == 1)
                  ElevatedButton.icon(
                    onPressed: _showAddContactDialog,
                    icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                    label: const Text("Add User"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _selectedIndex == 1
                ? PeopleTab(
                    searchQuery: _searchQuery,
                    onChatUpdated: () {
                      if (mounted) setState(() {});
                    },
                    onOpenChat: (chat) {
                      setState(() {
                        _selectedCloudRoom = null;
                        _selectedChat = chat;
                        _selectedIndex = 0;
                      });
                    },
                    onOpenCloudChat: (room) {
                      setState(() {
                        _selectedCloudRoom = room;
                        _selectedIndex = 0;
                      });
                    },
                  )
                : _selectedIndex == 2
                    ? const CallsTab()
                    : const ProfileTab(),
          ),
        ],
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            Container(
              width: 78,
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(right: BorderSide(color: colors.border)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: kPrimaryColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.forum_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _RailItem(
                    icon: Icons.chat_bubble_outline,
                    activeIcon: Icons.chat_bubble,
                    label: "Chats",
                    selected: _selectedIndex == 0,
                    onTap: () => setState(() => _selectedIndex = 0),
                  ),
                  const SizedBox(height: 8),
                  _RailItem(
                    icon: Icons.donut_large_outlined,
                    activeIcon: Icons.donut_large,
                    label: "Stories",
                    selected: _selectedIndex == 7,
                    onTap: () => setState(() => _selectedIndex = 7),
                  ),
                  const SizedBox(height: 8),
                  _RailItem(
                    icon: Icons.people_outline,
                    activeIcon: Icons.people,
                    label: "People",
                    selected: _selectedIndex == 1,
                    onTap: () => setState(() => _selectedIndex = 1),
                  ),
                  const SizedBox(height: 8),
                  _RailItem(
                    icon: Icons.call_outlined,
                    activeIcon: Icons.call,
                    label: "Calls",
                    selected: _selectedIndex == 2,
                    onTap: () => setState(() => _selectedIndex = 2),
                  ),
                  const SizedBox(height: 8),
                  _RailItem(
                    icon: Icons.photo_library_outlined,
                    activeIcon: Icons.photo_library,
                    label: "Media",
                    selected: _selectedIndex == 4,
                    onTap: () => setState(() => _selectedIndex = 4),
                  ),
                  const SizedBox(height: 8),
                  _RailItem(
                    icon: Icons.auto_awesome_outlined,
                    activeIcon: Icons.auto_awesome,
                    label: "AI",
                    selected: _selectedIndex == 5,
                    onTap: () => setState(() => _selectedIndex = 5),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () =>
                        setState(() => _showMoreSection = !_showMoreSection),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "More",
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            _showMoreSection
                                ? Icons.keyboard_arrow_down_rounded
                                : Icons.keyboard_arrow_right_rounded,
                            size: 14,
                            color: colors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_showMoreSection) ...[
                    const SizedBox(height: 4),
                    _RailItem(
                      icon: Icons.archive_outlined,
                      activeIcon: Icons.archive,
                      label: "Archive",
                      badgeCount: appState.archivedRooms.length,
                      selected: _selectedIndex == 6,
                      onTap: () => setState(() => _selectedIndex = 6),
                    ),
                    const SizedBox(height: 6),
                    _RailItem(
                      icon: Icons.star_outline_rounded,
                      activeIcon: Icons.star_rounded,
                      label: "Starred",
                      selected: _selectedIndex == 8,
                      onTap: () => setState(() => _selectedIndex = 8),
                    ),
                  ],
                  const Spacer(),
                  IconButton(
                    tooltip:
                        isDark ? "Switch to Light Mode" : "Switch to Dark Mode",
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      color: colors.textMuted,
                    ),
                    onPressed: () {
                      appState.setThemeMode(
                        isDark ? ThemeMode.light : ThemeMode.dark,
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Tooltip(
                    message: "Settings & Profile",
                    child: InkWell(
                      onTap: () => showWhatsAppSettingsDialog(context),
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _selectedIndex == 3
                                ? kPrimaryColor
                                : colors.border,
                            width: 2,
                          ),
                        ),
                        child: UserAvatar(
                          radius: 18,
                          avatarId: appState.avatarAsset,
                          filePath: appState.avatarFilePath,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            Expanded(child: mainContent),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileBody() {
    switch (_selectedIndex) {
      case 0:
        return Body(searchQuery: _searchQuery);
      case 1:
        return PeopleTab(
          searchQuery: _searchQuery,
          onChatUpdated: () {
            if (mounted) setState(() {});
          },
        );
      case 2:
        return const CallsTab();
      case 3:
        return const ProfileTab();
      case 4:
        return const MediaGalleryPane();
      case 5:
        final aiChat = chatsData.isNotEmpty
            ? chatsData.first
            : createDefaultAiAssistantChat();
        return MessagesPane(
          chat: aiChat,
          showBackButton: false,
          onMessageActivity: () {
            if (mounted) setState(() {});
          },
        );
      case 6:
        return Body(
          searchQuery: _searchQuery,
          archivedOnly: true,
          showLocalChats: false,
        );
      case 7:
        return const StoriesTabPane();
      case 8:
        return StarredMessagesPane(
          onOpenRoom: (room) {
            setState(() {
              _selectedCloudRoom = room;
              _selectedIndex = 0;
            });
          },
        );
      default:
        return Body(searchQuery: _searchQuery);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isWide = MediaQuery.of(context).size.width >= 840;

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        if (isWide) {
          return _buildDesktopWorkspace(context, colors);
        }

        return Scaffold(
          appBar: buildAppBar(colors),
          body: _buildMobileBody(),
          floatingActionButton: (_selectedIndex == 0 || _selectedIndex == 1)
              ? FloatingActionButton(
                  onPressed: _showAddContactDialog,
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                  elevation: 1,
                  tooltip: "Add user by email",
                  child: const Icon(Icons.person_add_alt_1_outlined),
                )
              : null,
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: buildBottomNavigationBar(),
          ),
        );
      },
    );
  }

  BottomNavigationBar buildBottomNavigationBar() {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: _selectedIndex < 4 ? _selectedIndex : 0,
      onTap: (value) {
        setState(() {
          _selectedIndex = value;
          _isSearching = false;
          _searchQuery = '';
          _searchController.clear();
        });
      },
      items: [
        const BottomNavigationBarItem(
          icon: Icon(Icons.chat_bubble_outline),
          activeIcon: Icon(Icons.chat_bubble),
          label: "Chats",
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.people_outline),
          activeIcon: Icon(Icons.people),
          label: "People",
        ),
        const BottomNavigationBarItem(
          icon: Icon(Icons.call_outlined),
          activeIcon: Icon(Icons.call),
          label: "Calls",
        ),
        BottomNavigationBarItem(
          icon: UserAvatar(
            radius: 13,
            avatarId: appState.avatarAsset,
            filePath: appState.avatarFilePath,
          ),
          label: "Profile",
        ),
      ],
    );
  }

  AppBar buildAppBar(AppColors colors) {
    final canSearch = _selectedIndex == 0 || _selectedIndex == 1;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBar(
      automaticallyImplyLeading: false,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: colors.border),
      ),
      title: _isSearching && canSearch
          ? TextField(
              controller: _searchController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: "Search...",
                border: InputBorder.none,
                filled: false,
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            )
          : Text(_titles[_selectedIndex]),
      actions: [
        if (canSearch)
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            tooltip: _isSearching ? "Close search" : "Search",
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchQuery = '';
                  _searchController.clear();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
        IconButton(
          tooltip: "Media, Links & Docs",
          icon: const Icon(Icons.photo_library_outlined),
          onPressed: () => setState(() => _selectedIndex = 4),
        ),
        IconButton(
          tooltip: "Archived chats",
          icon: const Icon(Icons.archive_outlined),
          onPressed: () => setState(() => _selectedIndex = 6),
        ),
        IconButton(
          tooltip: "Settings",
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => showWhatsAppSettingsDialog(context),
        ),
        IconButton(
          tooltip: isDark ? "Switch to Light Mode" : "Switch to Dark Mode",
          icon: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          ),
          onPressed: () {
            appState.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
          },
        ),
      ],
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 56,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? colors.selectedTile : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    selected ? activeIcon : icon,
                    size: 22,
                    color: selected ? kPrimaryColor : colors.textMuted,
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: -8,
                      top: -5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: kPrimaryColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          "$badgeCount",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? kPrimaryColor : colors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
