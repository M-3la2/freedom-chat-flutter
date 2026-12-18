import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../services/firebase_chat_service.dart';
import '../../theme.dart';

const List<int> kStoryBgColors = [
  0xFF2563EB, // Royal Blue
  0xFF0D9488, // WhatsApp Teal
  0xFF7C3AED, // Vivid Purple
  0xFFDB2777, // Rose Pink
  0xFFEA580C, // Warm Sunset
  0xFF111827, // Midnight Dark
];

/// Horizontal WhatsApp-style Stories / Status tray shown at the top of Messages
class StoriesTray extends StatefulWidget {
  const StoriesTray({super.key});

  @override
  State<StoriesTray> createState() => _StoriesTrayState();
}

class _StoriesTrayState extends State<StoriesTray> {
  late final Stream<List<CloudStory>> _storiesStream;

  @override
  void initState() {
    super.initState();
    _storiesStream = FirebaseChatService.watchActiveStories();
  }

  void _openViewer(List<CloudStory> stories) {
    if (stories.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => StoryViewerScreen(stories: stories),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final myUid = FirebaseChatService.currentUid ?? '';

    return StreamBuilder<List<CloudStory>>(
      stream: _storiesStream,
      builder: (context, snapshot) {
        final allStories = snapshot.data ?? const <CloudStory>[];

        // Group stories by user UID
        final byUser = <String, List<CloudStory>>{};
        for (final s in allStories) {
          byUser.putIfAbsent(s.uid, () => []).add(s);
        }

        final myStories = byUser.remove(myUid) ?? const <CloudStory>[];
        final otherGroups = byUser.values.toList()
          ..sort((a, b) => b.last.createdAt.compareTo(a.last.createdAt));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Row(
                children: [
                  Text(
                    "STORIES",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: colors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => showCreateStoryDialog(context),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_circle_outline,
                              size: 14, color: kPrimaryColor),
                          SizedBox(width: 4),
                          Text(
                            "Add",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: kPrimaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 82,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  // My Story bubble
                  _StoryAvatarBubble(
                    label: myStories.isEmpty ? "My Story" : "You",
                    avatarId: appState.avatarAsset,
                    filePath: appState.avatarFilePath,
                    hasStory: myStories.isNotEmpty,
                    hasUnviewed: myStories.isNotEmpty,
                    showAddBadge: true,
                    onTap: () {
                      if (myStories.isNotEmpty) {
                        _openViewer(myStories);
                      } else {
                        showCreateStoryDialog(context);
                      }
                    },
                    onAddTap: () => showCreateStoryDialog(context),
                  ),
                  // Other users' stories
                  ...otherGroups.map((group) {
                    final latest = group.last;
                    final hasUnviewed =
                        group.any((s) => !s.isViewedBy(myUid));
                    return _StoryAvatarBubble(
                      label: latest.userName.split(' ').first,
                      avatarId: latest.userAvatar,
                      hasStory: true,
                      hasUnviewed: hasUnviewed,
                      showAddBadge: false,
                      onTap: () => _openViewer(group),
                    );
                  }),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StoryAvatarBubble extends StatelessWidget {
  const _StoryAvatarBubble({
    required this.label,
    required this.avatarId,
    this.filePath,
    required this.hasStory,
    required this.hasUnviewed,
    required this.showAddBadge,
    required this.onTap,
    this.onAddTap,
  });

  final String label;
  final String avatarId;
  final String? filePath;
  final bool hasStory;
  final bool hasUnviewed;
  final bool showAddBadge;
  final VoidCallback onTap;
  final VoidCallback? onAddTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final ringColor = !hasStory
        ? colors.border
        : (hasUnviewed ? kAccentOnlineColor : colors.textMuted.withValues(alpha: 0.4));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: 60,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ringColor,
                        width: hasStory ? 2.5 : 1.5,
                      ),
                    ),
                    child: UserAvatar(
                      radius: 23,
                      avatarId: avatarId,
                      filePath: filePath,
                    ),
                  ),
                  if (showAddBadge)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: GestureDetector(
                        onTap: onAddTap ?? onTap,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: kPrimaryColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colors.surface,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.add,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: hasUnviewed ? FontWeight.w600 : FontWeight.w500,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog to create a new WhatsApp-style Text or Photo Story (expires in 24h)
Future<void> showCreateStoryDialog(BuildContext context) async {
  if (!FirebaseChatService.isReady || FirebaseChatService.currentUid == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Sign in with a Firebase account first to post a story."),
      ),
    );
    return;
  }

  final textController = TextEditingController();
  int selectedBg = kStoryBgColors.first;
  Uint8List? pickedImageBytes;
  String? errorMessage;
  bool isPosting = false;

  await showDialog(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (dialogCtx, setDialogState) {
        return AlertDialog(
          title: const Text("Add Story (24h)"),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Live story preview
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      height: 210,
                      color: Color(selectedBg),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (pickedImageBytes != null)
                            Image.memory(
                              pickedImageBytes!,
                              fit: BoxFit.cover,
                            ),
                          if (pickedImageBytes != null)
                            Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black54,
                                  ],
                                ),
                              ),
                            ),
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                textController.text.trim().isEmpty
                                    ? (pickedImageBytes == null
                                        ? "Your story preview..."
                                        : "")
                                    : textController.text.trim(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize:
                                      pickedImageBytes == null ? 20 : 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (pickedImageBytes != null)
                                  IconButton.filled(
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.black54,
                                    ),
                                    icon: const Icon(Icons.close,
                                        size: 16, color: Colors.white),
                                    tooltip: "Remove photo",
                                    onPressed: () => setDialogState(() {
                                      pickedImageBytes = null;
                                    }),
                                  ),
                                const SizedBox(width: 6),
                                IconButton.filled(
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.black54,
                                  ),
                                  icon: const Icon(Icons.image_outlined,
                                      size: 18, color: Colors.white),
                                  tooltip: "Pick photo",
                                  onPressed: () async {
                                    final files = await FilePicker.pickFiles(
                                      type: FileType.image,
                                    );
                                    if (files.isEmpty) return;
                                    final bytes =
                                        await files.first.readAsBytes();
                                    if (bytes.length > 650 * 1024) {
                                      setDialogState(() {
                                        errorMessage =
                                            "Photo must be under 650 KB.";
                                      });
                                      return;
                                    }
                                    setDialogState(() {
                                      pickedImageBytes = bytes;
                                      errorMessage = null;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Background color picker for text stories
                  if (pickedImageBytes == null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: kStoryBgColors.map((hex) {
                        final isSelected = selectedBg == hex;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () =>
                                setDialogState(() => selectedBg = hex),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Color(hex),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: Color(hex)
                                              .withValues(alpha: 0.6),
                                          blurRadius: 6,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: textController,
                    maxLines: 2,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: InputDecoration(
                      labelText: pickedImageBytes == null
                          ? "Type a status..."
                          : "Add a caption (optional)",
                      hintText: "What's on your mind?",
                      prefixIcon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      errorMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: kErrorColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isPosting ? null : () => Navigator.pop(dialogCtx),
              child: const Text("Cancel"),
            ),
            ElevatedButton.icon(
              onPressed: isPosting
                  ? null
                  : () async {
                      setDialogState(() {
                        isPosting = true;
                        errorMessage = null;
                      });
                      final err = await FirebaseChatService.postStory(
                        text: textController.text,
                        imageBytes: pickedImageBytes,
                        bgColorHex: selectedBg,
                      );
                      if (!dialogCtx.mounted) return;
                      if (err != null) {
                        setDialogState(() {
                          isPosting = false;
                          errorMessage = err;
                        });
                        return;
                      }
                      Navigator.pop(dialogCtx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Story posted! 🎉")),
                        );
                      }
                    },
              icon: isPosting
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send, size: 16),
              label: Text(isPosting ? "Posting..." : "Post Story"),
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

/// Full-screen WhatsApp-style Story Viewer with auto-advancing progress bars
class StoryViewerScreen extends StatefulWidget {
  const StoryViewerScreen({super.key, required this.stories});

  final List<CloudStory> stories;

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen> {
  static const int _storyDurationMs = 5000;
  static const int _tickMs = 50;

  int _index = 0;
  double _progress = 0.0;
  bool _paused = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _markCurrentViewed();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _markCurrentViewed() {
    if (_index >= 0 && _index < widget.stories.length) {
      FirebaseChatService.markStoryViewed(widget.stories[_index].id);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: _tickMs), (_) {
      if (_paused || !mounted) return;
      setState(() {
        _progress += _tickMs / _storyDurationMs;
        if (_progress >= 1.0) {
          _next();
        }
      });
    });
  }

  void _next() {
    if (_index < widget.stories.length - 1) {
      setState(() {
        _index++;
        _progress = 0.0;
      });
      _markCurrentViewed();
    } else {
      _timer?.cancel();
      if (mounted) Navigator.pop(context);
    }
  }

  void _previous() {
    if (_index > 0) {
      setState(() {
        _index--;
        _progress = 0.0;
      });
      _markCurrentViewed();
    } else {
      setState(() => _progress = 0.0);
    }
  }

  Future<void> _deleteCurrent() async {
    final story = widget.stories[_index];
    _timer?.cancel();
    await FirebaseChatService.deleteStory(story.id);
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Story deleted")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.stories[_index];
    final myUid = FirebaseChatService.currentUid ?? '';
    final isMine = story.uid == myUid;
    final hasImage =
        story.imageBase64 != null && story.imageBase64!.isNotEmpty;

    return Scaffold(
      backgroundColor: hasImage ? Colors.black : Color(story.bgColorHex),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPressStart: (_) => setState(() => _paused = true),
          onLongPressEnd: (_) => setState(() => _paused = false),
          onTapUp: (details) {
            final width = MediaQuery.of(context).size.width;
            if (details.localPosition.dx < width * 0.35) {
              _previous();
            } else {
              _next();
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Story content
              if (hasImage)
                Center(
                  child: Image.memory(
                    base64Decode(story.imageBase64!),
                    fit: BoxFit.contain,
                  ),
                )
              else
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      story.text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),

              // Top progress bars + header
              Positioned(
                top: 10,
                left: 14,
                right: 14,
                child: Column(
                  children: [
                    Row(
                      children: List.generate(widget.stories.length, (i) {
                        final val = i < _index
                            ? 1.0
                            : (i == _index ? _progress.clamp(0.0, 1.0) : 0.0);
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: val,
                                minHeight: 3,
                                backgroundColor: Colors.white30,
                                valueColor: const AlwaysStoppedAnimation(
                                  Colors.white,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        UserAvatar(
                          radius: 19,
                          avatarId: story.userAvatar,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isMine ? "${story.userName} (You)" : story.userName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                story.timeAgo,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isMine)
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                            ),
                            tooltip: "Delete story",
                            onPressed: _deleteCurrent,
                          ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Bottom caption (for photo stories) & view count (for owner)
              Positioned(
                left: 20,
                right: 20,
                bottom: 24,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasImage && story.text.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          story.text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    if (isMine)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.visibility_outlined,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "${story.viewedBy.length} view${story.viewedBy.length == 1 ? '' : 's'}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-page WhatsApp-style Stories / Updates tab for the Navigation Rail
class StoriesTabPane extends StatefulWidget {
  const StoriesTabPane({super.key});

  @override
  State<StoriesTabPane> createState() => _StoriesTabPaneState();
}

class _StoriesTabPaneState extends State<StoriesTabPane> {
  late final Stream<List<CloudStory>> _storiesStream;

  @override
  void initState() {
    super.initState();
    _storiesStream = FirebaseChatService.watchActiveStories();
  }

  void _openViewer(List<CloudStory> stories) {
    if (stories.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => StoryViewerScreen(stories: stories),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final myUid = FirebaseChatService.currentUid ?? '';

    return Container(
      color: colors.canvas,
      child: Column(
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
                  "Stories",
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: () => showCreateStoryDialog(context),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text("Add Story"),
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
            child: StreamBuilder<List<CloudStory>>(
              stream: _storiesStream,
              builder: (context, snapshot) {
                final all = snapshot.data ?? const <CloudStory>[];
                final byUser = <String, List<CloudStory>>{};
                for (final s in all) {
                  byUser.putIfAbsent(s.uid, () => []).add(s);
                }
                final myStories = byUser.remove(myUid) ?? const <CloudStory>[];
                final others = byUser.values.toList()
                  ..sort((a, b) => b.last.createdAt.compareTo(a.last.createdAt));
                final recent = others
                    .where((g) => g.any((s) => !s.isViewedBy(myUid)))
                    .toList();
                final viewed = others
                    .where((g) => g.every((s) => s.isViewedBy(myUid)))
                    .toList();

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: ListView(
                      padding: const EdgeInsets.all(kSpaceLg),
                      children: [
                        // My Story Card
                        Material(
                          color: colors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: colors.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: myStories.isNotEmpty
                                      ? kAccentOnlineColor
                                      : colors.border,
                                  width: 2.5,
                                ),
                              ),
                              child: UserAvatar(
                                radius: 24,
                                avatarId: appState.avatarAsset,
                                filePath: appState.avatarFilePath,
                              ),
                            ),
                            title: const Text(
                              "My Story",
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                              ),
                            ),
                            subtitle: Text(
                              myStories.isEmpty
                                  ? "Tap to add a 24-hour text or photo story"
                                  : "${myStories.length} active • Updated ${myStories.last.timeAgo}",
                              style: TextStyle(
                                fontSize: 12.5,
                                color: colors.textMuted,
                              ),
                            ),
                            trailing: IconButton.filledTonal(
                              icon: const Icon(Icons.add, size: 20),
                              tooltip: "Add new story",
                              onPressed: () => showCreateStoryDialog(context),
                            ),
                            onTap: () {
                              if (myStories.isNotEmpty) {
                                _openViewer(myStories);
                              } else {
                                showCreateStoryDialog(context);
                              }
                            },
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (recent.isNotEmpty) ...[
                          Text(
                            "RECENT UPDATES",
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...recent.map((group) => _StoryListCard(
                                group: group,
                                hasUnviewed: true,
                                onTap: () => _openViewer(group),
                              )),
                          const SizedBox(height: 16),
                        ],
                        if (viewed.isNotEmpty) ...[
                          Text(
                            "VIEWED UPDATES",
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...viewed.map((group) => _StoryListCard(
                                group: group,
                                hasUnviewed: false,
                                onTap: () => _openViewer(group),
                              )),
                        ],
                        if (recent.isEmpty && viewed.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 32),
                            child: Center(
                              child: Text(
                                "No stories from other users yet.\nPost a story to share with everyone for 24 hours!",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: colors.textMuted,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryListCard extends StatelessWidget {
  const _StoryListCard({
    required this.group,
    required this.hasUnviewed,
    required this.onTap,
  });

  final List<CloudStory> group;
  final bool hasUnviewed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final latest = group.last;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          leading: Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: hasUnviewed
                    ? kAccentOnlineColor
                    : colors.textMuted.withValues(alpha: 0.4),
                width: 2.5,
              ),
            ),
            child: UserAvatar(
              radius: 22,
              avatarId: latest.userAvatar,
            ),
          ),
          title: Text(
            latest.userName,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          subtitle: Text(
            "${group.length} ${group.length == 1 ? 'story' : 'stories'} • ${latest.timeAgo}",
            style: TextStyle(fontSize: 12.5, color: colors.textMuted),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ),
      ),
    );
  }
}
