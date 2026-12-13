import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/chat_message.dart';
import '../../../theme.dart';

class ChatSticker {
  final String id;
  final String label;
  final String category;
  final String meaning;
  final String svg;

  const ChatSticker({
    required this.id,
    required this.label,
    required this.category,
    required this.meaning,
    required this.svg,
  });
}

String _badgeStickerSvg({
  required String bgStart,
  required String bgEnd,
  required String topEmoji,
  required String caption,
  String captionColor = '#FFFFFF',
  double fontSize = 18,
}) {
  return '''
<svg viewBox="0 0 140 140" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="$bgStart"/>
      <stop offset="100%" stop-color="$bgEnd"/>
    </linearGradient>
  </defs>
  <rect x="8" y="8" width="124" height="124" rx="34" fill="#FFFFFF"/>
  <rect x="14" y="14" width="112" height="112" rx="28" fill="url(#bg)"/>
  <circle cx="34" cy="30" r="6" fill="#FFFFFF" opacity="0.22"/>
  <circle cx="110" cy="36" r="4" fill="#FFFFFF" opacity="0.22"/>
  <text x="70" y="72" text-anchor="middle" font-size="44">$topEmoji</text>
  <rect x="24" y="88" width="92" height="28" rx="14" fill="#0F172A" opacity="0.25"/>
  <text x="70" y="108" text-anchor="middle" font-family="sans-serif" font-weight="800" font-size="$fontSize" fill="$captionColor">$caption</text>
</svg>''';
}

final List<ChatSticker> kChatStickers = [
  // Reactions
  ChatSticker(
    id: 'stk_lol',
    label: 'LOL',
    category: 'Reactions',
    meaning: 'Laughing out loud sticker',
    svg: _badgeStickerSvg(
      bgStart: '#FBBF24',
      bgEnd: '#F97316',
      topEmoji: '😂',
      caption: 'LOL!',
    ),
  ),
  ChatSticker(
    id: 'stk_love',
    label: 'LOVE',
    category: 'Reactions',
    meaning: 'Sending love sticker',
    svg: _badgeStickerSvg(
      bgStart: '#FB7185',
      bgEnd: '#E11D48',
      topEmoji: '❤️',
      caption: 'LOVE IT',
      fontSize: 16,
    ),
  ),
  ChatSticker(
    id: 'stk_fire',
    label: 'FIRE',
    category: 'Reactions',
    meaning: 'That is fire / awesome sticker',
    svg: _badgeStickerSvg(
      bgStart: '#F97316',
      bgEnd: '#DC2626',
      topEmoji: '🔥',
      caption: 'ON FIRE',
      fontSize: 16,
    ),
  ),
  ChatSticker(
    id: 'stk_ok',
    label: 'OK',
    category: 'Reactions',
    meaning: 'Thumbs up OK sticker',
    svg: _badgeStickerSvg(
      bgStart: '#34D399',
      bgEnd: '#059669',
      topEmoji: '👍',
      caption: 'ALL GOOD',
      fontSize: 14,
    ),
  ),
  ChatSticker(
    id: 'stk_wow',
    label: 'WOW',
    category: 'Reactions',
    meaning: 'Shocked WOW sticker',
    svg: _badgeStickerSvg(
      bgStart: '#38BDF8',
      bgEnd: '#2563EB',
      topEmoji: '😮',
      caption: 'NO WAY!',
      fontSize: 15,
    ),
  ),
  ChatSticker(
    id: 'stk_gg',
    label: 'GG',
    category: 'Reactions',
    meaning: 'GG / Nice job sticker',
    svg: _badgeStickerSvg(
      bgStart: '#A855F7',
      bgEnd: '#4F46E5',
      topEmoji: '🎮',
      caption: 'GG BRO',
      fontSize: 16,
    ),
  ),

  // Egyptian (مصري)
  ChatSticker(
    id: 'stk_eg_eshta',
    label: 'قشطة',
    category: 'مصري',
    meaning: 'قشطة (تمام وموافق جداً) - Egyptian sticker',
    svg: _badgeStickerSvg(
      bgStart: '#10B981',
      bgEnd: '#047857',
      topEmoji: '👌',
      caption: 'قشطة!',
      fontSize: 18,
    ),
  ),
  ChatSticker(
    id: 'stk_eg_yalla',
    label: 'يلا بينا',
    category: 'مصري',
    meaning: 'يلا بينا (Let us go!) - Egyptian sticker',
    svg: _badgeStickerSvg(
      bgStart: '#3B82F6',
      bgEnd: '#1D4ED8',
      topEmoji: '🚀',
      caption: 'يلا بينا',
      fontSize: 16,
    ),
  ),
  ChatSticker(
    id: 'stk_eg_fol',
    label: 'فل أوي',
    category: 'مصري',
    meaning: 'فل أوي (Awesome!) - Egyptian sticker',
    svg: _badgeStickerSvg(
      bgStart: '#F59E0B',
      bgEnd: '#D97706',
      topEmoji: '😎',
      caption: 'فل أوي',
      fontSize: 17,
    ),
  ),
  ChatSticker(
    id: 'stk_eg_teslam',
    label: 'تسلم يا كبير',
    category: 'مصري',
    meaning: 'تسلم يا كبير (Thanks a lot!) - Egyptian sticker',
    svg: _badgeStickerSvg(
      bgStart: '#8B5CF6',
      bgEnd: '#6D28D9',
      topEmoji: '🙏',
      caption: 'تسلم',
      fontSize: 18,
    ),
  ),
  ChatSticker(
    id: 'stk_eg_ya3am',
    label: 'يا عم!',
    category: 'مصري',
    meaning: 'يا عم (Come on man!) - Egyptian sticker',
    svg: _badgeStickerSvg(
      bgStart: '#EC4899',
      bgEnd: '#BE185D',
      topEmoji: '🤦‍♂️',
      caption: 'يا عم!',
      fontSize: 18,
    ),
  ),
  ChatSticker(
    id: 'stk_eg_gamd',
    label: 'جامد أوي',
    category: 'مصري',
    meaning: 'جامد أوي (So cool!) - Egyptian sticker',
    svg: _badgeStickerSvg(
      bgStart: '#06B6D4',
      bgEnd: '#0E7490',
      topEmoji: '⚡',
      caption: 'جامد!',
      fontSize: 18,
    ),
  ),

  // Cute & Fun
  ChatSticker(
    id: 'stk_coffee',
    label: 'Coffee',
    category: 'Fun',
    meaning: 'Coffee time sticker',
    svg: _badgeStickerSvg(
      bgStart: '#D97706',
      bgEnd: '#78350F',
      topEmoji: '☕',
      caption: 'COFFEE',
      fontSize: 15,
    ),
  ),
  ChatSticker(
    id: 'stk_party',
    label: 'Party',
    category: 'Fun',
    meaning: 'Party celebration sticker',
    svg: _badgeStickerSvg(
      bgStart: '#F43F5E',
      bgEnd: '#9333EA',
      topEmoji: '🎉',
      caption: 'PARTY!',
      fontSize: 16,
    ),
  ),
  ChatSticker(
    id: 'stk_sleepy',
    label: 'Sleepy',
    category: 'Fun',
    meaning: 'Sleepy / Goodnight sticker',
    svg: _badgeStickerSvg(
      bgStart: '#334155',
      bgEnd: '#0F172A',
      topEmoji: '😴',
      caption: 'ZZZ...',
      fontSize: 17,
    ),
  ),
  ChatSticker(
    id: 'stk_cat',
    label: 'Cat',
    category: 'Fun',
    meaning: 'Cute cat hi sticker',
    svg: _badgeStickerSvg(
      bgStart: '#FB7185',
      bgEnd: '#F97316',
      topEmoji: '🐱',
      caption: 'MEOW!',
      fontSize: 16,
    ),
  ),
  ChatSticker(
    id: 'stk_bot',
    label: 'Bot',
    category: 'Fun',
    meaning: 'Beep boop AI bot sticker',
    svg: _badgeStickerSvg(
      bgStart: '#2563EB',
      bgEnd: '#4F46E5',
      topEmoji: '🤖',
      caption: 'BEEP!',
      fontSize: 17,
    ),
  ),
  ChatSticker(
    id: 'stk_star',
    label: 'Star',
    category: 'Fun',
    meaning: 'You are a star sticker',
    svg: _badgeStickerSvg(
      bgStart: '#14B8A6',
      bgEnd: '#0284C7',
      topEmoji: '🌟',
      caption: 'STAR!',
      fontSize: 17,
    ),
  ),
];

ChatSticker? findStickerById(String id) {
  for (final s in kChatStickers) {
    if (s.id == id) return s;
  }
  return null;
}

class StickerMessage extends StatelessWidget {
  const StickerMessage({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final sticker = findStickerById(message.text);
    if (sticker == null) {
      return const SizedBox(width: 110, height: 110);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: SvgPicture.string(
        sticker.svg,
        width: 126,
        height: 126,
      ),
    );
  }
}

class StickerPickerPanel extends StatefulWidget {
  const StickerPickerPanel({
    super.key,
    required this.onStickerSelected,
  });

  final ValueChanged<ChatSticker> onStickerSelected;

  @override
  State<StickerPickerPanel> createState() => _StickerPickerPanelState();
}

class _StickerPickerPanelState extends State<StickerPickerPanel> {
  static const List<String> _categories = ['Reactions', 'مصري', 'Fun'];
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final activeCategory = _categories[_selectedIndex];
    final items = kChatStickers
        .where((s) => s.category == activeCategory)
        .toList();

    return Container(
      height: 260,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: List.generate(_categories.length, (index) {
                final selected = index == _selectedIndex;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_categories[index]),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedIndex = index),
                  ),
                );
              }),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 108,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final sticker = items[index];
                return Tooltip(
                  message: sticker.label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => widget.onStickerSelected(sticker),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: SvgPicture.string(sticker.svg),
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
