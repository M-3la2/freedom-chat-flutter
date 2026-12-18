import 'package:material_ui/material_ui.dart';

class ChatThemePreset {
  final String id;
  final String label;
  final Color swatch;
  final Color lightCanvas;
  final Color darkCanvas;
  final Color sentBubble;
  final Color lightReceivedBubble;
  final Color darkReceivedBubble;

  const ChatThemePreset({
    required this.id,
    required this.label,
    required this.swatch,
    required this.lightCanvas,
    required this.darkCanvas,
    required this.sentBubble,
    required this.lightReceivedBubble,
    required this.darkReceivedBubble,
  });

  Color canvasFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkCanvas : lightCanvas;

  Color receivedFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkReceivedBubble : lightReceivedBubble;
}

const List<ChatThemePreset> kChatThemes = [
  ChatThemePreset(
    id: 'default',
    label: 'Default',
    swatch: Color(0xFF2563EB),
    lightCanvas: Color(0xFFF8FAFC),
    darkCanvas: Color(0xFF0B1120),
    sentBubble: Color(0xFF2563EB),
    lightReceivedBubble: Color(0xFFF1F5FD),
    darkReceivedBubble: Color(0xFF1E293B),
  ),
  ChatThemePreset(
    id: 'whatsapp',
    label: 'WhatsApp Emerald',
    swatch: Color(0xFF059669),
    lightCanvas: Color(0xFFECFDF5),
    darkCanvas: Color(0xFF071A15),
    sentBubble: Color(0xFF059669),
    lightReceivedBubble: Color(0xFFFFFFFF),
    darkReceivedBubble: Color(0xFF122C25),
  ),
  ChatThemePreset(
    id: 'ocean',
    label: 'Ocean Teal',
    swatch: Color(0xFF0284C7),
    lightCanvas: Color(0xFFF0F9FF),
    darkCanvas: Color(0xFF081826),
    sentBubble: Color(0xFF0284C7),
    lightReceivedBubble: Color(0xFFFFFFFF),
    darkReceivedBubble: Color(0xFF102A40),
  ),
  ChatThemePreset(
    id: 'purple',
    label: 'Midnight Violet',
    swatch: Color(0xFF7C3AED),
    lightCanvas: Color(0xFFF5F3FF),
    darkCanvas: Color(0xFF120C24),
    sentBubble: Color(0xFF7C3AED),
    lightReceivedBubble: Color(0xFFFFFFFF),
    darkReceivedBubble: Color(0xFF21173D),
  ),
  ChatThemePreset(
    id: 'rose',
    label: 'Sunset Rose',
    swatch: Color(0xFFE11D48),
    lightCanvas: Color(0xFFFFF1F2),
    darkCanvas: Color(0xFF1F0C14),
    sentBubble: Color(0xFFE11D48),
    lightReceivedBubble: Color(0xFFFFFFFF),
    darkReceivedBubble: Color(0xFF331522),
  ),
  ChatThemePreset(
    id: 'sand',
    label: 'Warm Sand',
    swatch: Color(0xFFD97706),
    lightCanvas: Color(0xFFFFFBEB),
    darkCanvas: Color(0xFF1C160C),
    sentBubble: Color(0xFFD97706),
    lightReceivedBubble: Color(0xFFFFFFFF),
    darkReceivedBubble: Color(0xFF2E2414),
  ),
];

ChatThemePreset chatThemeById(String id) {
  return kChatThemes.firstWhere(
    (t) => t.id == id,
    orElse: () => kChatThemes.first,
  );
}
