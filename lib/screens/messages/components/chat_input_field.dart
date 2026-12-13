import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import '../../../constants.dart';
import '../../../services/storage_service.dart';
import '../../../theme.dart';
import 'emoji_picker_panel.dart';
import 'sticker_pack.dart';

class PickedAttachment {
  final String path;
  final String name;
  final int size;
  final bool isImage;

  PickedAttachment({
    required this.path,
    required this.name,
    required this.size,
    required this.isImage,
  });
}

class RecordedVoice {
  final String path;
  final int durationSeconds;

  RecordedVoice({
    required this.path,
    required this.durationSeconds,
  });
}

class ChatInputField extends StatefulWidget {
  const ChatInputField({
    super.key,
    required this.onSendText,
    required this.onSendVoice,
    required this.onSendAttachment,
    required this.onSendSticker,
  });

  final ValueChanged<String> onSendText;
  final ValueChanged<RecordedVoice> onSendVoice;
  final ValueChanged<PickedAttachment> onSendAttachment;
  final ValueChanged<ChatSticker> onSendSticker;

  @override
  State<ChatInputField> createState() => _ChatInputFieldState();
}

class _ChatInputFieldState extends State<ChatInputField> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  AudioRecorder? _recorder;
  Timer? _recordTimer;

  bool _hasText = false;
  bool _showEmojiPicker = false;
  bool _showStickerPicker = false;
  bool _isRecording = false;
  int _recordSeconds = 0;
  String? _currentRecordingPath;

  static const Set<String> _imageExtensions = {
    'png',
    'jpg',
    'jpeg',
    'gif',
    'webp',
    'bmp',
    'heic',
  };

  @override
  void dispose() {
    _recordTimer?.cancel();
    _recorder?.dispose();
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSendText(text);
    _controller.clear();
    setState(() {
      _hasText = false;
    });
  }

  void _insertEmoji(String emoji) {
    final text = _controller.text;
    final selection = _controller.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final updated = text.replaceRange(start, end, emoji);
    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
    setState(() {
      _hasText = updated.trim().isNotEmpty;
    });
  }

  void _handleBackspace() {
    final text = _controller.text;
    if (text.isEmpty) return;
    final chars = text.characters.toList();
    chars.removeLast();
    final updated = chars.join();
    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
    setState(() {
      _hasText = updated.trim().isNotEmpty;
    });
  }

  Future<void> _pickFile() async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty) return;
    for (final file in files) {
      final path = file.path;
      if (path == null) continue;
      final ext = (file.extension ?? '').toLowerCase();
      final isImage = _imageExtensions.contains(ext);
      final fileObj = File(path);
      final size = fileObj.existsSync() ? fileObj.lengthSync() : 0;
      widget.onSendAttachment(
        PickedAttachment(
          path: path,
          name: file.name,
          size: size,
          isImage: isImage,
        ),
      );
    }
  }

  Future<void> _startRecording() async {
    try {
      _recorder ??= AudioRecorder();
      final hasPermission = await _recorder!.hasPermission();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Microphone permission denied. Allow microphone access in System Settings.",
              ),
            ),
          );
        }
        return;
      }

      final filePath =
          "${StorageService.voiceDirectory.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a";
      await _recorder!.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: filePath,
      );

      _recordTimer?.cancel();
      setState(() {
        _showEmojiPicker = false;
        _showStickerPicker = false;
        _isRecording = true;
        _recordSeconds = 0;
        _currentRecordingPath = filePath;
      });

      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _recordSeconds++;
        });
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Could not start recording: $e")),
        );
      }
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    try {
      await _recorder?.stop();
    } catch (_) {}
    final path = _currentRecordingPath;
    if (path != null) {
      final file = File(path);
      if (file.existsSync()) {
        try {
          file.deleteSync();
        } catch (_) {}
      }
    }
    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
        _currentRecordingPath = null;
      });
    }
  }

  Future<void> _finishAndSendRecording() async {
    _recordTimer?.cancel();
    final duration = _recordSeconds < 1 ? 1 : _recordSeconds;
    String? path;
    try {
      path = await _recorder?.stop();
    } catch (_) {
      path = _currentRecordingPath;
    }
    path ??= _currentRecordingPath;

    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
        _currentRecordingPath = null;
      });
    }

    if (path != null && File(path).existsSync()) {
      widget.onSendVoice(
        RecordedVoice(path: path, durationSeconds: duration),
      );
    }
  }

  String _formatTimer(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return "$minutes:${seconds.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final iconColor = colors.textMuted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(
              top: BorderSide(color: colors.border),
            ),
          ),
          child: SafeArea(
            top: false,
            child: _isRecording
                ? Row(
                    children: [
                      IconButton.filledTonal(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: kErrorColor,
                        ),
                        tooltip: "Cancel recording",
                        onPressed: _cancelRecording,
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: kErrorColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Recording ${_formatTimer(_recordSeconds)}",
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: kErrorColor,
                        ),
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        onPressed: _finishAndSendRecording,
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text("Send Voice"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(kRadiusPill),
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      IconButton.filledTonal(
                        icon: const Icon(Icons.mic_none_rounded,
                            color: kPrimaryColor),
                        tooltip: "Record voice message",
                        onPressed: _startRecording,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: colors.surfaceMuted,
                            borderRadius: BorderRadius.circular(kRadiusPill),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                icon: Icon(
                                  _showEmojiPicker
                                      ? Icons.keyboard_alt_outlined
                                      : Icons.sentiment_satisfied_alt_outlined,
                                  color: _showEmojiPicker
                                      ? kPrimaryColor
                                      : iconColor,
                                ),
                                tooltip: _showEmojiPicker
                                    ? "Hide emojis"
                                    : "Show all emojis",
                                onPressed: () {
                                  setState(() {
                                    _showEmojiPicker = !_showEmojiPicker;
                                    if (_showEmojiPicker) {
                                      _showStickerPicker = false;
                                    }
                                  });
                                },
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.sticky_note_2_outlined,
                                  color: _showStickerPicker
                                      ? kPrimaryColor
                                      : iconColor,
                                ),
                                tooltip: _showStickerPicker
                                    ? "Hide stickers"
                                    : "Send WhatsApp-style stickers",
                                onPressed: () {
                                  setState(() {
                                    _showStickerPicker = !_showStickerPicker;
                                    if (_showStickerPicker) {
                                      _showEmojiPicker = false;
                                    }
                                  });
                                },
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _controller,
                                  focusNode: _focusNode,
                                  textInputAction: TextInputAction.send,
                                  onChanged: (value) {
                                    final next = value.trim().isNotEmpty;
                                    if (next != _hasText) {
                                      setState(() {
                                        _hasText = next;
                                      });
                                    }
                                  },
                                  onSubmitted: (_) => _handleSubmit(),
                                  decoration: const InputDecoration(
                                    hintText: "Write a message...",
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.attach_file, color: iconColor),
                                tooltip: "Send file or photo from computer",
                                onPressed: _pickFile,
                              ),
                              if (_hasText)
                                Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: IconButton.filled(
                                    style: IconButton.styleFrom(
                                      backgroundColor: kPrimaryColor,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.send, size: 18),
                                    tooltip: "Send message",
                                    onPressed: _handleSubmit,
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
        if (_showEmojiPicker)
          EmojiPickerPanel(
            onEmojiSelected: _insertEmoji,
            onBackspace: _handleBackspace,
          ),
        if (_showStickerPicker)
          StickerPickerPanel(
            onStickerSelected: (sticker) {
              widget.onSendSticker(sticker);
            },
          ),
      ],
    );
  }
}
