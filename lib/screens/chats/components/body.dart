import 'package:material_ui/material_ui.dart';

import '../../../components/filled_outline_button.dart';
import '../../../constants.dart';
import '../../../models/chat.dart';
import '../../../theme.dart';
import '../../messages/message_screen.dart';
import 'chat_card.dart';

class Body extends StatefulWidget {
  const Body({
    super.key,
    this.searchQuery = '',
    this.selectedChat,
    this.onSelectChat,
    this.onSearchChanged,
    this.showInlineHeader = false,
    this.onAddContact,
  });

  final String searchQuery;
  final Chat? selectedChat;
  final ValueChanged<Chat>? onSelectChat;
  final ValueChanged<String>? onSearchChanged;
  final bool showInlineHeader;
  final VoidCallback? onAddContact;

  @override
  State<Body> createState() => _BodyState();
}

class _BodyState extends State<Body> {
  bool _showActiveOnly = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final query = widget.searchQuery.trim().toLowerCase();
    final visibleChats = chatsData.where((chat) {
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
                    "Messages",
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                        ),
                  ),
                  const Spacer(),
                  if (widget.onAddContact != null)
                    IconButton.filledTonal(
                      icon: const Icon(Icons.person_add_alt_1_outlined, size: 20),
                      tooltip: "New contact",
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
          Expanded(
            child: visibleChats.isEmpty
                ? Center(
                    child: Text(
                      "No conversations found",
                      style: TextStyle(color: colors.textMuted),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    itemCount: visibleChats.length,
                    itemBuilder: (context, index) {
                      final chat = visibleChats[index];
                      return ChatCard(
                        chat: chat,
                        isSelected: widget.selectedChat == chat,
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
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
