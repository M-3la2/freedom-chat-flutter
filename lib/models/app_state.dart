import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../services/firebase_chat_service.dart';
import '../services/storage_service.dart';
import 'chat.dart' show kLegacyDummyChatNames;

class UserAccount {
  final String name;
  final String username;
  final String email;
  final String password;

  UserAccount({
    required this.name,
    required this.username,
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'username': username,
        'email': email,
        'password': password,
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) => UserAccount(
        name: (json['name'] as String?) ?? '',
        username: (json['username'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        password: (json['password'] as String?) ?? '',
      );
}

class CallRecord {
  final String name;
  final String image;
  final String time;
  final bool isVideo;
  final bool isOutgoing;
  final bool isMissed;

  CallRecord({
    required this.name,
    required this.image,
    required this.time,
    required this.isVideo,
    required this.isOutgoing,
    this.isMissed = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'image': image,
        'time': time,
        'isVideo': isVideo,
        'isOutgoing': isOutgoing,
        'isMissed': isMissed,
      };

  factory CallRecord.fromJson(Map<String, dynamic> json) => CallRecord(
        name: (json['name'] as String?) ?? '',
        image: (json['image'] as String?) ?? 'assets/images/user.png',
        time: (json['time'] as String?) ?? '',
        isVideo: (json['isVideo'] as bool?) ?? false,
        isOutgoing: (json['isOutgoing'] as bool?) ?? true,
        isMissed: (json['isMissed'] as bool?) ?? false,
      );
}

class AppState extends ChangeNotifier {
  static final UserAccount defaultDemoAccount = UserAccount(
    name: "Ahmed",
    username: "@ahmed22",
    email: "ahmed22@gmail.com",
    password: "222222",
  );

  // Registered local accounts (default demo account pre-loaded)
  final List<UserAccount> accounts = [
    defaultDemoAccount,
  ];

  // Editable user profile
  String name = "Ahmed";
  String username = "@ahmed22";
  String bio = "Available — building cool Flutter apps.";
  String phone = "+1 (555) 234-5678";
  String email = "ahmed22@gmail.com";
  String location = "Cairo, Egypt";
  String status = "Online";
  String avatarAsset = "ai_bot_blue";
  String? avatarFilePath;

  // Preferences
  ThemeMode themeMode = ThemeMode.light;
  bool notificationsEnabled = true;
  bool showActiveStatus = true;
  bool readReceiptsEnabled = true;
  String geminiApiKey = const String.fromEnvironment('GEMINI_API_KEY');

  // WhatsApp-style settings (synced to Firestore users/{uid}.settings)
  String lastSeenVisibility = 'Everyone'; // Everyone, My contacts, Nobody
  String profilePhotoVisibility = 'Everyone';
  bool showMessagePreviews = true;
  bool notificationSound = true;
  bool groupNotifications = true;
  bool enterToSend = true;
  String chatFontSize = 'Medium'; // Small, Medium, Large
  bool keepChatsArchived = true;
  bool autoDownloadPhotos = true;
  bool autoDownloadFiles = true;
  bool lowDataCalls = false;
  String defaultChatTheme = 'default';
  final Map<String, String> chatThemes = {};
  final Set<String> archivedRooms = {};
  final Set<String> mutedRooms = {};
  final Set<String> pinnedRooms = {};
  final Set<String> favoriteRooms = {};
  final Set<String> unreadRooms = {};

  double get chatFontScale => switch (chatFontSize) {
        'Small' => 0.9,
        'Large' => 1.15,
        _ => 1.0,
      };

  String themeFor(String chatKey) => chatThemes[chatKey] ?? defaultChatTheme;

  Map<String, dynamic> settingsToJson() => {
        'notificationsEnabled': notificationsEnabled,
        'showActiveStatus': showActiveStatus,
        'readReceiptsEnabled': readReceiptsEnabled,
        'lastSeenVisibility': lastSeenVisibility,
        'profilePhotoVisibility': profilePhotoVisibility,
        'showMessagePreviews': showMessagePreviews,
        'notificationSound': notificationSound,
        'groupNotifications': groupNotifications,
        'enterToSend': enterToSend,
        'chatFontSize': chatFontSize,
        'keepChatsArchived': keepChatsArchived,
        'autoDownloadPhotos': autoDownloadPhotos,
        'autoDownloadFiles': autoDownloadFiles,
        'lowDataCalls': lowDataCalls,
        'defaultChatTheme': defaultChatTheme,
        'chatThemes': Map<String, String>.from(chatThemes),
        'archivedRooms': archivedRooms.toList(),
        'mutedRooms': mutedRooms.toList(),
        'pinnedRooms': pinnedRooms.toList(),
        'favoriteRooms': favoriteRooms.toList(),
        'unreadRooms': unreadRooms.toList(),
        'themeMode': themeMode.name,
      };

  void loadSettingsFromJson(Map<String, dynamic>? json, {bool notify = true}) {
    if (json == null) return;
    notificationsEnabled =
        (json['notificationsEnabled'] as bool?) ?? notificationsEnabled;
    showActiveStatus = (json['showActiveStatus'] as bool?) ?? showActiveStatus;
    readReceiptsEnabled =
        (json['readReceiptsEnabled'] as bool?) ?? readReceiptsEnabled;
    lastSeenVisibility =
        (json['lastSeenVisibility'] as String?) ?? lastSeenVisibility;
    profilePhotoVisibility =
        (json['profilePhotoVisibility'] as String?) ?? profilePhotoVisibility;
    showMessagePreviews =
        (json['showMessagePreviews'] as bool?) ?? showMessagePreviews;
    notificationSound =
        (json['notificationSound'] as bool?) ?? notificationSound;
    groupNotifications =
        (json['groupNotifications'] as bool?) ?? groupNotifications;
    enterToSend = (json['enterToSend'] as bool?) ?? enterToSend;
    chatFontSize = (json['chatFontSize'] as String?) ?? chatFontSize;
    keepChatsArchived =
        (json['keepChatsArchived'] as bool?) ?? keepChatsArchived;
    autoDownloadPhotos =
        (json['autoDownloadPhotos'] as bool?) ?? autoDownloadPhotos;
    autoDownloadFiles =
        (json['autoDownloadFiles'] as bool?) ?? autoDownloadFiles;
    lowDataCalls = (json['lowDataCalls'] as bool?) ?? lowDataCalls;
    defaultChatTheme =
        (json['defaultChatTheme'] as String?) ?? defaultChatTheme;
    final themes = json['chatThemes'];
    if (themes is Map) {
      chatThemes
        ..clear()
        ..addAll(themes.map((k, v) => MapEntry('$k', '$v')));
    }
    final archived = json['archivedRooms'];
    if (archived is List) {
      archivedRooms
        ..clear()
        ..addAll(archived.map((e) => '$e'));
    }
    final muted = json['mutedRooms'];
    if (muted is List) {
      mutedRooms
        ..clear()
        ..addAll(muted.map((e) => '$e'));
    }
    final pinned = json['pinnedRooms'];
    if (pinned is List) {
      pinnedRooms
        ..clear()
        ..addAll(pinned.map((e) => '$e'));
    }
    final favs = json['favoriteRooms'];
    if (favs is List) {
      favoriteRooms
        ..clear()
        ..addAll(favs.map((e) => '$e'));
    }
    final unread = json['unreadRooms'];
    if (unread is List) {
      unreadRooms
        ..clear()
        ..addAll(unread.map((e) => '$e'));
    }
    final mode = json['themeMode'] as String?;
    if (mode != null) {
      themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == mode,
        orElse: () => themeMode,
      );
    }
    if (notify) notifyListeners();
  }

  /// Apply a settings change, persist locally and sync to the cloud.
  void updateSettings(void Function() change) {
    change();
    _commit();
    FirebaseChatService.syncSettings();
  }

  void setChatTheme(String? chatKey, String themeId) {
    updateSettings(() {
      if (chatKey == null) {
        defaultChatTheme = themeId;
      } else if (themeId == 'inherit') {
        chatThemes.remove(chatKey);
      } else {
        chatThemes[chatKey] = themeId;
      }
    });
  }

  void toggleArchived(String roomId) {
    updateSettings(() {
      if (!archivedRooms.remove(roomId)) archivedRooms.add(roomId);
    });
  }

  void toggleMuted(String roomId) {
    updateSettings(() {
      if (!mutedRooms.remove(roomId)) mutedRooms.add(roomId);
    });
  }

  void togglePinned(String roomId) {
    updateSettings(() {
      if (!pinnedRooms.remove(roomId)) pinnedRooms.add(roomId);
    });
  }

  void toggleFavorite(String roomId) {
    updateSettings(() {
      if (!favoriteRooms.remove(roomId)) favoriteRooms.add(roomId);
    });
  }

  void toggleUnread(String roomId) {
    updateSettings(() {
      if (!unreadRooms.remove(roomId)) unreadRooms.add(roomId);
    });
  }

  void markRoomRead(String roomId) {
    if (!unreadRooms.contains(roomId)) return;
    updateSettings(() {
      unreadRooms.remove(roomId);
    });
  }

  // Call history
  final List<CallRecord> calls = [];

  ImageProvider get avatarImageProvider {
    if (!kIsWeb &&
        avatarFilePath != null &&
        File(avatarFilePath!).existsSync()) {
      return FileImage(File(avatarFilePath!));
    }
    return AssetImage(avatarAsset);
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'username': username,
        'bio': bio,
        'phone': phone,
        'email': email,
        'location': location,
        'status': status,
        'avatarAsset': avatarAsset,
        'avatarFilePath': avatarFilePath,
        'themeMode': themeMode.name,
        'notificationsEnabled': notificationsEnabled,
        'showActiveStatus': showActiveStatus,
        'readReceiptsEnabled': readReceiptsEnabled,
        'geminiApiKey': geminiApiKey,
        'settings': settingsToJson(),
        'accounts': accounts.map((a) => a.toJson()).toList(),
        'calls': calls.map((c) => c.toJson()).toList(),
      };

  void loadFromJson(Map<String, dynamic> json) {
    name = (json['name'] as String?) ?? name;
    username = (json['username'] as String?) ?? username;
    bio = (json['bio'] as String?) ?? bio;
    phone = (json['phone'] as String?) ?? phone;
    email = (json['email'] as String?) ?? email;
    location = (json['location'] as String?) ?? location;
    status = (json['status'] as String?) ?? status;
    avatarAsset = (json['avatarAsset'] as String?) ?? avatarAsset;
    avatarFilePath = json['avatarFilePath'] as String?;
    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == json['themeMode'],
      orElse: () => themeMode,
    );
    notificationsEnabled =
        (json['notificationsEnabled'] as bool?) ?? notificationsEnabled;
    showActiveStatus = (json['showActiveStatus'] as bool?) ?? showActiveStatus;
    readReceiptsEnabled =
        (json['readReceiptsEnabled'] as bool?) ?? readReceiptsEnabled;
    loadSettingsFromJson(
      json['settings'] as Map<String, dynamic>?,
      notify: false,
    );
    final savedKey = json['geminiApiKey'] as String?;
    if (savedKey != null && savedKey.isNotEmpty) {
      geminiApiKey = savedKey;
    }

    final rawAccounts = json['accounts'] as List<dynamic>?;
    if (rawAccounts != null && rawAccounts.isNotEmpty) {
      accounts
        ..clear()
        ..addAll(rawAccounts
            .whereType<Map<String, dynamic>>()
            .map(UserAccount.fromJson));
    }
    if (!accounts.any((a) => a.email.toLowerCase() == 'ahmed22@gmail.com')) {
      accounts.insert(0, defaultDemoAccount);
    }

    final rawCalls = json['calls'] as List<dynamic>?;
    if (rawCalls != null) {
      calls
        ..clear()
        ..addAll(rawCalls
            .whereType<Map<String, dynamic>>()
            .map(CallRecord.fromJson)
            .where((c) => !kLegacyDummyChatNames.contains(c.name)));
    }
    notifyListeners();
  }

  void _commit() {
    notifyListeners();
    StorageService.saveAll();
  }

  void updateProfile({
    String? name,
    String? username,
    String? bio,
    String? phone,
    String? email,
    String? location,
    String? status,
    String? avatarAsset,
    String? avatarFilePath,
    bool clearAvatarFile = false,
  }) {
    if (name != null) this.name = name;
    if (username != null) this.username = username;
    if (bio != null) this.bio = bio;
    if (phone != null) this.phone = phone;
    if (email != null) this.email = email;
    if (location != null) this.location = location;
    if (status != null) this.status = status;
    if (avatarAsset != null) this.avatarAsset = avatarAsset;
    if (clearAvatarFile) {
      this.avatarFilePath = null;
    } else if (avatarFilePath != null) {
      this.avatarFilePath = avatarFilePath;
    }
    _commit();
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    _commit();
  }

  void setNotificationsEnabled(bool value) {
    notificationsEnabled = value;
    _commit();
  }

  void setShowActiveStatus(bool value) {
    showActiveStatus = value;
    _commit();
  }

  void setReadReceiptsEnabled(bool value) {
    readReceiptsEnabled = value;
    _commit();
  }

  void setGeminiApiKey(String key) {
    geminiApiKey = key.trim();
    _commit();
  }

  void addCall({
    required String name,
    required String image,
    required bool isVideo,
  }) {
    calls.insert(
      0,
      CallRecord(
        name: name,
        image: image,
        time: "Just now",
        isVideo: isVideo,
        isOutgoing: true,
      ),
    );
    FirebaseChatService.logCall(
      calleeName: name,
      calleeAvatar: image,
      isVideo: isVideo,
    );
    _commit();
  }

  void removeCallAt(int index) {
    calls.removeAt(index);
    _commit();
  }

  void clearCalls() {
    calls.clear();
    _commit();
  }

  /// Returns an error message if sign-in fails, or null on success.
  String? signIn({required String email, required String password}) {
    final normalizedEmail = email.trim().toLowerCase();
    final match = accounts.where(
      (a) => a.email.toLowerCase() == normalizedEmail,
    );
    if (match.isEmpty) {
      return "No account found with this email. Please Sign Up first.";
    }
    final account = match.first;
    if (account.password != password) {
      return "Incorrect password. Please try again.";
    }
    name = account.name;
    username = account.username;
    this.email = account.email;
    _commit();
    return null;
  }

  /// Returns an error message if sign-up fails, or null on success.
  String? signUp({
    required String name,
    required String username,
    required String email,
    required String password,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    final exists = accounts.any(
      (a) => a.email.toLowerCase() == normalizedEmail,
    );
    if (exists) {
      return "An account with this email already exists. Try Sign In.";
    }
    final formattedUsername =
        username.trim().startsWith('@') ? username.trim() : '@${username.trim()}';
    final account = UserAccount(
      name: name.trim(),
      username: formattedUsername,
      email: normalizedEmail,
      password: password,
    );
    accounts.add(account);
    this.name = account.name;
    this.username = account.username;
    this.email = account.email;
    _commit();
    return null;
  }
}

final AppState appState = AppState();
