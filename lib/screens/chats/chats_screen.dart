import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../models/chat.dart';
import '../../models/chat_message.dart';
import '../../services/storage_service.dart';
import '../../theme.dart';
import '../calls/calls_tab.dart';
import '../messages/message_screen.dart';
import '../people/people_tab.dart';
import '../profile/profile_tab.dart';
import 'components/body.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  int _selectedIndex = 0;
  bool _isSearching = false;
  String _searchQuery = '';
  Chat? _selectedChat = chatsData.isNotEmpty ? chatsData.first : null;
  final TextEditingController _searchController = TextEditingController();

  static const List<String> _titles = [
    "Chats",
    "People",
    "Calls",
    "Profile",
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _pickUnusedAiAvatarId() {
    final used = chatsData.map((c) => c.image).toSet();
    for (final preset in kAiAvatars) {
      if (!used.contains(preset.id)) {
        return preset.id;
      }
    }
    return kAiAvatars[chatsData.length % kAiAvatars.length].id;
  }

  void _showAddContactDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final bioController = TextEditingController();
    bool isActive = true;
    String selectedAvatarId = _pickUnusedAiAvatarId();
    String? customPhotoPath;
    String selectedPersonality = 'Friendly';
    String selectedLanguage = 'auto';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("New Contact"),
          content: SizedBox(
            width: 420,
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
                          avatarId: selectedAvatarId,
                          filePath: customPhotoPath,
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
                              tooltip: "Upload photo from computer",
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
                                    customPhotoPath = files.first.path;
                                  });
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: kAiAvatars.map((preset) {
                      final isSelected = customPhotoPath == null &&
                          selectedAvatarId == preset.id;
                      return Tooltip(
                        message: preset.label,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: () => setDialogState(() {
                            selectedAvatarId = preset.id;
                            customPhotoPath = null;
                          }),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? kPrimaryColor
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: UserAvatar(
                              radius: 17,
                              avatarId: preset.id,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: "Contact Name *",
                      hintText: "e.g. Sarah Ahmed",
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: "Phone Number",
                      hintText: "e.g. +20 10 1234 5678",
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: bioController,
                    decoration: const InputDecoration(
                      labelText: "Bio / About (optional)",
                      hintText: "e.g. Best friend, Designer...",
                      prefixIcon: Icon(Icons.info_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Reply Language",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text("Auto"),
                        selected: selectedLanguage == 'auto',
                        onSelected: (_) =>
                            setDialogState(() => selectedLanguage = 'auto'),
                      ),
                      ChoiceChip(
                        label: const Text("مصري"),
                        selected: selectedLanguage == 'ar_eg',
                        onSelected: (_) =>
                            setDialogState(() => selectedLanguage = 'ar_eg'),
                      ),
                      ChoiceChip(
                        label: const Text("English"),
                        selected: selectedLanguage == 'en',
                        onSelected: (_) =>
                            setDialogState(() => selectedLanguage = 'en'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Personality",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: ['Friendly', 'Funny', 'Professional', 'Tech-savvy']
                        .map((p) => ChoiceChip(
                              label: Text(p),
                              selected: selectedPersonality == p,
                              onSelected: (_) => setDialogState(
                                () => selectedPersonality = p,
                              ),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text("Online now"),
                    value: isActive,
                    activeThumbColor: kPrimaryColor,
                    onChanged: (v) => setDialogState(() => isActive = v),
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
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                final phone = phoneController.text.trim();
                final bio = bioController.text.trim();
                final newChat = Chat(
                  name: name,
                  lastMessage: selectedLanguage == 'ar_eg'
                      ? "أهلاً! اتوصلنا خلاص 😊"
                      : "Say hello to $name!",
                  image: selectedAvatarId,
                  imageFilePath: customPhotoPath,
                  phone: phone.isNotEmpty ? phone : '+20 10 0000 0000',
                  bio: bio.isNotEmpty ? bio : 'Available on Freedom Chat',
                  personality: selectedPersonality,
                  replyLanguage: selectedLanguage,
                  time: "Just now",
                  isActive: isActive,
                  messages: [
                    ChatMessage(
                      text: selectedLanguage == 'ar_eg'
                          ? "أهلاً بيك! أنا $name 😊"
                          : "Hey! You're now connected with $name.",
                      messageType: ChatMessageType.text,
                      messageStatus: MessageStatus.viewed,
                      isSender: false,
                    ),
                  ],
                );
                setState(() {
                  chatsData.insert(0, newChat);
                  sortChatsByPinned();
                  _selectedChat = newChat;
                });
                StorageService.saveAll();
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text("Add Contact"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopWorkspace(BuildContext context, AppColors colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget mainContent;
    if (_selectedIndex == 0) {
      mainContent = Row(
        children: [
          SizedBox(
            width: 340,
            child: Body(
              searchQuery: _searchQuery,
              selectedChat: _selectedChat,
              showInlineHeader: true,
              onAddContact: _showAddContactDialog,
              onSearchChanged: (value) => setState(() => _searchQuery = value),
              onSelectChat: (chat) => setState(() => _selectedChat = chat),
            ),
          ),
          VerticalDivider(width: 1, color: colors.border),
          Expanded(
            child: _selectedChat != null
                ? MessagesPane(
                    chat: _selectedChat!,
                    showBackButton: false,
                    onMessageActivity: () {
                      if (mounted) setState(() {});
                    },
                    onChatDeleted: () {
                      setState(() {
                        chatsData.remove(_selectedChat);
                        _selectedChat =
                            chatsData.isNotEmpty ? chatsData.first : null;
                      });
                      StorageService.saveAll();
                    },
                  )
                : Center(
                    child: Text(
                      "Select a conversation to start messaging",
                      style: TextStyle(color: colors.textMuted),
                    ),
                  ),
          ),
        ],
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
                    label: const Text("Add Contact"),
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
                        _selectedChat = chat;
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
                    message: "Profile",
                    child: InkWell(
                      onTap: () => setState(() => _selectedIndex = 3),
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
                  tooltip: "Add new contact",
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
      currentIndex: _selectedIndex,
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
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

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
          width: 54,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? colors.selectedTile : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? activeIcon : icon,
                size: 22,
                color: selected ? kPrimaryColor : colors.textMuted,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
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
