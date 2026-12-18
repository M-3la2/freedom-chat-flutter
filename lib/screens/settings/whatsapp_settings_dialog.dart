import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../models/chat_theme.dart';
import '../../services/firebase_chat_service.dart';
import '../../services/storage_service.dart';
import '../../theme.dart';
import '../profile/profile_tab.dart';
import '../signinOrSignUp/signin_or_signup_screen.dart';

/// Opens a WhatsApp-style Settings modal when clicking the user avatar
void showWhatsAppSettingsDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (_) => const _WhatsAppSettingsDialog(),
  );
}

enum _SettingsSection {
  menu,
  account,
  privacy,
  chats,
  appearance,
  notifications,
  storage,
  help,
}

class _WhatsAppSettingsDialog extends StatefulWidget {
  const _WhatsAppSettingsDialog();

  @override
  State<_WhatsAppSettingsDialog> createState() =>
      _WhatsAppSettingsDialogState();
}

class _WhatsAppSettingsDialogState extends State<_WhatsAppSettingsDialog> {
  _SettingsSection _section = _SettingsSection.menu;
  String _search = '';
  bool _loadingStorage = false;
  int _photoCount = 0;
  int _docCount = 0;
  int _voiceCount = 0;
  int _totalBytes = 0;

  Future<void> _loadStorageStats() async {
    setState(() => _loadingStorage = true);
    try {
      final rooms = await FirebaseChatService.watchMyChatrooms().first;
      final items = await FirebaseChatService.fetchMediaItems(rooms);
      int photos = 0;
      int docs = 0;
      int voices = 0;
      int bytes = 0;
      for (final item in items) {
        bytes += item.storageBytes;
        if (item.kind == CloudMediaKind.photo ||
            item.kind == CloudMediaKind.video) {
          photos++;
        } else if (item.kind == CloudMediaKind.doc) {
          docs++;
        } else if (item.kind == CloudMediaKind.voice) {
          voices++;
        }
      }
      if (mounted) {
        setState(() {
          _photoCount = photos;
          _docCount = docs;
          _voiceCount = voices;
          _totalBytes = bytes;
          _loadingStorage = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingStorage = false);
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  String _titleFor(_SettingsSection s) => switch (s) {
        _SettingsSection.menu => 'Settings',
        _SettingsSection.account => 'Account & Profile',
        _SettingsSection.privacy => 'Privacy',
        _SettingsSection.chats => 'Chats & Themes',
        _SettingsSection.appearance => 'Appearance',
        _SettingsSection.notifications => 'Notifications',
        _SettingsSection.storage => 'Storage and data',
        _SettingsSection.help => 'Help and feedback',
      };

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          clipBehavior: Clip.antiAlias,
          child: Container(
            width: 500,
            height: 620,
            color: colors.canvas,
            child: Column(
              children: [
                // Top bar
                Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(bottom: BorderSide(color: colors.border)),
                  ),
                  child: Row(
                    children: [
                      if (_section != _SettingsSection.menu)
                        IconButton(
                          icon: const Icon(Icons.arrow_back_rounded, size: 20),
                          onPressed: () =>
                              setState(() => _section = _SettingsSection.menu),
                        )
                      else
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.pop(context),
                        ),
                      Expanded(
                        child: Text(
                          _titleFor(_section),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),

                // Content
                Expanded(
                  child: switch (_section) {
                    _SettingsSection.menu => _buildMainMenu(colors),
                    _SettingsSection.account => const ProfileTab(),
                    _SettingsSection.privacy => _buildPrivacy(colors),
                    _SettingsSection.chats => _buildChats(colors),
                    _SettingsSection.appearance => _buildAppearance(colors),
                    _SettingsSection.notifications =>
                        _buildNotifications(colors),
                    _SettingsSection.storage => _buildStorage(colors),
                    _SettingsSection.help => _buildHelp(colors),
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMainMenu(AppColors colors) {
    final q = _search.trim().toLowerCase();
    final rows = [
      (
        section: _SettingsSection.account,
        icon: Icons.key_outlined,
        title: 'Account',
        subtitle: 'Profile, bio, avatar, sign out',
      ),
      (
        section: _SettingsSection.privacy,
        icon: Icons.lock_outline,
        title: 'Privacy',
        subtitle: 'Last seen, active status, read receipts',
      ),
      (
        section: _SettingsSection.chats,
        icon: Icons.chat_bubble_outline,
        title: 'Chats',
        subtitle: 'Chat themes, font size, archive, AI key',
      ),
      (
        section: _SettingsSection.appearance,
        icon: Icons.palette_outlined,
        title: 'Appearance',
        subtitle: 'Light / Dark mode & wallpaper theme',
      ),
      (
        section: _SettingsSection.notifications,
        icon: Icons.notifications_none_rounded,
        title: 'Notifications',
        subtitle: 'Message & group alerts, sound, previews',
      ),
      (
        section: _SettingsSection.storage,
        icon: Icons.swap_vert_rounded,
        title: 'Storage and data',
        subtitle: 'Media usage, auto-download, low data calls',
      ),
      (
        section: _SettingsSection.help,
        icon: Icons.help_outline_rounded,
        title: 'Help and feedback',
        subtitle: 'Version info, live URL & GitHub',
      ),
    ].where((r) {
      if (q.isEmpty) return true;
      return r.title.toLowerCase().contains(q) ||
          r.subtitle.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Search bar
        TextField(
          onChanged: (v) => setState(() => _search = v),
          decoration: InputDecoration(
            hintText: "Search settings...",
            prefixIcon: Icon(Icons.search, size: 18, color: colors.textMuted),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colors.border),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // User Profile Card
        Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            leading: UserAvatar(
              radius: 26,
              avatarId: appState.avatarAsset,
              filePath: appState.avatarFilePath,
            ),
            title: Text(
              appState.name,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            subtitle: Text(
              "${appState.username} • ${appState.email}",
              style: TextStyle(fontSize: 12.5, color: colors.textMuted),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => setState(() => _section = _SettingsSection.account),
          ),
        ),
        const SizedBox(height: 14),

        // Grouped settings list
        Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: List.generate(rows.length, (i) {
              final r = rows[i];
              return Column(
                children: [
                  ListTile(
                    leading: Icon(r.icon, size: 21, color: colors.textPrimary),
                    title: Text(
                      r.title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      r.subtitle,
                      style: TextStyle(fontSize: 12, color: colors.textMuted),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      size: 19,
                      color: colors.textMuted,
                    ),
                    onTap: () {
                      setState(() => _section = r.section);
                      if (r.section == _SettingsSection.storage) {
                        _loadStorageStats();
                      }
                    },
                  ),
                  if (i < rows.length - 1)
                    Divider(height: 1, indent: 54, color: colors.border),
                ],
              );
            }),
          ),
        ),
        const SizedBox(height: 14),

        // Sign Out button
        OutlinedButton.icon(
          onPressed: () async {
            await FirebaseChatService.signOut();
            if (!mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const SigninOrSignupScreen()),
              (_) => false,
            );
          },
          icon: const Icon(Icons.logout_rounded, size: 18, color: kErrorColor),
          label: const Text("Sign Out", style: TextStyle(color: kErrorColor)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: kErrorColor),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildPrivacy(AppColors colors) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SettingsCard(
          colors: colors,
          children: [
            ListTile(
              title: const Text("Last seen & online"),
              subtitle: Text(appState.lastSeenVisibility),
              trailing: DropdownButton<String>(
                value: appState.lastSeenVisibility,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'Everyone', child: Text('Everyone')),
                  DropdownMenuItem(
                      value: 'My contacts', child: Text('My contacts')),
                  DropdownMenuItem(value: 'Nobody', child: Text('Nobody')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  appState.updateSettings(() => appState.lastSeenVisibility = v);
                },
              ),
            ),
            Divider(height: 1, color: colors.border),
            ListTile(
              title: const Text("Profile photo"),
              subtitle: Text(appState.profilePhotoVisibility),
              trailing: DropdownButton<String>(
                value: appState.profilePhotoVisibility,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'Everyone', child: Text('Everyone')),
                  DropdownMenuItem(
                      value: 'My contacts', child: Text('My contacts')),
                  DropdownMenuItem(value: 'Nobody', child: Text('Nobody')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  appState
                      .updateSettings(() => appState.profilePhotoVisibility = v);
                },
              ),
            ),
            Divider(height: 1, color: colors.border),
            SwitchListTile(
              title: const Text("Show active status"),
              subtitle: const Text("Let others see when you're online"),
              value: appState.showActiveStatus,
              activeThumbColor: kPrimaryColor,
              onChanged: (v) =>
                  appState.updateSettings(() => appState.showActiveStatus = v),
            ),
            Divider(height: 1, color: colors.border),
            SwitchListTile(
              title: const Text("Read receipts (✓✓)"),
              subtitle: const Text("Show blue double-ticks when messages are read"),
              value: appState.readReceiptsEnabled,
              activeThumbColor: kPrimaryColor,
              onChanged: (v) => appState
                  .updateSettings(() => appState.readReceiptsEnabled = v),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildChats(AppColors colors) {
    final keyController = TextEditingController(text: appState.geminiApiKey);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          "Default Chat Theme",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        _ChatThemePickerGrid(
          selectedId: appState.defaultChatTheme,
          onSelect: (id) => appState.setChatTheme(null, id),
        ),
        const SizedBox(height: 16),
        _SettingsCard(
          colors: colors,
          children: [
            ListTile(
              title: const Text("Font size"),
              trailing: DropdownButton<String>(
                value: appState.chatFontSize,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'Small', child: Text('Small')),
                  DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                  DropdownMenuItem(value: 'Large', child: Text('Large')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  appState.updateSettings(() => appState.chatFontSize = v);
                },
              ),
            ),
            Divider(height: 1, color: colors.border),
            SwitchListTile(
              title: const Text("Enter is send"),
              subtitle: const Text("Pressing Enter sends your message"),
              value: appState.enterToSend,
              activeThumbColor: kPrimaryColor,
              onChanged: (v) =>
                  appState.updateSettings(() => appState.enterToSend = v),
            ),
            Divider(height: 1, color: colors.border),
            SwitchListTile(
              title: const Text("Keep chats archived"),
              subtitle:
                  const Text("Archived chats stay archived on new messages"),
              value: appState.keepChatsArchived,
              activeThumbColor: kPrimaryColor,
              onChanged: (v) =>
                  appState.updateSettings(() => appState.keepChatsArchived = v),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SettingsCard(
          colors: colors,
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "Gemini AI API Key",
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: keyController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      hintText: "Paste Gemini API Key...",
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {
                      appState.setGeminiApiKey(keyController.text.trim());
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Gemini API key saved!")),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimaryColor,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text("Save Key"),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAppearance(AppColors colors) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          "App Mode",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        _SettingsCard(
          colors: colors,
          children: [
            for (final mode in [
              (ThemeMode.light, 'Light', Icons.light_mode_outlined),
              (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
              (ThemeMode.system, 'System', Icons.brightness_auto_outlined),
            ]) ...[
              ListTile(
                leading: Icon(mode.$3, size: 20),
                title: Text(mode.$2),
                trailing: appState.themeMode == mode.$1
                    ? const Icon(Icons.check_circle, color: kPrimaryColor)
                    : Icon(Icons.circle_outlined, color: colors.border),
                onTap: () => appState.setThemeMode(mode.$1),
              ),
              if (mode.$1 != ThemeMode.system)
                Divider(height: 1, color: colors.border),
            ],
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          "Default Chat Theme & Wallpaper",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        _ChatThemePickerGrid(
          selectedId: appState.defaultChatTheme,
          onSelect: (id) => appState.setChatTheme(null, id),
        ),
      ],
    );
  }

  Widget _buildNotifications(AppColors colors) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SettingsCard(
          colors: colors,
          children: [
            SwitchListTile(
              title: const Text("Message notifications"),
              subtitle: const Text("Show notifications for new 1-to-1 messages"),
              value: appState.notificationsEnabled,
              activeThumbColor: kPrimaryColor,
              onChanged: (v) => appState
                  .updateSettings(() => appState.notificationsEnabled = v),
            ),
            Divider(height: 1, color: colors.border),
            SwitchListTile(
              title: const Text("Group notifications"),
              subtitle: const Text("Show notifications for group messages"),
              value: appState.groupNotifications,
              activeThumbColor: kPrimaryColor,
              onChanged: (v) => appState
                  .updateSettings(() => appState.groupNotifications = v),
            ),
            Divider(height: 1, color: colors.border),
            SwitchListTile(
              title: const Text("Show previews"),
              subtitle: const Text("Display message text inside notifications"),
              value: appState.showMessagePreviews,
              activeThumbColor: kPrimaryColor,
              onChanged: (v) => appState
                  .updateSettings(() => appState.showMessagePreviews = v),
            ),
            Divider(height: 1, color: colors.border),
            SwitchListTile(
              title: const Text("Notification sound"),
              subtitle: const Text("Play sound for incoming messages & calls"),
              value: appState.notificationSound,
              activeThumbColor: kPrimaryColor,
              onChanged: (v) =>
                  appState.updateSettings(() => appState.notificationSound = v),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStorage(AppColors colors) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SettingsCard(
          colors: colors,
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: _loadingStorage
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.cloud_done_outlined,
                                color: kPrimaryColor),
                            const SizedBox(width: 8),
                            const Text(
                              "Cloud Media Storage",
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              _formatBytes(_totalBytes),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: kPrimaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "Photos & Videos: $_photoCount  •  Docs: $_docCount  •  Voice notes: $_voiceCount",
                          style:
                              TextStyle(fontSize: 12.5, color: colors.textMuted),
                        ),
                      ],
                    ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _SettingsCard(
          colors: colors,
          children: [
            SwitchListTile(
              title: const Text("Auto-download photos"),
              value: appState.autoDownloadPhotos,
              activeThumbColor: kPrimaryColor,
              onChanged: (v) => appState
                  .updateSettings(() => appState.autoDownloadPhotos = v),
            ),
            Divider(height: 1, color: colors.border),
            SwitchListTile(
              title: const Text("Auto-download files & docs"),
              value: appState.autoDownloadFiles,
              activeThumbColor: kPrimaryColor,
              onChanged: (v) =>
                  appState.updateSettings(() => appState.autoDownloadFiles = v),
            ),
            Divider(height: 1, color: colors.border),
            SwitchListTile(
              title: const Text("Use less data for calls"),
              subtitle: const Text("Optimize WebRTC bandwidth on slow networks"),
              value: appState.lowDataCalls,
              activeThumbColor: kPrimaryColor,
              onChanged: (v) =>
                  appState.updateSettings(() => appState.lowDataCalls = v),
            ),
          ],
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () {
            StorageService.saveAll();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Local cache synced & refreshed!")),
            );
          },
          icon: const Icon(Icons.cleaning_services_outlined, size: 18),
          label: const Text("Refresh Local Cache"),
        ),
      ],
    );
  }

  Widget _buildHelp(AppColors colors) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SettingsCard(
          colors: colors,
          children: const [
            ListTile(
              leading: Icon(Icons.info_outline),
              title: Text("Freedom Chat"),
              subtitle: Text("Version 2.0 • Distributed Real-Time Messaging"),
            ),
            Divider(height: 1),
            ListTile(
              leading: Icon(Icons.public),
              title: Text("Live Web App"),
              subtitle: Text("https://chat-app-52efd.firebaseapp.com"),
            ),
            Divider(height: 1),
            ListTile(
              leading: Icon(Icons.code_rounded),
              title: Text("GitHub Repository"),
              subtitle: Text("github.com/M-3la2/freedom-chat-flutter"),
            ),
          ],
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.colors, required this.children});

  final AppColors colors;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _ChatThemePickerGrid extends StatelessWidget {
  const _ChatThemePickerGrid({
    required this.selectedId,
    required this.onSelect,
  });

  final String selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: kChatThemes.map((preset) {
        final isSelected = selectedId == preset.id;
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => onSelect(preset.id),
          child: Container(
            width: 140,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: preset.canvasFor(brightness),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? preset.swatch : Colors.grey.withValues(alpha: 0.3),
                width: isSelected ? 2.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: preset.swatch,
                        shape: BoxShape.circle,
                      ),
                      child: isSelected
                          ? const Icon(Icons.check,
                              size: 12, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        preset.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    width: 48,
                    height: 12,
                    decoration: BoxDecoration(
                      color: preset.sentBubble,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 40,
                    height: 10,
                    decoration: BoxDecoration(
                      color: preset.receivedFor(brightness),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
