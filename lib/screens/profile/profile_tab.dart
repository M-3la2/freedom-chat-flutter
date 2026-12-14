import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../services/firebase_chat_service.dart';
import '../../theme.dart';
import '../signinOrSignUp/signin_or_signup_screen.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  static const List<String> _statusOptions = [
    "Online",
    "Away",
    "Busy",
    "Do Not Disturb",
    "In a meeting",
  ];

  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _bioController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _locationController;
  late final TextEditingController _statusController;
  late final TextEditingController _geminiKeyController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: appState.name);
    _usernameController = TextEditingController(text: appState.username);
    _bioController = TextEditingController(text: appState.bio);
    _phoneController = TextEditingController(text: appState.phone);
    _emailController = TextEditingController(text: appState.email);
    _locationController = TextEditingController(text: appState.location);
    _statusController = TextEditingController(text: appState.status);
    _geminiKeyController = TextEditingController(text: appState.geminiApiKey);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _locationController.dispose();
    _statusController.dispose();
    _geminiKeyController.dispose();
    super.dispose();
  }

  Future<void> _pickPhotoFromComputer() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final path = files.first.path;
    if (path != null) {
      appState.updateProfile(avatarFilePath: path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile photo updated")),
        );
      }
    }
  }

  void _showAvatarPicker() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(kDefaultPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Choose Profile Photo",
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: kDefaultPadding),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _pickPhotoFromComputer();
                },
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text("Upload Photo from Computer"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: kDefaultPadding),
              const Text("Or pick an AI avatar:"),
              const SizedBox(height: kDefaultPadding / 2),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: kAiAvatars.map((preset) {
                  return Tooltip(
                    message: preset.label,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () {
                        appState.updateProfile(
                          avatarAsset: preset.id,
                          clearAvatarFile: true,
                        );
                        Navigator.pop(context);
                      },
                      child: UserAvatar(
                        radius: 26,
                        avatarId: preset.id,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _saveProfile() {
    appState.updateProfile(
      name: _nameController.text.trim(),
      username: _usernameController.text.trim(),
      bio: _bioController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      location: _locationController.text.trim(),
      status: _statusController.text.trim(),
    );
    FirebaseChatService.syncCurrentUserProfile();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Profile saved (local & Firebase)")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(kSpaceLg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(kSpaceLg),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            UserAvatar(
                              radius: 52,
                              avatarId: appState.avatarAsset,
                              filePath: appState.avatarFilePath,
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Material(
                                color: kPrimaryColor,
                                shape: CircleBorder(
                                  side: BorderSide(
                                    color: colors.surface,
                                    width: 2.5,
                                  ),
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.camera_alt_outlined,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  tooltip: "Change profile photo",
                                  onPressed: _showAvatarPicker,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          appState.name.isEmpty ? "Your Name" : appState.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceMuted,
                            borderRadius: BorderRadius.circular(kRadiusPill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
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
                              Text(
                                "${appState.username} • ${appState.status}",
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: kSpaceMd),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(kSpaceLg),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Profile Details",
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: kSpaceMd),
                        _buildTextField(
                          controller: _nameController,
                          label: "Full Name",
                          icon: Icons.person_outline,
                          onChanged: (v) => appState.updateProfile(name: v),
                        ),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _usernameController,
                          label: "Username",
                          icon: Icons.alternate_email,
                          onChanged: (v) => appState.updateProfile(username: v),
                        ),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _bioController,
                          label: "Bio / About",
                          icon: Icons.info_outline,
                          maxLines: 2,
                          onChanged: (v) => appState.updateProfile(bio: v),
                        ),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _statusController,
                          label: "Status",
                          icon: Icons.radio_button_checked,
                          onChanged: (v) => appState.updateProfile(status: v),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _statusOptions.map((option) {
                            final selected = appState.status == option;
                            return ChoiceChip(
                              label: Text(option),
                              selected: selected,
                              selectedColor:
                                  kPrimaryColor.withValues(alpha: 0.16),
                              onSelected: (_) {
                                _statusController.text = option;
                                appState.updateProfile(status: option);
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _phoneController,
                          label: "Phone",
                          icon: Icons.phone_outlined,
                          onChanged: (v) => appState.updateProfile(phone: v),
                        ),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _emailController,
                          label: "Email",
                          icon: Icons.email_outlined,
                          onChanged: (v) => appState.updateProfile(email: v),
                        ),
                        const SizedBox(height: 12),
                        _buildTextField(
                          controller: _locationController,
                          label: "Location",
                          icon: Icons.location_on_outlined,
                          onChanged: (v) => appState.updateProfile(location: v),
                        ),
                        const SizedBox(height: kSpaceMd),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _saveProfile,
                            icon: const Icon(Icons.check_rounded, size: 20),
                            label: const Text("Save Profile"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kPrimaryColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(kRadiusMd),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: kSpaceMd),
                  Material(
                    color: colors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: colors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(kSpaceLg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Appearance",
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              avatar: const Icon(Icons.light_mode_outlined,
                                  size: 16),
                              label: const Text("Light"),
                              selected: appState.themeMode == ThemeMode.light,
                              onSelected: (_) =>
                                  appState.setThemeMode(ThemeMode.light),
                            ),
                            ChoiceChip(
                              avatar: const Icon(Icons.dark_mode_outlined,
                                  size: 16),
                              label: const Text("Dark"),
                              selected: appState.themeMode == ThemeMode.dark,
                              onSelected: (_) =>
                                  appState.setThemeMode(ThemeMode.dark),
                            ),
                            ChoiceChip(
                              avatar: const Icon(Icons.brightness_auto_outlined,
                                  size: 16),
                              label: const Text("System"),
                              selected: appState.themeMode == ThemeMode.system,
                              onSelected: (_) =>
                                  appState.setThemeMode(ThemeMode.system),
                            ),
                          ],
                        ),
                        const SizedBox(height: kSpaceLg),
                        Text(
                          "Preferences & Privacy",
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text("Notifications"),
                          subtitle: Text(
                            "Show alerts for incoming messages",
                            style: TextStyle(color: colors.textMuted),
                          ),
                          value: appState.notificationsEnabled,
                          activeThumbColor: kPrimaryColor,
                          onChanged: appState.setNotificationsEnabled,
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text("Show Active Status"),
                          subtitle: Text(
                            "Let others see when you are online",
                            style: TextStyle(color: colors.textMuted),
                          ),
                          value: appState.showActiveStatus,
                          activeThumbColor: kPrimaryColor,
                          onChanged: appState.setShowActiveStatus,
                        ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text("Read Receipts"),
                            subtitle: Text(
                              "Show seen checkmarks in chats",
                              style: TextStyle(color: colors.textMuted),
                            ),
                            value: appState.readReceiptsEnabled,
                            activeThumbColor: kPrimaryColor,
                            onChanged: appState.setReadReceiptsEnabled,
                          ),
                          const SizedBox(height: kSpaceMd),
                          Text(
                            "AI Smart Replies & Voice Understanding (Optional)",
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "Paste a Gemini API key to enable live AI replies that understand both text and recorded voice messages.",
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _geminiKeyController,
                            obscureText: true,
                            onChanged: appState.setGeminiApiKey,
                            decoration: InputDecoration(
                              labelText: "Gemini API Key",
                              hintText: "AIza...",
                              prefixIcon: const Icon(
                                Icons.auto_awesome,
                                color: kPrimaryColor,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: kSpaceLg),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                await FirebaseChatService.signOut();
                                if (!context.mounted) return;
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const SigninOrSignupScreen(),
                                  ),
                                  (_) => false,
                                );
                              },
                              icon: const Icon(Icons.logout, size: 18),
                              label: const Text("Sign Out"),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: kErrorColor,
                                side: const BorderSide(color: kErrorColor),
                                minimumSize: const Size(double.infinity, 46),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required ValueChanged<String> onChanged,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: kPrimaryColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
