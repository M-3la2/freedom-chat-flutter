import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/app_state.dart';
import '../models/chat.dart';
import '../models/chat_message.dart';

class SmartReplyService {
  static int _turnCounter = 0;
  static String? _cachedOllamaModel;

  static Future<String> generateReply({
    required Chat chat,
    required ChatMessage incomingMessage,
  }) async {
    // 1. Try Gemini API if user configured an API key (best for text, voice, images)
    final apiKey = appState.geminiApiKey.trim();
    if (apiKey.isNotEmpty) {
      final aiReply = await _tryGeminiReply(
        apiKey: apiKey,
        chat: chat,
        incomingMessage: incomingMessage,
      );
      if (aiReply != null && aiReply.isNotEmpty) {
        return aiReply;
      }
    }

    // 2. Try local Ollama LLM (zero config, runs on localhost:11434) for text messages on desktop
    if (!kIsWeb &&
        incomingMessage.messageType == ChatMessageType.text &&
        incomingMessage.text.trim().isNotEmpty) {
      final ollamaReply = await _tryOllamaReply(
        chat: chat,
        incomingMessage: incomingMessage,
      );
      if (ollamaReply != null && ollamaReply.isNotEmpty) {
        return ollamaReply;
      }
    }

    // 3. Natural human-like local fallback
    return _generateSmartLocalReply(
      chat: chat,
      incomingMessage: incomingMessage,
    );
  }

  static Future<String?> _detectOllamaModel() async {
    if (_cachedOllamaModel != null) return _cachedOllamaModel;
    final client = HttpClient();
    client.connectionTimeout = const Duration(milliseconds: 800);
    try {
      final req = await client.getUrl(
        Uri.parse('http://127.0.0.1:11434/api/tags'),
      );
      final res = await req.close().timeout(const Duration(seconds: 2));
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final models = decoded['models'] as List<dynamic>?;
      if (models == null || models.isEmpty) return null;
      final names = models
          .map((m) => (m['name'] as String?)?.trim() ?? '')
          .where((n) => n.isNotEmpty)
          .toList();
      if (names.isEmpty) return null;
      // Prefer strong multilingual chat models (qwen2.5, gemma, llama3) over tiny 1.5b reasoning models
      final preferred = names.firstWhere(
        (n) =>
            n.toLowerCase().contains('qwen') ||
            n.toLowerCase().contains('gemma') ||
            n.toLowerCase().contains('llama'),
        orElse: () => names.firstWhere(
          (n) => !n.toLowerCase().contains('r1'),
          orElse: () => names.first,
        ),
      );
      _cachedOllamaModel = preferred;
      return _cachedOllamaModel;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  static bool _shouldReplyInEgyptianArabic(Chat chat, String currentText) {
    if (chat.replyLanguage == 'ar_eg') return true;
    if (chat.replyLanguage == 'en') return false;
    // Auto mode: detect Arabic script or common Franco-Arabic words
    if (_containsArabic(currentText)) return true;
    final lower = currentText.toLowerCase();
    if (RegExp(r'\b(ezayak|ezayk|3amel|3amla|a5barak|akhbarak|ya3ni|yasta|habibi|shokran|tamam|mashi|wallahi|mesh|msh|eh|feen)\b')
        .hasMatch(lower)) {
      return true;
    }
    return false;
  }

  static bool _isWrongLanguageOutput(String output, {required bool expectArabic}) {
    if (output.trim().isEmpty) return true;
    // Reject CJK characters
    if (RegExp(r'[\u4E00-\u9FFF]').hasMatch(output)) return true;
    // Reject broken mixed Arabic+Latin word gibberish like "ايهvation!"
    if (RegExp(r'[\u0600-\u06FF][a-zA-Z]|[a-zA-Z][\u0600-\u06FF]')
        .hasMatch(output)) {
      return true;
    }
    if (expectArabic) {
      // Must actually contain Arabic script and not mostly Latin
      if (!_containsArabic(output)) return true;
      final latinCount = RegExp(r'[a-zA-Z]').allMatches(output).length;
      final arabicCount = RegExp(r'[\u0600-\u06FF]').allMatches(output).length;
      if (latinCount > arabicCount) return true;
      return false;
    } else {
      // Reject Spanish / non-English leakage
      if (RegExp(r'[¡¿ñáéíóúÁÉÍÓÚ]').hasMatch(output)) return true;
      if (_containsArabic(output)) return true;
      final lower = output.toLowerCase();
      if (RegExp(r'\b(hola|puedo|ayudarte|como estas|buenos|gracias|por favor|que tal)\b')
          .hasMatch(lower)) {
        return true;
      }
      return false;
    }
  }

  static bool _soundsLikeRoboticAi(String output, String userMessage) {
    final lower = output.toLowerCase();
    final userLower = userMessage.toLowerCase();
    // Catch classic AI-assistant phrases that real friends never say
    const bannedPhrases = [
      'how can i assist',
      'how may i assist',
      'how can i help you today',
      'how may i help',
      'i am here to help',
      "i'm here to help",
      'as an ai',
      'language model',
      'keep me updated on your progress',
      'doing all the work',
      'thank you for asking.',
      'كيف يمكنني مساعدتك',
      'أنا هنا لمساعدتك',
    ];
    for (final phrase in bannedPhrases) {
      if (lower.contains(phrase)) return true;
    }
    // Don't randomly repeat job title unless user asked about work/job
    if (!RegExp(r'\b(job|work|do you do|career|شغل|بتشتغل)\b').hasMatch(userLower) &&
        (lower.contains('creative director') ||
            lower.contains('software engineer') ||
            lower.contains('product designer') ||
            lower.contains('project lead'))) {
      return true;
    }
    return false;
  }

  static Future<String?> _tryOllamaReply({
    required Chat chat,
    required ChatMessage incomingMessage,
  }) async {
    final model = await _detectOllamaModel();
    if (model == null || model.isEmpty) return null;

    final expectArabic = _shouldReplyInEgyptianArabic(chat, incomingMessage.text);
    // Tiny 1.5b deepseek-r1 cannot reliably generate Arabic or avoid hallucinating
    if (model.toLowerCase().contains('deepseek-r1:1.5b')) {
      return null;
    }
    final languageRule = expectArabic
        ? 'CRITICAL: Reply ONLY in casual Egyptian Arabic (العامية المصرية) like texting a best friend on WhatsApp. Never use English, Spanish, or formal Arabic.'
        : 'CRITICAL: Reply ONLY in casual, everyday English like texting a friend on WhatsApp. NEVER use Spanish, Chinese, or formal phrases.';

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 3);
    try {
      final req = await client.postUrl(
        Uri.parse('http://127.0.0.1:11434/api/chat'),
      );
      req.headers.contentType = ContentType.json;

      final recent = chat.messages.length > 8
          ? chat.messages.sublist(chat.messages.length - 8)
          : chat.messages;

      final messages = <Map<String, String>>[
        {
          'role': 'system',
          'content':
              'You are a real human friend named ${chat.name} (age ${chat.age}, living in ${chat.city}). '
              '$languageRule '
              'STRICT RULES: '
              '1) Talk like a normal human texting a friend — short, relaxed, 3 to 15 words max. '
              '2) NEVER say "How can I assist you", "How can I help", "Thank you for asking", or anything that sounds like a chatbot/assistant. '
              '3) NEVER mention your age, city, or job unless the user specifically asks about them. '
              '4) No quotes, no markdown.',
        },
        ...recent
            .where((m) =>
                m.messageType == ChatMessageType.text &&
                m.text.isNotEmpty &&
                !_isWrongLanguageOutput(m.text, expectArabic: expectArabic))
            .map((m) => {
                  'role': m.isSender ? 'user' : 'assistant',
                  'content': m.text,
                }),
      ];

      if (messages.last['role'] != 'user') {
        messages.add({'role': 'user', 'content': incomingMessage.text});
      }

      req.write(jsonEncode({
        'model': model,
        'stream': false,
        'messages': messages,
        'options': {
          'temperature': 0.75,
          'num_predict': 1024,
        },
      }));

      final res = await req.close().timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final msg = decoded['message'] as Map<String, dynamic>?;
      var content = (msg?['content'] as String?) ?? '';
      content = content
          .replaceAll(RegExp(r'<think>[\s\S]*?</think>', multiLine: true), '')
          .trim();
      if (content.startsWith('"') && content.endsWith('"') && content.length > 2) {
        content = content.substring(1, content.length - 1).trim();
      }
      if (_isWrongLanguageOutput(content, expectArabic: expectArabic) ||
          _soundsLikeRoboticAi(content, incomingMessage.text)) {
        return null;
      }
      return content.isEmpty ? null : content;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  static bool _isAiAssistantChat(Chat chat) {
    final lower = chat.name.toLowerCase();
    return lower.contains('ai assistant') ||
        lower.contains('freedom ai') ||
        chat.email == 'ai@freedomchat.app';
  }

  static Future<String?> _tryGeminiReply({
    required String apiKey,
    required Chat chat,
    required ChatMessage incomingMessage,
  }) async {
    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=$apiKey',
      );

      final recentHistory = chat.messages.length > 12
          ? chat.messages.sublist(chat.messages.length - 12)
          : chat.messages;

      final historyLines = recentHistory.map((m) {
        final who = m.isSender ? appState.name : chat.name;
        final content = switch (m.messageType) {
          ChatMessageType.text => m.text,
          ChatMessageType.audio =>
            '[Voice message ${m.audioDurationSeconds ?? 0}s${m.text.isNotEmpty ? ": ${m.text}" : ""}]',
          ChatMessageType.image => '[Photo: ${m.fileName ?? "image"}]',
          ChatMessageType.file => '[File: ${m.fileName ?? "attachment"}]',
          ChatMessageType.video => '[Video clip]',
          ChatMessageType.sticker =>
            '[Sticker: ${m.fileName ?? m.text}]',
        };
        return '$who: $content';
      }).join('\n');

      final expectArabic =
          _shouldReplyInEgyptianArabic(chat, incomingMessage.text);
      final langInstruction = expectArabic
          ? 'Reply in clear, friendly Egyptian Arabic (العامية المصرية) unless technical terms are needed.'
          : 'Reply in clear, helpful English.';

      final isAssistant = _isAiAssistantChat(chat);
      final systemInstruction = isAssistant
          ? 'You are Freedom AI, a smart, helpful, all-purpose AI Assistant inside Freedom Chat. '
              '$langInstruction '
              'Help the user with anything they ask: coding, studying, math, writing, translation, summarizing, brainstorming, or general questions. '
              'Keep answers clear, well-structured, accurate, and directly useful. '
              'If the user sent a voice note, listen to the attached audio and answer what they asked. '
              'If the user sent a photo, analyze it and help them.'
          : 'You are ${chat.name}. $langInstruction '
              'Keep replies concise, natural, and helpful.';

      final parts = <Map<String, dynamic>>[
        {
          'text':
              '$systemInstruction\n\n'
              'Recent conversation:\n$historyLines\n\n'
              'Reply directly to the user\'s latest message without any speaker prefix.',
        },
      ];

      if (!kIsWeb) {
        final filePath = incomingMessage.filePath;
        if (filePath != null && File(filePath).existsSync()) {
          final file = File(filePath);
          final bytes = await file.readAsBytes();
          if (bytes.length < 8 * 1024 * 1024) {
            final b64 = base64Encode(bytes);
            if (incomingMessage.messageType == ChatMessageType.audio) {
              parts.add({
                'inlineData': {
                  'mimeType': 'audio/mp4',
                  'data': b64,
                },
              });
            } else if (incomingMessage.messageType == ChatMessageType.image) {
              parts.add({
                'inlineData': {
                  'mimeType': _imageMimeType(filePath),
                  'data': b64,
                },
              });
            }
          }
        }
      }

      final payload = {
        'contents': [
          {'role': 'user', 'parts': parts},
        ],
        'generationConfig': {
          'temperature': 0.7,
          'maxOutputTokens': isAssistant ? 600 : 180,
        },
      };

      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) return null;
      final content = candidates.first['content'] as Map<String, dynamic>?;
      final responseParts = content?['parts'] as List<dynamic>?;
      if (responseParts == null || responseParts.isEmpty) return null;
      final text = (responseParts.first['text'] as String?)?.trim();
      return text;
    } catch (_) {
      return null;
    }
  }

  static String _imageMimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  static bool _containsArabic(String text) {
    return RegExp(r'[\u0600-\u06FF]').hasMatch(text);
  }

  static bool _conversationPrefersArabic(Chat chat, String currentText) {
    if (chat.replyLanguage == 'ar_eg') return true;
    if (chat.replyLanguage == 'en') return false;
    if (_shouldReplyInEgyptianArabic(chat, currentText)) return true;
    for (final m in chat.messages.reversed.take(5)) {
      if (_containsArabic(m.text)) return true;
    }
    return false;
  }

  static String _generateSmartLocalReply({
    required Chat chat,
    required ChatMessage incomingMessage,
  }) {
    _turnCounter++;
    final text = incomingMessage.text.trim();
    final isArabic = _conversationPrefersArabic(chat, text);

    if (incomingMessage.messageType == ChatMessageType.audio) {
      final duration = incomingMessage.audioDurationSeconds ?? 1;
      if (text.isNotEmpty) {
        return _replyToText(
          text: text,
          isArabic: _containsArabic(text) || isArabic,
          chat: chat,
        );
      }
      if (isArabic) {
        return "وصلني الفويس ($duration ثانية)! علشان أسمع كلامك وأرد عليه بالظبط ضيف Gemini API Key في الـ Profile.";
      }
      return "Got your ${duration}s voice note! Add a Gemini API key in Profile so I can actually listen and reply to what you said.";
    }

    if (incomingMessage.messageType == ChatMessageType.image) {
      final name = incomingMessage.fileName ?? "image";
      return isArabic
          ? "الصورة وصلت ($name) 👌 حلوة أوي!"
          : "Nice photo ($name)! 👌";
    }

    if (incomingMessage.messageType == ChatMessageType.file) {
      final name = incomingMessage.fileName ?? "file";
      return isArabic
          ? "استلمت الملف ($name) 📎 هبص عليه دلوقتي."
          : "Got the file ($name) 📎 checking it out now.";
    }

    if (incomingMessage.messageType == ChatMessageType.video) {
      return isArabic ? "الفيديو وصل! هشوفه حالاً 🎬" : "Got the video! Watching now 🎬";
    }

    if (incomingMessage.messageType == ChatMessageType.sticker) {
      return isArabic ? "هههه حلو الاستيكر ده 😂" : "Haha love that sticker 😂";
    }

    if (text.isEmpty) {
      return isArabic ? "أيوه؟ معاك!" : "Yeah? What's up?";
    }

    return _replyToText(text: text, isArabic: isArabic, chat: chat);
  }

  static String _replyToText({
    required String text,
    required bool isArabic,
    required Chat chat,
  }) {
    final lower = text.toLowerCase().trim();
    final prevAssistantMsg = chat.messages.reversed
        .where((m) => !m.isSender && m.text.isNotEmpty)
        .map((m) => m.text.toLowerCase())
        .firstOrNull;

    if (isArabic) {
      if (RegExp(r'^(ام+|هم+|اه+|اوك|تمام|ماشي|هه+)$').hasMatch(text)) {
        return "في حاجة في بالك ولا إيه؟ 👀";
      }
      if (RegExp(r'^\d{1,2}$').hasMatch(text) &&
          prevAssistantMsg != null &&
          prevAssistantMsg.contains('سنة')) {
        return "ربنا يديك طول العمر! $text سنة ده أحلى سن 😊";
      }
      if (RegExp(r'سنك|عمرك|كام سنة|كم عمرك').hasMatch(text)) {
        return "عندي ${chat.age} سنة! وأنت؟";
      }
      if (RegExp(r'منين|ساكن فين|عايش فين|بلدك').hasMatch(text)) {
        return "أنا من ${chat.city}، وأنت عايش فين؟";
      }
      if (RegExp(r'بتعمل ايه|بتشتغل ايه|شغلك').hasMatch(text)) {
        return "شغال ${chat.bio} — وحالياً قاعد بدردش معاك 😊";
      }
      if (RegExp(r'السلام عليكم|سلام عليكم').hasMatch(text)) {
        return "وعليكم السلام! عامل إيه؟ 😊";
      }
      if (RegExp(r'ازيك|عامل ايه|عاملة ايه|اخبارك|أخبارك|ايه الاخبار|إيه الأخبار|كيفك')
          .hasMatch(text)) {
        return "الحمد لله كله تمام وزي الفل! أنت أخبارك إيه؟";
      }
      if (RegExp(r'اهلا|أهلا|هاي|هلا|مرحبا').hasMatch(text)) {
        return "أهلاً بيك! عامل إيه النهاردة؟";
      }
      if (RegExp(r'شكرا|شكراً|تسلم|متشكر').hasMatch(text)) {
        return "العفو يا كبير في أي وقت 🙏";
      }
      if (RegExp(r'باي|سلام|تصبح على خير').hasMatch(text)) {
        return "سلام! نتكلم تاني قريب 👋";
      }
      return "قولي أكتر، إيه الجديد عندك؟";
    }

    // Handle numeric age reply right after asking "How about you?"
    if (RegExp(r'^(i am |im |i’m |i' "'" r'm )?\d{1,2}$').hasMatch(lower) &&
        prevAssistantMsg != null &&
        prevAssistantMsg.contains('how about you')) {
      final numMatch = RegExp(r'\d{1,2}').firstMatch(lower)?.group(0) ?? text;
      return "Nice! $numMatch is a great age. What are you up to these days?";
    }

    // Casual fillers / reactions
    if (RegExp(r'^(m+|hm+|uh+|um+|ok|okay|k|kk|yep|yeah|nah|no|yes)$')
        .hasMatch(lower)) {
      const fillers = [
        "Thinking about something? 👀",
        "Haha what's on your mind?",
        "Everything good?",
      ];
      return fillers[_turnCounter % fillers.length];
    }
    if (RegExp(r'^(lol|lmao|haha+|hehe+|xd)$').hasMatch(lower)) {
      return "Haha right? 😂";
    }
    // Personal questions (age, location, job, name, activity)
    if (RegExp(r'\b(age|old are you|old r u|ur age|your age)\b').hasMatch(lower)) {
      return "I'm ${chat.age}! How about you?";
    }
    if (RegExp(r'\b(where are you from|where r u from|from\?|ur city|live)\b')
        .hasMatch(lower)) {
      return "I'm from ${chat.city}! Where are you based?";
    }
    if (RegExp(r'\b(what do you do|ur job|your job|work as)\b').hasMatch(lower)) {
      return "I'm a ${chat.bio}. What about you?";
    }
    if (RegExp(r'\b(what are you doing|wyd|wbu|what r u doing)\b')
        .hasMatch(lower)) {
      return "Just chilling and texting you right now, you?";
    }
    if (RegExp(r'\b(who are you|your name|ur name)\b').hasMatch(lower)) {
      return "I'm ${chat.name}! ${chat.age}, from ${chat.city}.";
    }
    if (RegExp(r'\b(how are you|how r u|whats up|what’s up|sup)\b')
        .hasMatch(lower)) {
      return "Doing pretty good! How's your day going?";
    }
    if (RegExp(r'\b(hi|hello|hey|yo)\b').hasMatch(lower)) {
      return "Hey! What's up? 😊";
    }
    if (RegExp(r'\b(thank|thanks|thx|ty)\b').hasMatch(lower)) {
      return "No problem at all! 🙏";
    }
    if (RegExp(r'\b(sorry|my bad)\b').hasMatch(lower)) {
      return "All good, don't worry about it!";
    }
    if (RegExp(r'\b(bye|goodbye|see you|goodnight|gn|later)\b').hasMatch(lower)) {
      return "See ya! Talk soon 👋";
    }
    if (text.contains('?')) {
      return "Hmm good question — what do you think?";
    }
    const casual = [
      "Haha fair enough! Tell me more.",
      "Oh really? What happened?",
      "Wait seriously? 👀",
    ];
    return casual[_turnCounter % casual.length];
  }
}
