import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

class AiAvatarPreset {
  final String id;
  final String label;
  final String svg;

  const AiAvatarPreset({
    required this.id,
    required this.label,
    required this.svg,
  });
}

/// 12 WhatsApp/AI-style illustrated vector avatars (no real human photos).
const List<AiAvatarPreset> kAiAvatars = [
  // 1. Friendly AI Bot (Blue)
  AiAvatarPreset(
    id: 'ai_bot_blue',
    label: 'Nova Bot',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g1" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#38BDF8"/><stop offset="100%" stop-color="#2563EB"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g1)"/>
  <line x1="60" y1="18" x2="60" y2="30" stroke="#E0F2FE" stroke-width="5" stroke-linecap="round"/>
  <circle cx="60" cy="15" r="6" fill="#FDE047"/>
  <rect x="26" y="32" width="68" height="54" rx="22" fill="#F8FAFC"/>
  <rect x="36" y="44" width="48" height="26" rx="13" fill="#0F172A"/>
  <circle cx="49" cy="57" r="5.5" fill="#38BDF8"/>
  <circle cx="71" cy="57" r="5.5" fill="#38BDF8"/>
  <path d="M51 77 Q60 83 69 77" stroke="#2563EB" stroke-width="3.5" fill="none" stroke-linecap="round"/>
  <rect x="38" y="92" width="44" height="24" rx="12" fill="#E0F2FE"/>
</svg>''',
  ),
  // 2. Cyber Purple AI
  AiAvatarPreset(
    id: 'ai_cyber_purple',
    label: 'Cyber AI',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g2" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#A855F7"/><stop offset="100%" stop-color="#4F46E5"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g2)"/>
  <circle cx="60" cy="58" r="32" fill="#EDE9FE"/>
  <rect x="34" y="45" width="52" height="18" rx="9" fill="#1E1B4B"/>
  <rect x="42" y="51" width="14" height="6" rx="3" fill="#22D3EE"/>
  <rect x="64" y="51" width="14" height="6" rx="3" fill="#22D3EE"/>
  <path d="M50 72 Q60 79 70 72" stroke="#4F46E5" stroke-width="3.5" fill="none" stroke-linecap="round"/>
  <circle cx="26" cy="56" r="7" fill="#C4B5FD"/>
  <circle cx="94" cy="56" r="7" fill="#C4B5FD"/>
  <path d="M32 108 Q60 88 88 108" fill="#C4B5FD"/>
</svg>''',
  ),
  // 3. Mint WhatsApp-style Character
  AiAvatarPreset(
    id: 'ai_mint_buddy',
    label: 'Mint Buddy',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g3" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#34D399"/><stop offset="100%" stop-color="#059669"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g3)"/>
  <circle cx="60" cy="54" r="28" fill="#FEF3C7"/>
  <path d="M32 50 C34 26 86 26 88 50 C78 40 42 40 32 50 Z" fill="#064E3B"/>
  <circle cx="49" cy="55" r="4" fill="#0F172A"/>
  <circle cx="71" cy="55" r="4" fill="#0F172A"/>
  <circle cx="43" cy="62" r="4" fill="#FCA5A5" opacity="0.6"/>
  <circle cx="77" cy="62" r="4" fill="#FCA5A5" opacity="0.6"/>
  <path d="M51 66 Q60 73 69 66" stroke="#0F172A" stroke-width="3.2" fill="none" stroke-linecap="round"/>
  <path d="M26 112 C32 88 88 88 94 112" fill="#ECFDF5"/>
</svg>''',
  ),
  // 4. Cool Shades Character (Amber)
  AiAvatarPreset(
    id: 'ai_cool_amber',
    label: 'Sunny Cool',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g4" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#FBBF24"/><stop offset="100%" stop-color="#EA580C"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g4)"/>
  <circle cx="60" cy="56" r="29" fill="#FFEDD5"/>
  <path d="M30 48 C34 24 86 24 90 48 C82 36 38 36 30 48 Z" fill="#7C2D12"/>
  <rect x="35" y="48" width="22" height="14" rx="6" fill="#0F172A"/>
  <rect x="63" y="48" width="22" height="14" rx="6" fill="#0F172A"/>
  <line x1="57" y1="54" x2="63" y2="54" stroke="#0F172A" stroke-width="3"/>
  <path d="M50 71 Q60 77 70 71" stroke="#7C2D12" stroke-width="3.2" fill="none" stroke-linecap="round"/>
  <path d="M26 112 C32 88 88 88 94 112" fill="#FFF7ED"/>
</svg>''',
  ),
  // 5. Space Astronaut
  AiAvatarPreset(
    id: 'ai_astronaut',
    label: 'Astro',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g5" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#1E293B"/><stop offset="100%" stop-color="#0F172A"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g5)"/>
  <circle cx="22" cy="28" r="2.5" fill="#FDE047"/>
  <circle cx="96" cy="24" r="2" fill="#93C5FD"/>
  <circle cx="100" cy="78" r="2.5" fill="#FDE047"/>
  <circle cx="60" cy="56" r="33" fill="#F8FAFC"/>
  <rect x="35" y="38" width="50" height="34" rx="17" fill="#0284C7"/>
  <path d="M44 46 Q52 42 62 45" stroke="#BAE6FD" stroke-width="3" fill="none" stroke-linecap="round"/>
  <circle cx="50" cy="57" r="3.5" fill="#FFFFFF"/>
  <circle cx="70" cy="57" r="3.5" fill="#FFFFFF"/>
  <path d="M26 114 C34 90 86 90 94 114" fill="#E2E8F0"/>
</svg>''',
  ),
  // 6. Cute Cat Avatar
  AiAvatarPreset(
    id: 'ai_cat',
    label: 'Pixel Cat',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g6" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#FB7185"/><stop offset="100%" stop-color="#E11D48"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g6)"/>
  <polygon points="32,54 36,24 56,40" fill="#FFF1F2"/>
  <polygon points="88,54 84,24 64,40" fill="#FFF1F2"/>
  <polygon points="37,48 39,31 50,41" fill="#FDA4AF"/>
  <polygon points="83,48 81,31 70,41" fill="#FDA4AF"/>
  <circle cx="60" cy="64" r="30" fill="#FFF1F2"/>
  <circle cx="48" cy="60" r="4.5" fill="#0F172A"/>
  <circle cx="72" cy="60" r="4.5" fill="#0F172A"/>
  <polygon points="56,68 64,68 60,73" fill="#FB7185"/>
  <path d="M52 76 Q60 82 68 76" stroke="#0F172A" stroke-width="2.8" fill="none" stroke-linecap="round"/>
</svg>''',
  ),
  // 7. Fox Avatar
  AiAvatarPreset(
    id: 'ai_fox',
    label: 'Clever Fox',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g7" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#2DD4BF"/><stop offset="100%" stop-color="#0D9488"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g7)"/>
  <polygon points="30,54 34,22 55,40" fill="#F97316"/>
  <polygon points="90,54 86,22 65,40" fill="#F97316"/>
  <circle cx="60" cy="64" r="30" fill="#F97316"/>
  <path d="M32 66 Q60 98 88 66 Q72 72 60 62 Q48 72 32 66 Z" fill="#FFF7ED"/>
  <circle cx="48" cy="59" r="4" fill="#0F172A"/>
  <circle cx="72" cy="59" r="4" fill="#0F172A"/>
  <circle cx="60" cy="70" r="4" fill="#0F172A"/>
</svg>''',
  ),
  // 8. Panda Avatar
  AiAvatarPreset(
    id: 'ai_panda',
    label: 'Zen Panda',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g8" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#60A5FA"/><stop offset="100%" stop-color="#6366F1"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g8)"/>
  <circle cx="36" cy="36" r="12" fill="#0F172A"/>
  <circle cx="84" cy="36" r="12" fill="#0F172A"/>
  <circle cx="60" cy="64" r="32" fill="#FFFFFF"/>
  <ellipse cx="47" cy="60" rx="9" ry="11" fill="#0F172A"/>
  <ellipse cx="73" cy="60" rx="9" ry="11" fill="#0F172A"/>
  <circle cx="48" cy="58" r="3.2" fill="#FFFFFF"/>
  <circle cx="72" cy="58" r="3.2" fill="#FFFFFF"/>
  <ellipse cx="60" cy="70" rx="5" ry="3.5" fill="#0F172A"/>
  <path d="M53 77 Q60 82 67 77" stroke="#0F172A" stroke-width="2.8" fill="none" stroke-linecap="round"/>
</svg>''',
  ),
  // 9. Headphones DJ Character
  AiAvatarPreset(
    id: 'ai_dj',
    label: 'Beat Wave',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g9" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#EC4899"/><stop offset="100%" stop-color="#8B5CF6"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g9)"/>
  <path d="M28 58 C28 28 92 28 92 58" stroke="#F8FAFC" stroke-width="7" fill="none" stroke-linecap="round"/>
  <rect x="20" y="50" width="12" height="22" rx="6" fill="#0F172A"/>
  <rect x="88" y="50" width="12" height="22" rx="6" fill="#0F172A"/>
  <circle cx="60" cy="62" r="27" fill="#FDE68A"/>
  <circle cx="50" cy="60" r="4" fill="#0F172A"/>
  <circle cx="70" cy="60" r="4" fill="#0F172A"/>
  <path d="M50 72 Q60 79 70 72" stroke="#0F172A" stroke-width="3.2" fill="none" stroke-linecap="round"/>
</svg>''',
  ),
  // 10. Friendly Alien
  AiAvatarPreset(
    id: 'ai_alien',
    label: 'Orbit',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g10" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#10B981"/><stop offset="100%" stop-color="#047857"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g10)"/>
  <line x1="44" y1="30" x2="36" y2="18" stroke="#A7F3D0" stroke-width="4" stroke-linecap="round"/>
  <line x1="76" y1="30" x2="84" y2="18" stroke="#A7F3D0" stroke-width="4" stroke-linecap="round"/>
  <circle cx="35" cy="17" r="5" fill="#FDE047"/>
  <circle cx="85" cy="17" r="5" fill="#FDE047"/>
  <ellipse cx="60" cy="62" rx="30" ry="33" fill="#A7F3D0"/>
  <ellipse cx="47" cy="58" rx="7" ry="10" fill="#064E3B"/>
  <ellipse cx="73" cy="58" rx="7" ry="10" fill="#064E3B"/>
  <circle cx="49" cy="55" r="2.5" fill="#FFFFFF"/>
  <circle cx="75" cy="55" r="2.5" fill="#FFFFFF"/>
  <path d="M51 77 Q60 83 69 77" stroke="#064E3B" stroke-width="3.2" fill="none" stroke-linecap="round"/>
</svg>''',
  ),
  // 11. Owl Scholar
  AiAvatarPreset(
    id: 'ai_owl',
    label: 'Wise Owl',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g11" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#0EA5E9"/><stop offset="100%" stop-color="#0369A1"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g11)"/>
  <ellipse cx="60" cy="68" rx="32" ry="36" fill="#92400E"/>
  <circle cx="47" cy="56" r="13" fill="#FEF3C7"/>
  <circle cx="73" cy="56" r="13" fill="#FEF3C7"/>
  <circle cx="47" cy="56" r="6" fill="#0F172A"/>
  <circle cx="73" cy="56" r="6" fill="#0F172A"/>
  <circle cx="49" cy="54" r="2.2" fill="#FFFFFF"/>
  <circle cx="75" cy="54" r="2.2" fill="#FFFFFF"/>
  <polygon points="55,66 65,66 60,76" fill="#F59E0B"/>
</svg>''',
  ),
  // 12. Ninja Shadow
  AiAvatarPreset(
    id: 'ai_ninja',
    label: 'Shadow',
    svg: '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <defs><linearGradient id="g12" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#334155"/><stop offset="100%" stop-color="#0F172A"/></linearGradient></defs>
  <circle cx="60" cy="60" r="60" fill="url(#g12)"/>
  <circle cx="60" cy="60" r="32" fill="#1E293B"/>
  <rect x="32" y="47" width="56" height="18" rx="9" fill="#FED7AA"/>
  <rect x="28" y="38" width="64" height="10" rx="5" fill="#EF4444"/>
  <circle cx="48" cy="56" r="4" fill="#0F172A"/>
  <circle cx="72" cy="56" r="4" fill="#0F172A"/>
  <path d="M26 112 C34 90 86 90 94 112" fill="#0F172A"/>
</svg>''',
  ),
];

AiAvatarPreset? findAiAvatarById(String id) {
  for (final preset in kAiAvatars) {
    if (preset.id == id) return preset;
  }
  return null;
}

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.radius,
    this.avatarId,
    this.filePath,
    this.imageBase64,
    this.fallbackAsset = 'assets/images/user_2.png',
  });

  final double radius;
  final String? avatarId;
  final String? filePath;
  final String? imageBase64;
  final String fallbackAsset;

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    if (imageBase64 != null && imageBase64!.isNotEmpty) {
      try {
        return CircleAvatar(
          radius: radius,
          backgroundImage: MemoryImage(base64Decode(imageBase64!)),
        );
      } catch (_) {}
    }

    if (!kIsWeb && filePath != null && File(filePath!).existsSync()) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: FileImage(File(filePath!)),
      );
    }

    final preset = avatarId != null ? findAiAvatarById(avatarId!) : null;
    if (preset != null) {
      return ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: SvgPicture.string(
            preset.svg,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundImage: AssetImage(fallbackAsset),
    );
  }
}
