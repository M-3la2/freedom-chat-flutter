import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../services/firebase_chat_service.dart';
import '../services/storage_service.dart';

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
    name: "Mo",
    username: "@mo",
    email: "mo@gmail.com",
    password: "dodo12",
  );

  // Registered local accounts (default demo account pre-loaded)
  final List<UserAccount> accounts = [
    defaultDemoAccount,
  ];

  // Editable user profile
  String name = "Mo";
  String username = "@mo";
  String bio = "Available — building cool Flutter apps.";
  String phone = "+1 (555) 234-5678";
  String email = "mo@gmail.com";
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

  // Call history
  final List<CallRecord> calls = [
    CallRecord(
      name: "Jenny Wilson",
      image: "assets/images/user.png",
      time: "Today, 10:24 AM",
      isVideo: false,
      isOutgoing: true,
    ),
    CallRecord(
      name: "Esther Howard",
      image: "assets/images/user_2.png",
      time: "Today, 9:15 AM",
      isVideo: true,
      isOutgoing: false,
    ),
    CallRecord(
      name: "Ralph Edwards",
      image: "assets/images/user_3.png",
      time: "Yesterday, 6:40 PM",
      isVideo: false,
      isOutgoing: false,
      isMissed: true,
    ),
    CallRecord(
      name: "Jacob Jones",
      image: "assets/images/user_4.png",
      time: "2 days ago",
      isVideo: true,
      isOutgoing: true,
    ),
  ];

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
    if (!accounts.any((a) => a.email.toLowerCase() == 'mo@gmail.com')) {
      accounts.insert(0, defaultDemoAccount);
    }

    final rawCalls = json['calls'] as List<dynamic>?;
    if (rawCalls != null) {
      calls
        ..clear()
        ..addAll(rawCalls
            .whereType<Map<String, dynamic>>()
            .map(CallRecord.fromJson));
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
