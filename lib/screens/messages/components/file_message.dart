import 'package:material_ui/material_ui.dart';

import '../../../constants.dart';
import '../../../models/chat_message.dart';
import '../../../theme.dart';

class FileMessage extends StatelessWidget {
  const FileMessage({super.key, required this.message});

  final ChatMessage message;

  String _formatSize(int? bytes) {
    if (bytes == null || bytes <= 0) return "File";
    if (bytes < 1024) return "$bytes B";
    if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(1)} KB";
    return "${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB";
  }

  IconData _iconForName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return Icons.picture_as_pdf;
    if (lower.endsWith('.zip') || lower.endsWith('.rar') || lower.endsWith('.gz')) {
      return Icons.folder_zip;
    }
    if (lower.endsWith('.mp3') || lower.endsWith('.wav') || lower.endsWith('.m4a')) {
      return Icons.audio_file;
    }
    if (lower.endsWith('.mp4') || lower.endsWith('.mov') || lower.endsWith('.mkv')) {
      return Icons.video_file;
    }
    return Icons.insert_drive_file;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fileName = message.fileName ?? "Attachment";
    final textColor = message.isSender ? Colors.white : colors.textPrimary;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              message.filePath != null
                  ? "File: $fileName (${message.filePath})"
                  : "File: $fileName",
            ),
          ),
        );
      },
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: message.isSender ? colors.bubbleSent : colors.bubbleReceived,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(message.isSender ? 18 : 4),
            bottomRight: Radius.circular(message.isSender ? 4 : 18),
          ),
          border: message.isSender ? null : Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: message.isSender
                    ? Colors.white.withValues(alpha: 0.2)
                    : kPrimaryColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _iconForName(fileName),
                color: message.isSender ? Colors.white : kPrimaryColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatSize(message.fileSizeBytes),
                    style: TextStyle(
                      fontSize: 12,
                      color: textColor.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
