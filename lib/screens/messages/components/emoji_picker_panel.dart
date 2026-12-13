import 'package:material_ui/material_ui.dart';

import '../../../constants.dart';
import '../../../theme.dart';

class EmojiPickerPanel extends StatefulWidget {
  const EmojiPickerPanel({
    super.key,
    required this.onEmojiSelected,
    required this.onBackspace,
  });

  final ValueChanged<String> onEmojiSelected;
  final VoidCallback onBackspace;

  @override
  State<EmojiPickerPanel> createState() => _EmojiPickerPanelState();
}

class _EmojiPickerPanelState extends State<EmojiPickerPanel> {
  int _selectedCategory = 0;

  static const List<({String label, IconData icon, List<String> emojis})>
      _categories = [
    (
      label: "Smileys",
      icon: Icons.sentiment_satisfied_alt,
      emojis: [
        "😀", "😃", "😄", "😁", "😆", "😅", "🤣", "😂", "🙂", "🙃",
        "😉", "😊", "😇", "🥰", "😍", "🤩", "😘", "😗", "😚", "😙",
        "🥲", "😋", "😛", "😜", "🤪", "😝", "🤑", "🤗", "🤭", "🤫",
        "🤔", "🤐", "🤨", "😐", "😑", "😶", "😏", "😒", "🙄", "😬",
        "😮‍💨", "🤥", "😌", "😔", "😪", "🤤", "😴", "😷", "🤒", "🤕",
        "🤢", "🤮", "🤧", "🥵", "🥶", "🥴", "😵", "🤯", "🤠", "🥳",
        "🥸", "😎", "🤓", "🧐", "😕", "😟", "🙁", "☹️", "😮", "😯",
        "😲", "😳", "🥺", "😦", "😧", "😨", "😰", "😥", "😢", "😭",
        "😱", "😖", "😣", "😞", "😓", "😩", "😫", "🥱", "😤", "😡",
        "😠", "🤬", "😈", "👿", "💀", "☠️", "💩", "🤡", "👻", "👽",
      ],
    ),
    (
      label: "Gestures",
      icon: Icons.waving_hand,
      emojis: [
        "👋", "🤚", "🖐️", "✋", "🖖", "👌", "🤌", "🤏", "✌️", "🤞",
        "🤟", "🤘", "🤙", "👈", "👉", "👆", "🖕", "👇", "☝️", "👍",
        "👎", "✊", "👊", "🤛", "🤜", "👏", "🙌", "👐", "🤲", "🤝",
        "🙏", "✍️", "💅", "🤳", "💪", "🦾", "👀", "👁️", "🧠", "🫀",
        "🙋", "🙆", "🙅", "🤷", "🤦", "💁", "🙇", "💃", "🕺", "🏃",
      ],
    ),
    (
      label: "Hearts",
      icon: Icons.favorite,
      emojis: [
        "❤️", "🧡", "💛", "💚", "💙", "💜", "🖤", "🤍", "🤎", "💔",
        "❤️‍🔥", "❤️‍🩹", "❣️", "💕", "💞", "💓", "💗", "💖", "💘", "💝",
        "💟", "💌", "💋", "💯", "💢", "💥", "💫", "💦", "💨", "💬",
        "💭", "💤", "✨", "⭐", "🌟", "🔥", "⚡", "🎉", "🎊", "🎈",
      ],
    ),
    (
      label: "Animals",
      icon: Icons.pets,
      emojis: [
        "🐶", "🐱", "🐭", "🐹", "🐰", "🦊", "🐻", "🐼", "🐨", "🐯",
        "🦁", "🐮", "🐷", "🐸", "🐵", "🙈", "🙉", "🙊", "🐔", "🐧",
        "🐦", "🐤", "🦆", "🦅", "🦉", "🦇", "🐺", "🐗", "🐴", "🦄",
        "🐝", "🦋", "🐌", "🐞", "🐢", "🐍", "🦎", "🦖", "🐙", "🐬",
        "🐳", "🦈", "🌸", "🌹", "🌺", "🌻", "🌼", "🌷", "🌱", "🌴",
      ],
    ),
    (
      label: "Food",
      icon: Icons.fastfood,
      emojis: [
        "🍏", "🍎", "🍐", "🍊", "🍋", "🍌", "🍉", "🍇", "🍓", "🫐",
        "🍒", "🍑", "🥭", "🍍", "🥥", "🥝", "🍅", "🥑", "🥦", "🌽",
        "🥐", "🍞", "🧀", "🥚", "🥞", "🧇", "🥓", "🍔", "🍟", "🍕",
        "🌭", "🥪", "🌮", "🌯", "🥗", "🍝", "🍜", "🍲", "🍣", "🍤",
        "🍦", "🍩", "🍪", "🎂", "🍰", "🍫", "🍿", "☕", "🍵", "🥤",
      ],
    ),
    (
      label: "Activities",
      icon: Icons.sports_soccer,
      emojis: [
        "⚽", "🏀", "🏈", "⚾", "🎾", "🏐", "🏉", "🎱", "🏓", "🏸",
        "🥊", "🥋", "⛳", "⛸️", "🎿", "🏄", "🏊", "🚴", "🏆", "🥇",
        "🥈", "🥉", "🏅", "🎖️", "🎫", "🎭", "🎨", "🎬", "🎤", "🎧",
        "🎼", "🎹", "🥁", "🎸", "🎻", "🎲", "♟️", "🎯", "🎮", "🕹️",
      ],
    ),
    (
      label: "Travel",
      icon: Icons.flight,
      emojis: [
        "🚗", "🚕", "🚙", "🚌", "🚎", "🏎️", "🚓", "🚑", "🚒", "🚐",
        "🛻", "🚚", "🚲", "🛵", "🏍️", "✈️", "🚀", "🛸", "🚁", "⛵",
        "🚢", "🏠", "🏡", "🏢", "🏥", "🏦", "🏨", "🏫", "🏰", "🗼",
        "🗽", "🌍", "🌎", "🌏", "☀️", "🌤️", "⛅", "🌧️", "⛈️", "🌈",
        "🌙", "⭐", "❄️", "⛄", "🏖️", "🏜️", "🏝️", "⛰️", "🌋", "🏕️",
      ],
    ),
    (
      label: "Objects",
      icon: Icons.lightbulb_outline,
      emojis: [
        "⌚", "📱", "💻", "⌨️", "🖥️", "🖨️", "🖱️", "📷", "📸", "📹",
        "🎥", "📞", "☎️", "📺", "📻", "⏰", "⏳", "🔋", "🔌", "💡",
        "🔦", "💰", "💳", "💎", "🔧", "🔨", "⚙️", "🔒", "🔓", "🔑",
        "📦", "📫", "📝", "✏️", "📌", "📎", "✂️", "📅", "📊", "📈",
        "📚", "📖", "🎁", "🎀", "🛒", "💊", "🩺", "🎵", "🔔", "📣",
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final activeCategory = _categories[_selectedCategory];
    return Container(
      height: 250,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.border),
        ),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 42,
            child: Row(
              children: [
                Expanded(
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      final cat = _categories[index];
                      final isSelected = index == _selectedCategory;
                      return IconButton(
                        tooltip: cat.label,
                        icon: Icon(
                          cat.icon,
                          size: 20,
                          color: isSelected
                              ? kPrimaryColor
                              : Theme.of(context)
                                  .textTheme
                                  .bodyLarge!
                                  .color!
                                  .withValues(alpha: 0.55),
                        ),
                        onPressed: () =>
                            setState(() => _selectedCategory = index),
                      );
                    },
                  ),
                ),
                IconButton(
                  tooltip: "Backspace",
                  icon: const Icon(Icons.backspace_outlined, size: 20),
                  onPressed: widget.onBackspace,
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 44,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: activeCategory.emojis.length,
              itemBuilder: (context, index) {
                final emoji = activeCategory.emojis[index];
                return InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => widget.onEmojiSelected(emoji),
                  child: Center(
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 24),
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
