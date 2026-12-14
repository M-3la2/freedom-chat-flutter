import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'chat_message.dart';

class Chat {
  String name;
  String image;
  String? imageFilePath;
  String lastMessage;
  String time;
  bool isActive;
  String bio;
  String phone;
  String email;
  String personality;
  String replyLanguage; // 'auto', 'en', 'ar_eg'
  int age;
  String city;
  bool isBlocked;
  bool isMuted;
  bool isPinned;
  final List<ChatMessage> messages;

  Chat({
    this.name = '',
    this.lastMessage = '',
    this.image = '',
    this.imageFilePath,
    this.time = '',
    this.isActive = false,
    this.bio = 'Available on Freedom Chat',
    this.phone = '+1 (555) 010-2020',
    this.email = 'contact@example.com',
    this.personality = 'Friendly',
    this.replyLanguage = 'auto',
    this.age = 26,
    this.city = 'Cairo',
    this.isBlocked = false,
    this.isMuted = false,
    this.isPinned = false,
    List<ChatMessage>? messages,
  }) : messages = messages ?? [];

  ImageProvider get avatarProvider {
    if (!kIsWeb &&
        imageFilePath != null &&
        File(imageFilePath!).existsSync()) {
      return FileImage(File(imageFilePath!));
    }
    return AssetImage(image);
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'image': image,
        'imageFilePath': imageFilePath,
        'lastMessage': lastMessage,
        'time': time,
        'isActive': isActive,
        'bio': bio,
        'phone': phone,
        'email': email,
        'personality': personality,
        'replyLanguage': replyLanguage,
        'age': age,
        'city': city,
        'isBlocked': isBlocked,
        'isMuted': isMuted,
        'isPinned': isPinned,
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory Chat.fromJson(Map<String, dynamic> json) {
    final rawMessages = (json['messages'] as List<dynamic>?) ?? const [];
    return Chat(
      name: (json['name'] as String?) ?? '',
      image: (json['image'] as String?) ?? 'assets/images/user.png',
      imageFilePath: json['imageFilePath'] as String?,
      lastMessage: (json['lastMessage'] as String?) ?? '',
      time: (json['time'] as String?) ?? '',
      isActive: (json['isActive'] as bool?) ?? false,
      bio: (json['bio'] as String?) ?? 'Available on Freedom Chat',
      phone: (json['phone'] as String?) ?? '+1 (555) 010-2020',
      email: (json['email'] as String?) ?? 'contact@example.com',
      personality: (json['personality'] as String?) ?? 'Friendly',
      replyLanguage: (json['replyLanguage'] as String?) ?? 'auto',
      age: (json['age'] as int?) ?? 26,
      city: (json['city'] as String?) ?? 'Cairo',
      isBlocked: (json['isBlocked'] as bool?) ?? false,
      isMuted: (json['isMuted'] as bool?) ?? false,
      isPinned: (json['isPinned'] as bool?) ?? false,
      messages: rawMessages
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList(),
    );
  }
}

void bumpChatToTop(Chat chat) {
  chatsData.remove(chat);
  if (chat.isPinned) {
    chatsData.insert(0, chat);
  } else {
    final firstUnpinnedIndex = chatsData.indexWhere((c) => !c.isPinned);
    if (firstUnpinnedIndex == -1) {
      chatsData.add(chat);
    } else {
      chatsData.insert(firstUnpinnedIndex, chat);
    }
  }
}

void sortChatsByPinned() {
  final pinned = chatsData.where((c) => c.isPinned).toList();
  final unpinned = chatsData.where((c) => !c.isPinned).toList();
  chatsData
    ..clear()
    ..addAll(pinned)
    ..addAll(unpinned);
}

const Set<String> kLegacyDummyChatNames = {
  'Jenny Wilson',
  'Esther Howard',
  'Ralph Edwards',
  'Jacob Jones',
  'Albert Flores',
};

Chat createDefaultAiAssistantChat() => Chat(
      name: "AI Assistant",
      lastMessage: "Ask me anything in Arabic or English ✨",
      image: "ai_bot_blue",
      time: "Online",
      isActive: true,
      isPinned: true,
      bio: "Smart AI Assistant • Ready to help with anything",
      phone: "AI Service",
      email: "ai@freedomchat.app",
      personality: "Helpful",
      replyLanguage: "auto",
      messages: [
        ChatMessage(
          text:
              "أهلاً بيك! أنا المساعد الذكي بتاعك 🤖✨\nاسألني في أي حاجة (مذاكرة، برمجة، تلخيص، ترجمة، أفكار) بالعربي أو بالإنجليزي، وتقدر تبعتلي صور أو فويس كمان!",
          messageType: ChatMessageType.text,
          messageStatus: MessageStatus.viewed,
          isSender: false,
        ),
      ],
    );

List<Chat> chatsData = [
  createDefaultAiAssistantChat(),
];
