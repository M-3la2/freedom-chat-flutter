import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../constants.dart';
import '../../services/firebase_chat_service.dart';
import '../../theme.dart';

class StarredMessagesPane extends StatefulWidget {
  const StarredMessagesPane({
    super.key,
    this.onOpenRoom,
  });

  final ValueChanged<CloudChatroom>? onOpenRoom;

  @override
  State<StarredMessagesPane> createState() => _StarredMessagesPaneState();
}

class _StarredMessagesPaneState extends State<StarredMessagesPane> {
  bool _loading = true;
  String _search = '';
  List<({CloudChatroom room, CloudMessage message})> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await FirebaseChatService.fetchStarredMessages();
    if (mounted) {
      setState(() {
        _items = data;
        _loading = false;
      });
    }
  }

  String _formatDate(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day}/${dt.month} • $hour:$min $period';
  }

  String _preview(CloudMessage msg) => switch (msg.type) {
        'audio' => '🎤 Voice message (${msg.audioDurationSeconds ?? 0}s)',
        'image' => '📷 ${msg.fileName ?? "Photo"}',
        'file' => '📎 ${msg.fileName ?? "File"}',
        'sticker' => 'Sticker',
        _ => msg.text,
      };

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final myUid = FirebaseChatService.currentUid ?? '';
    final q = _search.trim().toLowerCase();
    final filtered = _items.where((e) {
      if (q.isEmpty) return true;
      return e.message.text.toLowerCase().contains(q) ||
          e.message.senderName.toLowerCase().contains(q) ||
          e.room.displayName(myUid).toLowerCase().contains(q);
    }).toList();

    return Container(
      color: colors.canvas,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: kWarninngColor, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      "Starred Messages",
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                    ),
                    const Spacer(),
                    IconButton.filledTonal(
                      icon: const Icon(Icons.refresh_rounded, size: 19),
                      tooltip: "Refresh",
                      onPressed: _load,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: InputDecoration(
                    hintText: "Search starred messages...",
                    prefixIcon:
                        Icon(Icons.search, size: 18, color: colors.textMuted),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 9),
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
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_outline_rounded,
                              size: 52,
                              color: colors.textMuted.withValues(alpha: 0.45),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              "No starred messages yet",
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: colors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Tap the reaction icon on any message and select Star to save it here.",
                              style: TextStyle(
                                fontSize: 12.5,
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 740),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final entry = filtered[index];
                              final room = entry.room;
                              final msg = entry.message;
                              final roomName = room.displayName(myUid);
                              final avatar =
                                  room.participantAvatars[msg.senderUid] ??
                                      room.displayAvatar(myUid);

                              return Material(
                                color: colors.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(color: colors.border),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => widget.onOpenRoom?.call(room),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            UserAvatar(
                                              radius: 14,
                                              avatarId: avatar,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                "${msg.senderName}  ▸  $roomName",
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: colors.textMuted,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              _formatDate(msg.createdAt),
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: colors.textMuted,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.star_rounded,
                                                size: 18,
                                                color: kWarninngColor,
                                              ),
                                              tooltip: "Unstar message",
                                              visualDensity:
                                                  VisualDensity.compact,
                                              onPressed: () async {
                                                await FirebaseChatService
                                                    .toggleStarMessage(
                                                  roomId: room.id,
                                                  messageId: msg.id,
                                                  isCurrentlyStarred: true,
                                                );
                                                _load();
                                              },
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          _preview(msg),
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            color: colors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
