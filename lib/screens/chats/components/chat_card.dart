import 'package:material_ui/material_ui.dart';

import '../../../components/ai_avatar.dart';
import '../../../constants.dart';
import '../../../models/chat.dart';
import '../../../theme.dart';

class ChatCard extends StatelessWidget {
  const ChatCard({
    super.key,
    required this.chat,
    required this.press,
    this.isSelected = false,
  });

  final Chat chat;
  final VoidCallback press;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Material(
        color: isSelected ? colors.selectedTile : Colors.transparent,
        borderRadius: BorderRadius.circular(kRadiusMd),
        child: InkWell(
          onTap: press,
          borderRadius: BorderRadius.circular(kRadiusMd),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(kRadiusMd),
              border: Border.all(
                color: isSelected
                    ? kPrimaryColor.withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Stack(
                  children: [
                    UserAvatar(
                      radius: 24,
                      avatarId: chat.image,
                      filePath: chat.imageFilePath,
                      fallbackAsset: chat.image,
                    ),
                    if (chat.isActive && !chat.isBlocked)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          height: 14,
                          width: 14,
                          decoration: BoxDecoration(
                            color: colors.online,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? colors.selectedTile
                                  : colors.surface,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (chat.isPinned)
                            const Padding(
                              padding: EdgeInsets.only(right: 4),
                              child: Icon(
                                Icons.push_pin,
                                size: 14,
                                color: kPrimaryColor,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              chat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          if (chat.isBlocked)
                            const Padding(
                              padding: EdgeInsets.only(left: 4),
                              child: Icon(
                                Icons.block,
                                size: 14,
                                color: kErrorColor,
                              ),
                            )
                          else if (chat.isMuted)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Icon(
                                Icons.notifications_off_outlined,
                                size: 14,
                                color: colors.textMuted,
                              ),
                            ),
                          const SizedBox(width: 6),
                          Text(
                            chat.time,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: isSelected
                                  ? kPrimaryColor
                                  : colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        chat.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.textMuted,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
