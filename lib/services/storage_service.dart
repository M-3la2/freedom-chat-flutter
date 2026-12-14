import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/app_state.dart';
import '../models/chat.dart';

class StorageService {
  static Directory? overrideDirectory;
  static bool enabled = true;

  static Directory _resolveBaseDirectory() {
    if (overrideDirectory != null) {
      if (!overrideDirectory!.existsSync()) {
        overrideDirectory!.createSync(recursive: true);
      }
      return overrideDirectory!;
    }

    final home = Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
    Directory dir;
    if (home != null && home.isNotEmpty) {
      if (Platform.isMacOS) {
        dir = Directory('$home/Library/Application Support/freedom_chat');
      } else {
        dir = Directory('$home/.freedom_chat');
      }
    } else {
      dir = Directory('${Directory.systemTemp.path}/freedom_chat');
    }

    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  static File get _dataFile => File('${_resolveBaseDirectory().path}/data.json');

  static Directory get voiceDirectory {
    final dir = Directory('${_resolveBaseDirectory().path}/voices');
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  static void loadAll() {
    if (!enabled || kIsWeb) return;
    try {
      final file = _dataFile;
      if (!file.existsSync()) return;
      final raw = file.readAsStringSync();
      if (raw.trim().isEmpty) return;

      final decoded = jsonDecode(raw) as Map<String, dynamic>;

      final rawChats = decoded['chats'] as List<dynamic>?;
      if (rawChats != null) {
        final loadedChats = rawChats
            .whereType<Map<String, dynamic>>()
            .map(Chat.fromJson)
            .where((c) => !kLegacyDummyChatNames.contains(c.name))
            .toList();
        if (loadedChats.isEmpty) {
          loadedChats.add(createDefaultAiAssistantChat());
        }
        chatsData
          ..clear()
          ..addAll(loadedChats);
      }

      final rawAppState = decoded['appState'] as Map<String, dynamic>?;
      if (rawAppState != null) {
        appState.loadFromJson(rawAppState);
      }
    } catch (e) {
      debugPrint('StorageService.loadAll error: $e');
    }
  }

  static void saveAll() {
    if (!enabled || kIsWeb) return;
    try {
      final payload = {
        'chats': chatsData.map((c) => c.toJson()).toList(),
        'appState': appState.toJson(),
      };
      _dataFile.writeAsStringSync(jsonEncode(payload));
    } catch (e) {
      debugPrint('StorageService.saveAll error: $e');
    }
  }
}
