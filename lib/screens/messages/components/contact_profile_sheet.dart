import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../components/ai_avatar.dart';
import '../../../constants.dart';
import '../../../models/chat.dart';
import '../../../theme.dart';

class ContactProfileSheet extends StatefulWidget {
  const ContactProfileSheet({
    super.key,
    required this.chat,
    required this.onUpdated,
    required this.onDeleted,
  });

  final Chat chat;
  final VoidCallback onUpdated;
  final VoidCallback onDeleted;

  @override
  State<ContactProfileSheet> createState() => _ContactProfileSheetState();
}

class _ContactProfileSheetState extends State<ContactProfileSheet> {
  static const List<String> _personalities = [
    "Friendly",
    "Funny",
    "Professional",
    "Tech-savvy",
  ];

  late final TextEditingController _nameController;
  late final TextEditingController _bioController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.chat.name);
    _bioController = TextEditingController(text: widget.chat.bio);
    _phoneController = TextEditingController(text: widget.chat.phone);
    _emailController = TextEditingController(text: widget.chat.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickContactPhoto() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final path = files.first.path;
    if (path != null) {
      setState(() {
        widget.chat.imageFilePath = path;
      });
      widget.onUpdated();
    }
  }

  void _saveEdits() {
    final newName = _nameController.text.trim();
    if (newName.isNotEmpty) {
      widget.chat.name = newName;
    }
    widget.chat.bio = _bioController.text.trim();
    widget.chat.phone = _phoneController.text.trim();
    widget.chat.email = _emailController.text.trim();
    widget.onUpdated();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Updated ${widget.chat.name}'s profile")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final chat = widget.chat;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scrollController) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: kSpaceLg,
            right: kSpaceLg,
            top: kSpaceMd,
            bottom: MediaQuery.of(context).viewInsets.bottom + kSpaceMd,
          ),
          child: ListView(
            controller: scrollController,
            children: [
              Row(
                children: [
                  Text(
                    "Contact Profile",
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: kSpaceMd),
              Center(
                child: Column(
                  children: [
                    Stack(
                      children: [
                        UserAvatar(
                          radius: 46,
                          avatarId: chat.image,
                          filePath: chat.imageFilePath,
                          fallbackAsset: chat.image,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Material(
                            color: kPrimaryColor,
                            shape: CircleBorder(
                              side: BorderSide(
                                color: colors.surface,
                                width: 2,
                              ),
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.camera_alt_outlined,
                                color: Colors.white,
                                size: 18,
                              ),
                              tooltip: "Change contact photo",
                              onPressed: _pickContactPhoto,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: kAiAvatars.map((preset) {
                        final isSelected = chat.imageFilePath == null &&
                            chat.image == preset.id;
                        return Tooltip(
                          message: preset.label,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () {
                              setState(() {
                                chat.image = preset.id;
                                chat.imageFilePath = null;
                              });
                              widget.onUpdated();
                            },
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
                                radius: 18,
                                avatarId: preset.id,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      chat.name,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      chat.isBlocked
                          ? "Blocked"
                          : (chat.isActive ? "Active now" : "Last seen ${chat.time}"),
                      style: TextStyle(
                        fontSize: 13,
                        color: chat.isBlocked
                            ? kErrorColor
                            : (chat.isActive ? colors.online : colors.textMuted),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: kSpaceLg),
              // Quick Control Actions (Pin, Mute, Block)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilterChip(
                    avatar: Icon(
                      chat.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                      size: 16,
                    ),
                    label: Text(chat.isPinned ? "Pinned" : "Pin Chat"),
                    selected: chat.isPinned,
                    onSelected: (v) {
                      setState(() {
                        chat.isPinned = v;
                        sortChatsByPinned();
                      });
                      widget.onUpdated();
                    },
                  ),
                  FilterChip(
                    avatar: Icon(
                      chat.isMuted
                          ? Icons.notifications_off
                          : Icons.notifications_none,
                      size: 16,
                    ),
                    label: Text(chat.isMuted ? "Muted" : "Mute"),
                    selected: chat.isMuted,
                    onSelected: (v) {
                      setState(() => chat.isMuted = v);
                      widget.onUpdated();
                    },
                  ),
                  FilterChip(
                    avatar: Icon(
                      chat.isBlocked ? Icons.lock_open : Icons.block,
                      size: 16,
                      color: kErrorColor,
                    ),
                    label: Text(
                      chat.isBlocked ? "Unblock" : "Block",
                      style: const TextStyle(color: kErrorColor),
                    ),
                    selected: chat.isBlocked,
                    selectedColor: kErrorColor.withValues(alpha: 0.14),
                    onSelected: (v) {
                      setState(() => chat.isBlocked = v);
                      widget.onUpdated();
                    },
                  ),
                ],
              ),
              const SizedBox(height: kSpaceLg),
              Text(
                "Edit Contact Details",
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: "Name / Nickname",
                  prefixIcon: Icon(Icons.person_outline, color: kPrimaryColor),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bioController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: "Bio / About",
                  prefixIcon: Icon(Icons.info_outline, color: kPrimaryColor),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: "Phone",
                  prefixIcon: Icon(Icons.phone_outlined, color: kPrimaryColor),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: "Email",
                  prefixIcon: Icon(Icons.email_outlined, color: kPrimaryColor),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Reply Personality",
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _personalities.map((p) {
                  return ChoiceChip(
                    label: Text(p),
                    selected: chat.personality == p,
                    onSelected: (_) {
                      setState(() => chat.personality = p);
                      widget.onUpdated();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Text(
                "Reply Language",
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text("Auto"),
                    selected: chat.replyLanguage == 'auto',
                    onSelected: (_) {
                      setState(() => chat.replyLanguage = 'auto');
                      widget.onUpdated();
                    },
                  ),
                  ChoiceChip(
                    label: const Text("English"),
                    selected: chat.replyLanguage == 'en',
                    onSelected: (_) {
                      setState(() => chat.replyLanguage = 'en');
                      widget.onUpdated();
                    },
                  ),
                  ChoiceChip(
                    label: const Text("Arabic (Egyptian) مصري"),
                    selected: chat.replyLanguage == 'ar_eg',
                    onSelected: (_) {
                      setState(() => chat.replyLanguage = 'ar_eg');
                      widget.onUpdated();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text("Online Status"),
                value: chat.isActive,
                activeThumbColor: kPrimaryColor,
                onChanged: (v) {
                  setState(() => chat.isActive = v);
                  widget.onUpdated();
                },
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _saveEdits,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text("Save Contact Changes"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 46),
                ),
              ),
              const SizedBox(height: kSpaceMd),
              Divider(color: colors.border),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          chat.messages.clear();
                          chat.lastMessage = "Chat cleared";
                        });
                        widget.onUpdated();
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Chat history cleared")),
                        );
                      },
                      icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                      label: const Text("Clear Chat"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: kErrorColor,
                        side: const BorderSide(color: kErrorColor),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        widget.onDeleted();
                      },
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text("Delete Chat"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
