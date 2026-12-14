import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../components/primary_button.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../services/firebase_chat_service.dart';
import '../../theme.dart';
import '../chats/chats_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _bioController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();

  String _selectedAvatarId = findAiAvatarById(appState.avatarAsset) != null
      ? appState.avatarAsset
      : kAiAvatars.first.id;
  String? _selectedFilePath;

  @override
  void dispose() {
    _bioController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickPhotoFromComputer() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final path = files.first.path;
    if (path != null) {
      setState(() {
        _selectedFilePath = path;
      });
    }
  }

  void _saveAndContinue() {
    final bio = _bioController.text.trim();
    final phone = _phoneController.text.trim();
    final location = _locationController.text.trim();

    appState.updateProfile(
      bio: bio.isNotEmpty ? bio : appState.bio,
      phone: phone.isNotEmpty ? phone : appState.phone,
      location: location.isNotEmpty ? location : appState.location,
      avatarAsset: _selectedAvatarId,
      avatarFilePath: _selectedFilePath,
      clearAvatarFile: _selectedFilePath == null,
    );
    FirebaseChatService.syncCurrentUserProfile();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const ChatsScreen()),
    );
  }

  void _skip() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const ChatsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(kSpaceLg),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Container(
                    padding: const EdgeInsets.all(kSpaceXl),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          "Complete Your Profile",
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Welcome, ${appState.name}! Add a photo and bio (optional).",
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: colors.textMuted),
                        ),
                        const SizedBox(height: kSpaceLg),
                        Center(
                          child: Stack(
                            children: [
                              UserAvatar(
                                radius: 52,
                                avatarId: _selectedAvatarId,
                                filePath: _selectedFilePath,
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
                                    tooltip: "Upload photo from computer",
                                    onPressed: _pickPhotoFromComputer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: OutlinedButton.icon(
                            onPressed: _pickPhotoFromComputer,
                            icon: const Icon(Icons.upload_file_outlined, size: 18),
                            label: const Text("Upload Photo from Computer"),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          "Or pick an AI avatar:",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 10,
                          runSpacing: 10,
                          children: kAiAvatars.map((preset) {
                            final isSelected = _selectedFilePath == null &&
                                _selectedAvatarId == preset.id;
                            return Tooltip(
                              message: preset.label,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(28),
                                onTap: () {
                                  setState(() {
                                    _selectedAvatarId = preset.id;
                                    _selectedFilePath = null;
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.all(2.5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? kPrimaryColor
                                          : colors.border,
                                      width: isSelected ? 2.5 : 1,
                                    ),
                                  ),
                                  child: UserAvatar(
                                    radius: 22,
                                    avatarId: preset.id,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: kSpaceLg),
                        TextField(
                          controller: _bioController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: "Bio / About",
                            hintText: "Write anything about yourself...",
                            prefixIcon: Icon(Icons.info_outline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _phoneController,
                          decoration: const InputDecoration(
                            labelText: "Phone (optional)",
                            hintText: "+20 10...",
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _locationController,
                          decoration: const InputDecoration(
                            labelText: "Location (optional)",
                            hintText: "Cairo, Egypt",
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        const SizedBox(height: kSpaceLg),
                        PrimaryButton(
                          text: "Save & Continue",
                          press: _saveAndContinue,
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _skip,
                          child: Text(
                            "Skip for now",
                            style: TextStyle(color: colors.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: kSpaceMd,
              right: kSpaceMd,
              child: IconButton.filledTonal(
                tooltip: isDark ? "Switch to Light Mode" : "Switch to Dark Mode",
                icon: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                ),
                onPressed: () {
                  appState.setThemeMode(
                    isDark ? ThemeMode.light : ThemeMode.dark,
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
