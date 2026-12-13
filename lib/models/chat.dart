import 'dart:io';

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
    if (imageFilePath != null && File(imageFilePath!).existsSync()) {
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

List<Chat> chatsData = [
  Chat(
    name: "Jenny Wilson",
    lastMessage: "Hope you are doing well...",
    image: "assets/images/user.png",
    time: "3m ago",
    isActive: false,
    bio: "Product Designer • Coffee & Travel",
    phone: "+1 (555) 340-1122",
    email: "jenny.wilson@example.com",
    personality: "Friendly",
    age: 26,
    city: "Austin",
    messages: [
      ChatMessage(
        text: "Hey! Long time no see.",
        messageType: ChatMessageType.text,
        messageStatus: MessageStatus.viewed,
        isSender: false,
      ),
      ChatMessage(
        text: "Hi Jenny! Yeah, been super busy lately.",
        messageType: ChatMessageType.text,
        messageStatus: MessageStatus.viewed,
        isSender: true,
      ),
      ChatMessage(
        text: "Hope you are doing well...",
        messageType: ChatMessageType.text,
        messageStatus: MessageStatus.viewed,
        isSender: false,
      ),
    ],
  ),
  Chat(
    name: "Esther Howard",
    lastMessage: "Hello Abdullah! I am...",
    image: "assets/images/user_2.png",
    time: "8m ago",
    isActive: true,
    bio: "Software Engineer • Flutter & AI",
    phone: "+1 (555) 492-8811",
    email: "esther.howard@example.com",
    personality: "Tech-savvy",
    age: 25,
    city: "Cairo",
    messages: List<ChatMessage>.from(demeChatMessages),
  ),
  Chat(
    name: "Ralph Edwards",
    lastMessage: "Do you have update...",
    image: "assets/images/user_3.png",
    time: "5d ago",
    isActive: false,
    bio: "Project Lead • Always shipping",
    phone: "+1 (555) 781-4430",
    email: "ralph.edwards@example.com",
    personality: "Professional",
    age: 31,
    city: "London",
    messages: [
      ChatMessage(
        text: "Hey, how is the project going?",
        messageType: ChatMessageType.text,
        messageStatus: MessageStatus.viewed,
        isSender: false,
      ),
      ChatMessage(
        text: "Almost done, wrapping up testing.",
        messageType: ChatMessageType.text,
        messageStatus: MessageStatus.viewed,
        isSender: true,
      ),
      ChatMessage(
        text: "Do you have update...",
        messageType: ChatMessageType.text,
        messageStatus: MessageStatus.viewed,
        isSender: false,
      ),
    ],
  ),
  Chat(
    name: "Jacob Jones",
    lastMessage: "You’re welcome :)",
    image: "assets/images/user_4.png",
    time: "5d ago",
    isActive: true,
    bio: "UI/UX Specialist • Minimalist",
    phone: "+1 (555) 619-7704",
    email: "jacob.jones@example.com",
    personality: "Funny",
    age: 24,
    city: "Toronto",
    messages: [
      ChatMessage(
        text: "Thanks a lot for helping with the design!",
        messageType: ChatMessageType.text,
        messageStatus: MessageStatus.viewed,
        isSender: true,
      ),
      ChatMessage(
        text: "You’re welcome :)",
        messageType: ChatMessageType.text,
        messageStatus: MessageStatus.viewed,
        isSender: false,
      ),
    ],
  ),
  Chat(
    name: "Albert Flores",
    lastMessage: "Thanks",
    image: "assets/images/user_5.png",
    time: "6d ago",
    isActive: false,
    bio: "Creative Director",
    phone: "+1 (555) 905-3321",
    email: "albert.flores@example.com",
    personality: "Friendly",
    age: 28,
    city: "New York",
    messages: [
      ChatMessage(
        text: "I sent over the files you asked for.",
        messageType: ChatMessageType.text,
        messageStatus: MessageStatus.viewed,
        isSender: true,
      ),
      ChatMessage(
        text: "Thanks",
        messageType: ChatMessageType.text,
        messageStatus: MessageStatus.viewed,
        isSender: false,
      ),
    ],
  ),
];
