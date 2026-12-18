import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants.dart';
import '../../models/chat.dart';
import '../../models/chat_message.dart';
import '../../services/firebase_chat_service.dart';
import '../../theme.dart';

/// WhatsApp-style Media / Links / Docs gallery.
/// If [scopedRoom] is null, aggregates media across all cloud chatrooms & AI chats.
/// If [scopedRoom] is provided, displays media specifically for that chat/group.
class MediaGalleryPane extends StatefulWidget {
  const MediaGalleryPane({
    super.key,
    this.scopedRoom,
    this.title,
  });

  final CloudChatroom? scopedRoom;
  final String? title;

  @override
  State<MediaGalleryPane> createState() => _MediaGalleryPaneState();
}

class _MediaGalleryPaneState extends State<MediaGalleryPane> {
  int _tabIndex = 0; // 0: Media, 1: Links, 2: Docs
  String _searchQuery = '';
  bool _loading = true;
  List<CloudMediaItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _loadMedia();
  }

  @override
  void didUpdateWidget(covariant MediaGalleryPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scopedRoom?.id != widget.scopedRoom?.id) {
      _loadMedia();
    }
  }

  Future<void> _loadMedia() async {
    setState(() => _loading = true);
    final collected = <CloudMediaItem>[];

    if (widget.scopedRoom != null) {
      final cloudItems =
          await FirebaseChatService.fetchMediaItems([widget.scopedRoom!]);
      collected.addAll(cloudItems);
    } else {
      // Load from all Firebase chatrooms
      try {
        final rooms = await FirebaseChatService.watchMyChatrooms().first;
        final cloudItems = await FirebaseChatService.fetchMediaItems(rooms);
        collected.addAll(cloudItems);
      } catch (_) {}

      // Also include any local AI Assistant media/links/docs
      final urlRegex = RegExp(r'(https?:\/\/[^\s]+|www\.[^\s]+)');
      for (final chat in chatsData) {
        for (final msg in chat.messages) {
          if (msg.messageType == ChatMessageType.image) {
            collected.add(CloudMediaItem(
              kind: CloudMediaKind.photo,
              roomId: 'local_${chat.name}',
              roomName: chat.name,
              senderName: msg.isSender ? 'You' : chat.name,
              createdAt: DateTime.now(),
              fileName: msg.fileName ?? 'Photo',
              fileSizeBytes: msg.fileSizeBytes,
            ));
          } else if (msg.messageType == ChatMessageType.file) {
            collected.add(CloudMediaItem(
              kind: CloudMediaKind.doc,
              roomId: 'local_${chat.name}',
              roomName: chat.name,
              senderName: msg.isSender ? 'You' : chat.name,
              createdAt: DateTime.now(),
              fileName: msg.fileName ?? 'Document',
              fileSizeBytes: msg.fileSizeBytes,
            ));
          } else if (msg.messageType == ChatMessageType.text) {
            for (final m in urlRegex.allMatches(msg.text)) {
              collected.add(CloudMediaItem(
                kind: CloudMediaKind.link,
                roomId: 'local_${chat.name}',
                roomName: chat.name,
                senderName: msg.isSender ? 'You' : chat.name,
                createdAt: DateTime.now(),
                url: m.group(0),
                text: msg.text,
              ));
            }
          }
        }
      }
    }

    if (mounted) {
      setState(() {
        _items = collected;
        _loading = false;
      });
    }
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return 'File';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _openFullImage(CloudMediaItem item) {
    if (item.fileBase64 == null) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(20),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(
                child: Image.memory(
                  base64Decode(item.fileBase64!),
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "${item.senderName} • ${item.roomName}",
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final q = _searchQuery.trim().toLowerCase();

    final filtered = _items.where((item) {
      if (q.isEmpty) return true;
      return (item.fileName?.toLowerCase().contains(q) ?? false) ||
          (item.url?.toLowerCase().contains(q) ?? false) ||
          item.senderName.toLowerCase().contains(q) ||
          item.roomName.toLowerCase().contains(q);
    }).toList();

    final mediaItems = filtered
        .where((i) =>
            i.kind == CloudMediaKind.photo || i.kind == CloudMediaKind.video)
        .toList();
    final linkItems =
        filtered.where((i) => i.kind == CloudMediaKind.link).toList();
    final docItems =
        filtered.where((i) => i.kind == CloudMediaKind.doc).toList();

    final photoCount =
        mediaItems.where((i) => i.kind == CloudMediaKind.photo).length;
    final videoCount =
        mediaItems.where((i) => i.kind == CloudMediaKind.video).length;

    return Container(
      color: colors.canvas,
      child: Column(
        children: [
          // Top WhatsApp-style header with segmented Media | Links | Docs tabs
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title ?? "Media",
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                          ),
                          Text(
                            widget.scopedRoom == null
                                ? "Media, links & docs from all chats"
                                : "Shared in ${widget.scopedRoom!.displayName(FirebaseChatService.currentUid ?? '')}",
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      icon: const Icon(Icons.refresh_rounded, size: 19),
                      tooltip: "Refresh",
                      onPressed: _loadMedia,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // Segmented control
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: colors.surfaceMuted,
                        borderRadius: BorderRadius.circular(kRadiusPill),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _SegmentChip(
                            label: "Media (${mediaItems.length})",
                            selected: _tabIndex == 0,
                            onTap: () => setState(() => _tabIndex = 0),
                          ),
                          _SegmentChip(
                            label: "Links (${linkItems.length})",
                            selected: _tabIndex == 1,
                            onTap: () => setState(() => _tabIndex = 1),
                          ),
                          _SegmentChip(
                            label: "Docs (${docItems.length})",
                            selected: _tabIndex == 2,
                            onTap: () => setState(() => _tabIndex = 2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: "Search media, links, docs...",
                          prefixIcon: Icon(
                            Icons.search,
                            size: 18,
                            color: colors.textMuted,
                          ),
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 9),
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
                  ],
                ),
              ],
            ),
          ),

          // Body
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _tabIndex == 0
                    ? _buildMediaGrid(mediaItems, colors)
                    : _tabIndex == 1
                        ? _buildLinksList(linkItems, colors)
                        : _buildDocsList(docItems, colors),
          ),

          // Footer summary bar (like WhatsApp's "608 Photos, 68 Videos")
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: Text(
              _tabIndex == 0
                  ? "$photoCount Photos, $videoCount Videos"
                  : _tabIndex == 1
                      ? "${linkItems.length} Shared Links"
                      : "${docItems.length} Documents",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: colors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaGrid(List<CloudMediaItem> items, AppColors colors) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.photo_library_outlined,
                size: 48, color: colors.textMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 10),
            Text(
              "No photos or videos yet",
              style: TextStyle(color: colors.textMuted),
            ),
          ],
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(14),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 190,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final hasBytes =
            item.fileBase64 != null && item.fileBase64!.isNotEmpty;
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openFullImage(item),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  color: colors.surfaceMuted,
                  child: hasBytes && item.kind == CloudMediaKind.photo
                      ? Image.memory(
                          base64Decode(item.fileBase64!),
                          fit: BoxFit.cover,
                        )
                      : Center(
                          child: Icon(
                            item.kind == CloudMediaKind.video
                                ? Icons.play_circle_outline
                                : Icons.image_outlined,
                            size: 40,
                            color: colors.textMuted,
                          ),
                        ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black87],
                      ),
                    ),
                    child: Text(
                      item.senderName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLinksList(List<CloudMediaItem> items, AppColors colors) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.link_outlined,
                size: 48, color: colors.textMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 10),
            Text(
              "No shared links yet",
              style: TextStyle(color: colors.textMuted),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        final url = item.url ?? '';
        return Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.border),
          ),
          child: ListTile(
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: kPrimaryColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.link_rounded, color: kPrimaryColor),
            ),
            title: Text(
              url,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kPrimaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
            subtitle: Text(
              "${item.senderName} • ${item.roomName}",
              style: TextStyle(fontSize: 12, color: colors.textMuted),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.copy_rounded, size: 18),
              tooltip: "Copy link",
              onPressed: () {
                Clipboard.setData(ClipboardData(text: url));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Link copied!")),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildDocsList(List<CloudMediaItem> items, AppColors colors) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.description_outlined,
                size: 48, color: colors.textMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 10),
            Text(
              "No documents shared yet",
              style: TextStyle(color: colors.textMuted),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        final name = item.fileName ?? 'Document';
        final isPdf = name.toLowerCase().endsWith('.pdf');
        return Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.border),
          ),
          child: ListTile(
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: (isPdf ? kErrorColor : kPrimaryColor)
                    .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isPdf
                    ? Icons.picture_as_pdf_outlined
                    : Icons.insert_drive_file_outlined,
                color: isPdf ? kErrorColor : kPrimaryColor,
              ),
            ),
            title: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            subtitle: Text(
              "${_formatSize(item.storageBytes)} • ${item.senderName} • ${item.roomName}",
              style: TextStyle(fontSize: 12, color: colors.textMuted),
            ),
          ),
        );
      },
    );
  }
}

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(kRadiusPill),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? kPrimaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(kRadiusPill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : colors.textMuted,
          ),
        ),
      ),
    );
  }
}

/// Opens per-chat Media, Links & Docs in a spacious modal dialog
void showChatMediaDialog(BuildContext context, CloudChatroom room) {
  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.all(24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: 760,
        height: 580,
        child: Column(
          children: [
            Expanded(
              child: MediaGalleryPane(
                scopedRoom: room,
                title: "Media, Links & Docs",
              ),
            ),
            Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Close"),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
