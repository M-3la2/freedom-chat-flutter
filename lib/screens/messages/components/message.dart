import '../../../models/chat_message.dart';
import 'package:material_ui/material_ui.dart';

import '../../../components/ai_avatar.dart';
import '../../../constants.dart';
import 'audio_message.dart';
import 'file_message.dart';
import 'image_message.dart';
import 'sticker_pack.dart';
import 'text_message.dart';
import 'video_message.dart';

class Message extends StatelessWidget {
  const Message({
    super.key,
    required this.message,
    this.senderImage = "assets/images/user_2.png",
    this.senderFilePath,
    this.senderAvatar,
  });

  final ChatMessage message;
  final String senderImage;
  final String? senderFilePath;
  final ImageProvider? senderAvatar;

  @override
  Widget build(BuildContext context) {
    Widget messageContaint(ChatMessage message) {
      switch (message.messageType) {
        case ChatMessageType.text:
          return TextMessage(message: message);
        case ChatMessageType.audio:
          return AudioMessage(message: message);
        case ChatMessageType.image:
          return ImageMessage(message: message);
        case ChatMessageType.video:
          return const VideoMessage();
        case ChatMessageType.file:
          return FileMessage(message: message);
        case ChatMessageType.sticker:
          return StickerMessage(message: message);
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: kDefaultPadding),
      child: Row(
        mainAxisAlignment:
            message.isSender ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!message.isSender) ...[
            UserAvatar(
              radius: 12,
              avatarId: senderImage,
              filePath: senderFilePath,
              fallbackAsset: senderImage,
            ),
            const SizedBox(width: kDefaultPadding / 2),
          ],
          messageContaint(message),
          if (message.isSender) MessageStatusDot(status: message.messageStatus)
        ],
      ),
    );
  }
}

class MessageStatusDot extends StatelessWidget {
  final MessageStatus? status;

  const MessageStatusDot({super.key, this.status});
  @override
  Widget build(BuildContext context) {
    Color dotColor(MessageStatus status) {
      switch (status) {
        case MessageStatus.notSent:
          return kErrorColor;
        case MessageStatus.notView:
          return Theme.of(context)
              .textTheme
              .bodyLarge!
              .color!
              .withValues(alpha: 0.1);
        case MessageStatus.viewed:
          return kPrimaryColor;
      }
    }

    return Container(
      margin: const EdgeInsets.only(left: kDefaultPadding / 2),
      height: 12,
      width: 12,
      decoration: BoxDecoration(
        color: dotColor(status!),
        shape: BoxShape.circle,
      ),
      child: Icon(
        status == MessageStatus.notSent ? Icons.close : Icons.done,
        size: 8,
        color: Theme.of(context).scaffoldBackgroundColor,
      ),
    );
  }
}
