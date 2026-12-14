import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/chat_message.dart';
import '../../../theme.dart';

class ImageMessage extends StatelessWidget {
  const ImageMessage({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final path = message.filePath;
    final hasFile = !kIsWeb && path != null && File(path).existsSync();

    return GestureDetector(
      onTap: hasFile
          ? () {
              showDialog(
                context: context,
                builder: (context) => Dialog(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: InteractiveViewer(
                          child: Image.file(File(path)),
                        ),
                      ),
                      if (message.fileName != null)
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            message.fileName!,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }
          : null,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 240, maxHeight: 260),
        padding: const EdgeInsets.all(6),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: hasFile
                  ? Image.file(
                      File(path),
                      width: 220,
                      height: 180,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 220,
                      height: 140,
                      color: Colors.black12,
                      child: const Icon(Icons.broken_image, size: 40),
                    ),
            ),
            if (message.fileName != null && message.fileName!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4, right: 4),
                child: Text(
                  message.fileName!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: message.isSender
                        ? Colors.white
                        : Theme.of(context).textTheme.bodyLarge!.color,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
