import 'package:material_ui/material_ui.dart';

import '../../../models/chat_message.dart';
import '../../../theme.dart';

class TextMessage extends StatelessWidget {
  const TextMessage({
    super.key,
    this.message,
  });

  final ChatMessage? message;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isSender = message!.isSender;

    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isSender ? colors.bubbleSent : colors.bubbleReceived,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(isSender ? 18 : 4),
          bottomRight: Radius.circular(isSender ? 4 : 18),
        ),
        border: isSender ? null : Border.all(color: colors.border),
      ),
      child: Text(
        message!.text,
        style: TextStyle(
          fontSize: 14.5,
          height: 1.4,
          color: isSender ? Colors.white : colors.textPrimary,
        ),
      ),
    );
  }
}
