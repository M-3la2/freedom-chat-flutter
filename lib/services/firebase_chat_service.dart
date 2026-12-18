import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import '../models/app_state.dart';

class CloudUser {
  final String uid;
  final String name;
  final String username;
  final String email;
  final String bio;
  final String phone;
  final String location;
  final String avatarId;
  final bool isOnline;
  final List<String> friends;

  CloudUser({
    required this.uid,
    required this.name,
    required this.username,
    required this.email,
    required this.bio,
    required this.phone,
    required this.location,
    required this.avatarId,
    required this.isOnline,
    required this.friends,
  });

  factory CloudUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    return CloudUser(
      uid: doc.id,
      name: (data['name'] as String?) ?? 'User',
      username: (data['username'] as String?) ?? '@user',
      email: (data['email'] as String?) ?? '',
      bio: (data['bio'] as String?) ?? 'Available on Freedom Chat',
      phone: (data['phone'] as String?) ?? '',
      location: (data['location'] as String?) ?? '',
      avatarId: (data['avatarId'] as String?) ?? 'ai_bot_blue',
      isOnline: (data['isOnline'] as bool?) ?? false,
      friends: List<String>.from((data['friends'] as List<dynamic>?) ?? const []),
    );
  }
}

class FriendRequestModel {
  final String id;
  final String fromUid;
  final String fromName;
  final String fromAvatar;
  final String toUid;
  final String toName;
  final String toAvatar;
  final String status; // pending, accepted, declined

  FriendRequestModel({
    required this.id,
    required this.fromUid,
    required this.fromName,
    required this.fromAvatar,
    required this.toUid,
    required this.toName,
    required this.toAvatar,
    required this.status,
  });

  factory FriendRequestModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const {};
    return FriendRequestModel(
      id: doc.id,
      fromUid: (data['fromUid'] as String?) ?? '',
      fromName: (data['fromName'] as String?) ?? 'User',
      fromAvatar: (data['fromAvatar'] as String?) ?? 'ai_bot_blue',
      toUid: (data['toUid'] as String?) ?? '',
      toName: (data['toName'] as String?) ?? 'User',
      toAvatar: (data['toAvatar'] as String?) ?? 'ai_bot_blue',
      status: (data['status'] as String?) ?? 'pending',
    );
  }
}

class CloudChatroom {
  final String id;
  final List<String> participants;
  final Map<String, String> participantNames;
  final Map<String, String> participantAvatars;
  final String lastMessage;
  final DateTime updatedAt;
  final bool isGroup;
  final String groupName;
  final String groupDescription;
  final String groupAvatar;
  final String? groupImageBase64;
  final String adminUid;
  final Map<String, String> typingUsers;
  final String lastSenderUid;
  final String lastSenderName;

  CloudChatroom({
    required this.id,
    required this.participants,
    required this.participantNames,
    required this.participantAvatars,
    required this.lastMessage,
    required this.updatedAt,
    this.isGroup = false,
    this.groupName = '',
    this.groupDescription = '',
    this.groupAvatar = 'ai_cyber_purple',
    this.groupImageBase64,
    this.adminUid = '',
    this.typingUsers = const {},
    this.lastSenderUid = '',
    this.lastSenderName = '',
  });

  String otherUid(String myUid) {
    return participants.firstWhere((id) => id != myUid, orElse: () => myUid);
  }

  String displayName(String myUid) {
    if (isGroup && groupName.isNotEmpty) return groupName;
    return otherName(myUid);
  }

  String displayAvatar(String myUid) {
    if (isGroup) return groupAvatar;
    return otherAvatar(myUid);
  }

  String otherName(String myUid) {
    final other = otherUid(myUid);
    return participantNames[other] ?? 'User';
  }

  String otherAvatar(String myUid) {
    final other = otherUid(myUid);
    return participantAvatars[other] ?? 'ai_bot_blue';
  }

  factory CloudChatroom.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final ts = data['updatedAt'];
    final updated = ts is Timestamp ? ts.toDate() : DateTime.now();
    return CloudChatroom(
      id: doc.id,
      participants:
          List<String>.from((data['participants'] as List<dynamic>?) ?? const []),
      participantNames: Map<String, String>.from(
        (data['participantNames'] as Map<String, dynamic>?) ?? const {},
      ),
      participantAvatars: Map<String, String>.from(
        (data['participantAvatars'] as Map<String, dynamic>?) ?? const {},
      ),
      lastMessage: (data['lastMessage'] as String?) ?? '',
      updatedAt: updated,
      isGroup: (data['isGroup'] as bool?) ?? false,
      groupName: (data['groupName'] as String?) ?? '',
      groupDescription: (data['groupDescription'] as String?) ?? '',
      groupAvatar: (data['groupAvatar'] as String?) ?? 'ai_cyber_purple',
      groupImageBase64: data['groupImageBase64'] as String?,
      adminUid: (data['adminUid'] as String?) ?? '',
      typingUsers: Map<String, String>.from(
        (data['typingUsers'] as Map<String, dynamic>?) ?? const {},
      ),
      lastSenderUid: (data['lastSenderUid'] as String?) ?? '',
      lastSenderName: (data['lastSenderName'] as String?) ?? '',
    );
  }
}

enum CloudMediaKind { photo, video, link, doc, voice }

class CloudMediaItem {
  final CloudMediaKind kind;
  final String roomId;
  final String roomName;
  final String senderName;
  final DateTime createdAt;
  final String? fileName;
  final String? fileBase64;
  final int? fileSizeBytes;
  final String? url;
  final String? text;

  CloudMediaItem({
    required this.kind,
    required this.roomId,
    required this.roomName,
    required this.senderName,
    required this.createdAt,
    this.fileName,
    this.fileBase64,
    this.fileSizeBytes,
    this.url,
    this.text,
  });

  int get storageBytes =>
      fileSizeBytes ?? (fileBase64 == null ? 0 : (fileBase64!.length * 3) ~/ 4);

  static bool isVideoName(String name) {
    final lower = name.toLowerCase();
    return lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.webm') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.avi') ||
        lower.endsWith('.m4v');
  }
}

class CloudMessage {
  final String id;
  final String senderUid;
  final String senderName;
  final String text;
  final String type; // text, sticker, audio, image, file
  final String? audioBase64;
  final int? audioDurationSeconds;
  final String? fileBase64;
  final String? fileName;
  final int? fileSizeBytes;
  final Map<String, String> reactions;
  final List<String> seenBy;
  final List<String> starredBy;
  final List<String> deletedFor;
  final String? replyToText;
  final String? replyToSender;
  final bool isDeleted;
  final DateTime createdAt;

  CloudMessage({
    required this.id,
    required this.senderUid,
    required this.senderName,
    required this.text,
    required this.type,
    this.audioBase64,
    this.audioDurationSeconds,
    this.fileBase64,
    this.fileName,
    this.fileSizeBytes,
    this.reactions = const {},
    this.seenBy = const [],
    this.starredBy = const [],
    this.deletedFor = const [],
    this.replyToText,
    this.replyToSender,
    this.isDeleted = false,
    required this.createdAt,
  });

  factory CloudMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final ts = data['createdAt'];
    final created = ts is Timestamp ? ts.toDate() : DateTime.now();
    return CloudMessage(
      id: doc.id,
      senderUid: (data['senderUid'] as String?) ?? '',
      senderName: (data['senderName'] as String?) ?? '',
      text: (data['text'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'text',
      audioBase64: data['audioBase64'] as String?,
      audioDurationSeconds: data['audioDurationSeconds'] as int?,
      fileBase64: data['fileBase64'] as String?,
      fileName: data['fileName'] as String?,
      fileSizeBytes: data['fileSizeBytes'] as int?,
      reactions: Map<String, String>.from(
        (data['reactions'] as Map<String, dynamic>?) ?? const {},
      ),
      seenBy:
          List<String>.from((data['seenBy'] as List<dynamic>?) ?? const []),
      starredBy:
          List<String>.from((data['starredBy'] as List<dynamic>?) ?? const []),
      deletedFor:
          List<String>.from((data['deletedFor'] as List<dynamic>?) ?? const []),
      replyToText: data['replyToText'] as String?,
      replyToSender: data['replyToSender'] as String?,
      isDeleted: (data['isDeleted'] as bool?) ?? false,
      createdAt: created,
    );
  }
}

class CloudCallRecord {
  final String id;
  final String roomId;
  final String callerUid;
  final String callerName;
  final String calleeName;
  final String calleeAvatar;
  final bool isVideo;
  final String status; // active, ended
  final List<String> joinedUids;
  final Map<String, String> joinedNames;
  final DateTime createdAt;

  CloudCallRecord({
    required this.id,
    this.roomId = '',
    required this.callerUid,
    required this.callerName,
    required this.calleeName,
    required this.calleeAvatar,
    required this.isVideo,
    this.status = 'ended',
    this.joinedUids = const [],
    this.joinedNames = const {},
    required this.createdAt,
  });

  factory CloudCallRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final ts = data['createdAt'];
    final created = ts is Timestamp ? ts.toDate() : DateTime.now();
    return CloudCallRecord(
      id: doc.id,
      roomId: (data['roomId'] as String?) ?? '',
      callerUid: (data['callerUid'] as String?) ?? '',
      callerName: (data['callerName'] as String?) ?? 'User',
      calleeName: (data['calleeName'] as String?) ?? 'User',
      calleeAvatar: (data['calleeAvatar'] as String?) ?? 'ai_bot_blue',
      isVideo: (data['isVideo'] as bool?) ?? false,
      status: (data['status'] as String?) ?? 'ended',
      joinedUids:
          List<String>.from((data['joinedUids'] as List<dynamic>?) ?? const []),
      joinedNames: Map<String, String>.from(
        (data['joinedNames'] as Map<String, dynamic>?) ?? const {},
      ),
      createdAt: created,
    );
  }
}

class FirebaseChatService {
  static bool get isReady => Firebase.apps.isNotEmpty;

  static FirebaseAuth get _auth => FirebaseAuth.instance;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static String? _restUid;

  static User? get currentUser => isReady ? _auth.currentUser : null;
  static String? get currentUid => _restUid ?? currentUser?.uid;

  static String chatroomIdFor(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  /// Firebase Auth REST API helper (avoids macOS unsigned Keychain -34018 error)
  static Future<({String? uid, String? error})> _authRestCall({
    required String endpoint,
    required String email,
    required String password,
  }) async {
    final apiKey = DefaultFirebaseOptions.currentPlatform.apiKey;
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 12);
    try {
      final uri = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:$endpoint?key=$apiKey',
      );
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      }));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        return (uid: decoded['localId'] as String?, error: null);
      }
      final errObj = decoded['error'] as Map<String, dynamic>?;
      final msg = (errObj?['message'] as String?) ?? 'Authentication failed';
      return (uid: null, error: _friendlyRestError(msg));
    } catch (e) {
      return (uid: null, error: 'Network error: $e');
    } finally {
      client.close();
    }
  }

  static String _friendlyRestError(String code) {
    if (code.contains('EMAIL_EXISTS')) {
      return 'This email is already registered. Try Sign In.';
    }
    if (code.contains('INVALID_LOGIN_CREDENTIALS') ||
        code.contains('EMAIL_NOT_FOUND') ||
        code.contains('INVALID_PASSWORD')) {
      return 'Invalid email or password.';
    }
    if (code.contains('WEAK_PASSWORD')) {
      return 'Password should be at least 6 characters.';
    }
    return code;
  }

  /// Sign Up in Firebase Auth + save user document in Firestore `users/{uid}`
  static Future<String?> signUp({
    required String name,
    required String username,
    required String email,
    required String password,
    String phone = '',
  }) async {
    if (!isReady) {
      final err = appState.signUp(
        name: name,
        username: username,
        email: email,
        password: password,
      );
      if (err == null && phone.trim().isNotEmpty) {
        appState.updateProfile(phone: phone.trim());
      }
      return err;
    }
    try {
      String? uid;
      if (!kIsWeb && Platform.isMacOS) {
        final rest = await _authRestCall(
          endpoint: 'signUp',
          email: email,
          password: password,
        );
        if (rest.error != null) return rest.error;
        uid = rest.uid;
        _restUid = uid;
      } else {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        uid = cred.user!.uid;
        await cred.user!.updateDisplayName(name.trim());
      }

      if (uid == null) return 'Could not create user ID.';

      final formattedUsername = username.trim().startsWith('@')
          ? username.trim()
          : '@${username.trim()}';

      final cleanPhone =
          phone.trim().isNotEmpty ? phone.trim() : appState.phone;

      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'name': name.trim(),
        'username': formattedUsername,
        'email': email.trim().toLowerCase(),
        'bio': appState.bio,
        'phone': cleanPhone,
        'phoneVerified': phone.trim().isNotEmpty,
        'location': appState.location,
        'avatarId': appState.avatarAsset,
        'isOnline': true,
        'friends': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      appState.updateProfile(
        name: name.trim(),
        username: formattedUsername,
        email: email.trim().toLowerCase(),
        phone: cleanPhone,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Sign up failed (${e.code})';
    } catch (e) {
      return 'Sign up failed: $e';
    }
  }

  /// Sign In in Firebase Auth + load user profile from Firestore `users/{uid}`
  static Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    if (!isReady) {
      return appState.signIn(email: email, password: password);
    }
    try {
      String? uid;
      if (!kIsWeb && Platform.isMacOS) {
        final rest = await _authRestCall(
          endpoint: 'signInWithPassword',
          email: email,
          password: password,
        );
        if (rest.error != null) {
          // Auto-create demo account in Firebase if not registered yet
          if (email.trim().toLowerCase() == 'ahmed22@gmail.com' &&
              password == '222222') {
            return await signUp(
              name: 'Ahmed',
              username: '@ahmed22',
              email: email,
              password: password,
            );
          }
          return rest.error;
        }
        uid = rest.uid;
        _restUid = uid;
      } else {
        final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        uid = cred.user!.uid;
      }

      if (uid == null) return 'Could not sign in.';

      final docRef = _db.collection('users').doc(uid);
      final snap = await docRef.get();
      if (snap.exists) {
        final user = CloudUser.fromDoc(snap);
        appState.loadSettingsFromJson(
          snap.data()?['settings'] as Map<String, dynamic>?,
        );
        appState.updateProfile(
          name: user.name,
          username: user.username,
          email: user.email,
          bio: user.bio,
          phone: user.phone,
          location: user.location,
          avatarAsset: user.avatarId,
        );
        await docRef.update({
          'isOnline': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await docRef.set({
          'uid': uid,
          'name': email.split('@').first,
          'username': '@${email.split('@').first}',
          'email': email.trim().toLowerCase(),
          'bio': appState.bio,
          'phone': appState.phone,
          'location': appState.location,
          'avatarId': appState.avatarAsset,
          'isOnline': true,
          'friends': <String>[],
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      return null;
    } on FirebaseAuthException catch (e) {
      if (email.trim().toLowerCase() == 'ahmed22@gmail.com' &&
          password == '222222') {
        final createErr = await signUp(
          name: 'Ahmed',
          username: '@ahmed22',
          email: email,
          password: password,
        );
        if (createErr == null) return null;
      }
      return e.message ?? 'Sign in failed (${e.code})';
    } catch (e) {
      return 'Sign in failed: $e';
    }
  }

  /// Sync current user's edited profile to Firestore `users/{uid}`
  static Future<void> syncCurrentUserProfile() async {
    final uid = currentUid;
    if (!isReady || uid == null) return;
    try {
      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'name': appState.name,
        'username': appState.username,
        'email': appState.email,
        'bio': appState.bio,
        'phone': appState.phone,
        'location': appState.location,
        'avatarId': appState.avatarAsset,
        'isOnline': appState.showActiveStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Sync WhatsApp-style settings (privacy, notifications, themes, archive...)
  static Future<void> syncSettings() async {
    final uid = currentUid;
    if (!isReady || uid == null) return;
    try {
      await _db.collection('users').doc(uid).set({
        'settings': appState.settingsToJson(),
        'isOnline': appState.showActiveStatus,
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Fetch every message of the given rooms and classify them into
  /// media (photos/videos), links and docs — like WhatsApp's Media tab.
  static Future<List<CloudMediaItem>> fetchMediaItems(
    List<CloudChatroom> rooms,
  ) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return const [];
    final items = <CloudMediaItem>[];
    final urlRegex = RegExp(r'(https?:\/\/[^\s]+|www\.[^\s]+)');
    await Future.wait(rooms.map((room) async {
      try {
        final snap = await _db
            .collection('chatrooms')
            .doc(room.id)
            .collection('messages')
            .get();
        for (final doc in snap.docs) {
          final msg = CloudMessage.fromDoc(doc);
          if (msg.isDeleted) continue;
          final roomName = room.displayName(myUid);
          if (msg.type == 'image' || msg.type == 'file') {
            final name = msg.fileName ?? msg.text;
            final kind = msg.type == 'image'
                ? CloudMediaKind.photo
                : (CloudMediaItem.isVideoName(name)
                    ? CloudMediaKind.video
                    : CloudMediaKind.doc);
            items.add(CloudMediaItem(
              kind: kind,
              roomId: room.id,
              roomName: roomName,
              senderName: msg.senderUid == myUid ? 'You' : msg.senderName,
              createdAt: msg.createdAt,
              fileName: name,
              fileBase64: msg.fileBase64,
              fileSizeBytes: msg.fileSizeBytes,
            ));
          } else if (msg.type == 'audio') {
            items.add(CloudMediaItem(
              kind: CloudMediaKind.voice,
              roomId: room.id,
              roomName: roomName,
              senderName: msg.senderUid == myUid ? 'You' : msg.senderName,
              createdAt: msg.createdAt,
              fileName: 'Voice message (${msg.audioDurationSeconds ?? 0}s)',
              fileBase64: msg.audioBase64,
              fileSizeBytes: msg.audioBase64 == null
                  ? 0
                  : (msg.audioBase64!.length * 3) ~/ 4,
            ));
          } else if (msg.type == 'text') {
            for (final match in urlRegex.allMatches(msg.text)) {
              items.add(CloudMediaItem(
                kind: CloudMediaKind.link,
                roomId: room.id,
                roomName: roomName,
                senderName: msg.senderUid == myUid ? 'You' : msg.senderName,
                createdAt: msg.createdAt,
                url: match.group(0),
                text: msg.text,
              ));
            }
          }
        }
      } catch (_) {}
    }));
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  static Future<void> signOut() async {
    final uid = currentUid;
    _restUid = null;
    if (!isReady) return;
    try {
      if (uid != null) {
        await _db.collection('users').doc(uid).set(
          {'isOnline': false, 'updatedAt': FieldValue.serverTimestamp()},
          SetOptions(merge: true),
        );
      }
      if (kIsWeb || !Platform.isMacOS) {
        await _auth.signOut();
      }
    } catch (_) {}
  }

  /// Stream all registered users in Firestore (excluding current user)
  static Stream<List<CloudUser>> watchAllUsers() {
    final myUid = currentUid;
    if (!isReady || myUid == null) return Stream.value(const []);
    return _db.collection('users').snapshots().map((snap) {
      return snap.docs
          .where((d) => d.id != myUid)
          .map(CloudUser.fromDoc)
          .toList();
    });
  }

  /// Stream current user doc (to know friends list live)
  static Stream<CloudUser?> watchCurrentUserDoc() {
    final myUid = currentUid;
    if (!isReady || myUid == null) return Stream.value(null);
    return _db.collection('users').doc(myUid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return CloudUser.fromDoc(doc);
    });
  }

  /// Send a friend request ("Add User") saved in `friend_requests`
  static Future<void> sendFriendRequest(CloudUser targetUser) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    final reqId = '${myUid}_to_${targetUser.uid}';
    await _db.collection('friend_requests').doc(reqId).set({
      'fromUid': myUid,
      'fromName': appState.name,
      'fromAvatar': appState.avatarAsset,
      'toUid': targetUser.uid,
      'toName': targetUser.name,
      'toAvatar': targetUser.avatarId,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Stream incoming pending friend requests
  static Stream<List<FriendRequestModel>> watchIncomingRequests() {
    final myUid = currentUid;
    if (!isReady || myUid == null) return Stream.value(const []);
    return _db
        .collection('friend_requests')
        .where('toUid', isEqualTo: myUid)
        .snapshots()
        .map((snap) => snap.docs
            .map(FriendRequestModel.fromDoc)
            .where((r) => r.status == 'pending')
            .toList());
  }

  /// Stream outgoing pending friend requests
  static Stream<List<FriendRequestModel>> watchOutgoingRequests() {
    final myUid = currentUid;
    if (!isReady || myUid == null) return Stream.value(const []);
    return _db
        .collection('friend_requests')
        .where('fromUid', isEqualTo: myUid)
        .snapshots()
        .map((snap) => snap.docs
            .map(FriendRequestModel.fromDoc)
            .where((r) => r.status == 'pending')
            .toList());
  }

  /// Accept a friend request: add to both users' `friends` arrays + create Chatroom!
  static Future<String> acceptFriendRequest(FriendRequestModel request) async {
    final myUid = currentUid!;
    final batch = _db.batch();

    batch.update(_db.collection('friend_requests').doc(request.id), {
      'status': 'accepted',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      _db.collection('users').doc(myUid),
      {'friends': FieldValue.arrayUnion([request.fromUid])},
      SetOptions(merge: true),
    );
    batch.set(
      _db.collection('users').doc(request.fromUid),
      {'friends': FieldValue.arrayUnion([myUid])},
      SetOptions(merge: true),
    );

    final roomId = chatroomIdFor(myUid, request.fromUid);
    batch.set(
      _db.collection('chatrooms').doc(roomId),
      {
        'participants': [myUid, request.fromUid],
        'participantNames': {
          myUid: appState.name,
          request.fromUid: request.fromName,
        },
        'participantAvatars': {
          myUid: appState.avatarAsset,
          request.fromUid: request.fromAvatar,
        },
        'lastMessage': 'You are now connected! Say hi 👋',
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    await batch.commit();
    return roomId;
  }

  /// Decline a friend request
  static Future<void> declineFriendRequest(FriendRequestModel request) async {
    if (!isReady) return;
    await _db.collection('friend_requests').doc(request.id).delete();
  }

  /// Create or retrieve a saved Chatroom between current user and `otherUser`
  static Future<CloudChatroom> getOrCreateChatroom(CloudUser otherUser) async {
    final myUid = currentUid!;
    final roomId = chatroomIdFor(myUid, otherUser.uid);
    final ref = _db.collection('chatrooms').doc(roomId);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'participants': [myUid, otherUser.uid],
        'participantNames': {
          myUid: appState.name,
          otherUser.uid: otherUser.name,
        },
        'participantAvatars': {
          myUid: appState.avatarAsset,
          otherUser.uid: otherUser.avatarId,
        },
        'lastMessage': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    final fresh = await ref.get();
    return CloudChatroom.fromDoc(fresh);
  }

  /// Stream all saved Chatrooms for the current user (newest first)
  static Stream<List<CloudChatroom>> watchMyChatrooms() {
    final myUid = currentUid;
    if (!isReady || myUid == null) return Stream.value(const []);
    return _db
        .collection('chatrooms')
        .where('participants', arrayContains: myUid)
        .snapshots()
        .map((snap) {
      final rooms = snap.docs.map(CloudChatroom.fromDoc).toList();
      rooms.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return rooms;
    });
  }

  /// Stream real-time messages inside a Chatroom (`chatrooms/{roomId}/messages`)
  static Stream<List<CloudMessage>> watchMessages(String roomId) {
    if (!isReady) return Stream.value(const []);
    return _db
        .collection('chatrooms')
        .doc(roomId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(CloudMessage.fromDoc).toList());
  }

  static String _digitsOnly(String raw) =>
      raw.replaceAll(RegExp(r'[^0-9]'), '');

  static bool _phonesMatch(String a, String b) {
    final da = _digitsOnly(a);
    final db = _digitsOnly(b);
    if (da.length < 7 || db.length < 7) return false;
    if (da == db) return true;
    // Match by last 10 digits to handle country codes (e.g. +2010... vs 010...)
    final tailA = da.length > 10 ? da.substring(da.length - 10) : da;
    final tailB = db.length > 10 ? db.substring(db.length - 10) : db;
    return tailA == tailB;
  }

  /// Find a registered Firebase user by email, phone number, or @username
  static Future<CloudUser?> findUserByEmailOrUsername(String query) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return null;
    final clean = query.trim().toLowerCase();
    if (clean.isEmpty) return null;
    final withAt = clean.startsWith('@') ? clean : '@$clean';

    final snap = await _db.collection('users').get();
    for (final doc in snap.docs) {
      if (doc.id == myUid) continue;
      final user = CloudUser.fromDoc(doc);
      if (user.email.toLowerCase() == clean ||
          user.username.toLowerCase() == clean ||
          user.username.toLowerCase() == withAt ||
          _phonesMatch(user.phone, query)) {
        return user;
      }
    }
    return null;
  }

  /// Create a Group Chatroom among selected Firebase users (3+ total members)
  static Future<CloudChatroom?> createGroupChatroom({
    required String groupName,
    required String groupAvatar,
    String? groupImagePath,
    Uint8List? groupImageBytes,
    required List<CloudUser> members,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return null;

    String? groupImageBase64;
    if (groupImageBytes != null && groupImageBytes.length <= 500 * 1024) {
      groupImageBase64 = base64Encode(groupImageBytes);
    } else if (!kIsWeb &&
        groupImagePath != null &&
        File(groupImagePath).existsSync()) {
      final bytes = await File(groupImagePath).readAsBytes();
      if (bytes.length <= 500 * 1024) {
        groupImageBase64 = base64Encode(bytes);
      }
    }

    final participants = <String>{myUid, ...members.map((m) => m.uid)}.toList();
    final participantNames = <String, String>{
      myUid: appState.name,
      for (final m in members) m.uid: m.name,
    };
    final participantAvatars = <String, String>{
      myUid: appState.avatarAsset,
      for (final m in members) m.uid: m.avatarId,
    };

    final docRef = await _db.collection('chatrooms').add({
      'isGroup': true,
      'groupName': groupName.trim(),
      'groupDescription': '',
      'groupAvatar': groupAvatar,
      'groupImageBase64': groupImageBase64,
      'adminUid': myUid,
      'participants': participants,
      'participantNames': participantNames,
      'participantAvatars': participantAvatars,
      'lastMessage': '${appState.name} created group "$groupName"',
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await docRef.collection('messages').add({
      'senderUid': myUid,
      'senderName': appState.name,
      'text': 'Welcome to $groupName! 🎉',
      'type': 'text',
      'createdAt': FieldValue.serverTimestamp(),
    });

    final snap = await docRef.get();
    return CloudChatroom.fromDoc(snap);
  }

  /// Watch a single chatroom document in real time
  static Stream<CloudChatroom?> watchChatroom(String roomId) {
    if (!isReady) return Stream.value(null);
    return _db.collection('chatrooms').doc(roomId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return CloudChatroom.fromDoc(doc);
    });
  }

  /// Update group name, description, avatar, and/or photo in Firestore
  static Future<String?> updateGroupInfo({
    required String roomId,
    required String groupName,
    required String groupDescription,
    required String groupAvatar,
    Uint8List? groupImageBytes,
    String? groupImagePath,
    bool removePhoto = false,
  }) async {
    if (!isReady) return 'Firebase not ready';
    final trimmedName = groupName.trim();
    if (trimmedName.isEmpty) return 'Group name cannot be empty';

    final updates = <String, dynamic>{
      'groupName': trimmedName,
      'groupDescription': groupDescription.trim(),
      'groupAvatar': groupAvatar,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (removePhoto) {
      updates['groupImageBase64'] = null;
    } else if (groupImageBytes != null) {
      if (groupImageBytes.length > 500 * 1024) {
        return 'Image is larger than 500 KB — please pick a smaller photo.';
      }
      updates['groupImageBase64'] = base64Encode(groupImageBytes);
    } else if (!kIsWeb &&
        groupImagePath != null &&
        File(groupImagePath).existsSync()) {
      final bytes = await File(groupImagePath).readAsBytes();
      if (bytes.length > 500 * 1024) {
        return 'Image is larger than 500 KB — please pick a smaller photo.';
      }
      updates['groupImageBase64'] = base64Encode(bytes);
    }

    await _db.collection('chatrooms').doc(roomId).update(updates);
    return null;
  }

  /// Add a registered Firebase user to an existing group
  static Future<void> addMemberToGroup({
    required String roomId,
    required CloudUser user,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    final roomRef = _db.collection('chatrooms').doc(roomId);
    await roomRef.update({
      'participants': FieldValue.arrayUnion([user.uid]),
      'participantNames.${user.uid}': user.name,
      'participantAvatars.${user.uid}': user.avatarId,
      'lastMessage': '${appState.name} added ${user.name}',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await roomRef.collection('messages').add({
      'senderUid': myUid,
      'senderName': appState.name,
      'text': '${appState.name} added ${user.name} to the group',
      'type': 'text',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Remove a member from a group
  static Future<void> removeMemberFromGroup({
    required String roomId,
    required String memberUid,
    required String memberName,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    final roomRef = _db.collection('chatrooms').doc(roomId);
    await roomRef.update({
      'participants': FieldValue.arrayRemove([memberUid]),
      'participantNames.$memberUid': FieldValue.delete(),
      'participantAvatars.$memberUid': FieldValue.delete(),
      'lastMessage': '${appState.name} removed $memberName',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await roomRef.collection('messages').add({
      'senderUid': myUid,
      'senderName': appState.name,
      'text': '${appState.name} removed $memberName from the group',
      'type': 'text',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Delete a chatroom / group and all its messages from Firestore
  static Future<void> deleteChatroom(String roomId) async {
    if (!isReady) return;
    final roomRef = _db.collection('chatrooms').doc(roomId);
    final msgs = await roomRef.collection('messages').get();
    for (final doc in msgs.docs) {
      await doc.reference.delete();
    }
    await roomRef.delete();
  }

  /// Send any file or photo to a Cloud Chatroom / Group (saved in Firestore)
  static Future<String?> sendFileMessage({
    required String roomId,
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
    required bool isImage,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return 'Not signed in';

    Uint8List? bytes = fileBytes;
    if (bytes == null && !kIsWeb && filePath != null) {
      final file = File(filePath);
      if (file.existsSync()) {
        bytes = await file.readAsBytes();
      }
    }
    final size = bytes?.length ?? 0;
    String? encoded;
    if (bytes != null && size <= 720 * 1024) {
      encoded = base64Encode(bytes);
    }

    final roomRef = _db.collection('chatrooms').doc(roomId);
    await roomRef.collection('messages').add({
      'senderUid': myUid,
      'senderName': appState.name,
      'text': fileName,
      'type': isImage ? 'image' : 'file',
      'fileBase64': encoded,
      'fileName': fileName,
      'fileSizeBytes': size,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await roomRef.set({
      'lastMessage': isImage ? '📷 $fileName' : '📎 $fileName',
      'lastSenderUid': myUid,
      'lastSenderName': appState.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (encoded == null) {
      return 'File is larger than 720 KB — sent metadata only.';
    }
    return null;
  }

  /// Start a live Audio/Video call session for a chatroom or group
  static Future<CloudCallRecord?> startCallSession({
    required String roomId,
    required String calleeName,
    required String calleeAvatar,
    required bool isVideo,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return null;
    final docRef = await _db.collection('calls').add({
      'roomId': roomId,
      'callerUid': myUid,
      'callerName': appState.name,
      'calleeName': calleeName,
      'calleeAvatar': calleeAvatar,
      'isVideo': isVideo,
      'status': 'active',
      'joinedUids': [myUid],
      'joinedNames': {myUid: appState.name},
      'createdAt': FieldValue.serverTimestamp(),
    });
    final snap = await docRef.get();
    return CloudCallRecord.fromDoc(snap);
  }

  /// Join an active call session
  static Future<void> joinCallSession(String callId) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    await _db.collection('calls').doc(callId).set({
      'joinedUids': FieldValue.arrayUnion([myUid]),
      'joinedNames': {myUid: appState.name},
    }, SetOptions(merge: true));
  }

  /// End an active call session
  static Future<void> endCallSession(String callId) async {
    if (!isReady) return;
    await _db.collection('calls').doc(callId).set({
      'status': 'ended',
      'endedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Watch an active call session in real time
  static Stream<CloudCallRecord?> watchCallSession(String callId) {
    if (!isReady) return Stream.value(null);
    return _db.collection('calls').doc(callId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return CloudCallRecord.fromDoc(doc);
    });
  }

  /// Watch if there is an active incoming/ongoing call for a specific room
  static Stream<CloudCallRecord?> watchActiveCallForRoom(String roomId) {
    if (!isReady) return Stream.value(null);
    return _db
        .collection('calls')
        .where('roomId', isEqualTo: roomId)
        .snapshots()
        .map((snap) {
      final active = snap.docs
          .map(CloudCallRecord.fromDoc)
          .where((c) => c.status == 'active')
          .toList();
      if (active.isEmpty) return null;
      active.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return active.first;
    });
  }

  /// Save a voice message (Base64 audio) inside `chatrooms/{roomId}/messages`
  static Future<void> sendVoiceMessage({
    required String roomId,
    required String filePath,
    required int durationSeconds,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    final file = File(filePath);
    if (!file.existsSync()) return;
    final bytes = await file.readAsBytes();
    // Keep within Firestore 1 MiB document limit (~720 KB raw -> ~960 KB base64)
    if (bytes.length > 720 * 1024) return;
    final encoded = base64Encode(bytes);

    final roomRef = _db.collection('chatrooms').doc(roomId);
    await roomRef.collection('messages').add({
      'senderUid': myUid,
      'senderName': appState.name,
      'text': 'Voice message (${durationSeconds}s)',
      'type': 'audio',
      'audioBase64': encoded,
      'audioDurationSeconds': durationSeconds,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await roomRef.set({
      'lastMessage': '🎤 Voice message (${durationSeconds}s)',
      'lastSenderUid': myUid,
      'lastSenderName': appState.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Log a call in Firestore `calls` collection
  static Future<void> logCall({
    required String calleeName,
    required String calleeAvatar,
    required bool isVideo,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    try {
      await _db.collection('calls').add({
        'callerUid': myUid,
        'callerName': appState.name,
        'calleeName': calleeName,
        'calleeAvatar': calleeAvatar,
        'isVideo': isVideo,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  /// Stream call history from Firestore `calls` collection
  static Stream<List<CloudCallRecord>> watchCloudCalls() {
    final myUid = currentUid;
    if (!isReady || myUid == null) return Stream.value(const []);
    return _db
        .collection('calls')
        .where('callerUid', isEqualTo: myUid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(CloudCallRecord.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Save a message inside `chatrooms/{roomId}/messages` and update chatroom metadata
  static Future<void> sendMessage({
    required String roomId,
    required String text,
    String type = 'text',
    String? previewText,
    String? replyToText,
    String? replyToSender,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    final roomRef = _db.collection('chatrooms').doc(roomId);
    await roomRef.collection('messages').add({
      'senderUid': myUid,
      'senderName': appState.name,
      'text': text,
      'type': type,
      'seenBy': <String>[myUid],
      'reactions': <String, String>{},
      if (replyToText != null) 'replyToText': replyToText,
      if (replyToSender != null) 'replyToSender': replyToSender,
      'isDeleted': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await roomRef.set({
      'lastMessage': previewText ?? text,
      'lastSenderUid': myUid,
      'lastSenderName': appState.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Broadcast live typing status in a chatroom
  static Future<void> setTyping(String roomId, bool isTyping) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    try {
      await _db.collection('chatrooms').doc(roomId).update({
        'typingUsers.$myUid':
            isTyping ? appState.name : FieldValue.delete(),
      });
    } catch (_) {}
  }

  /// Toggle an emoji reaction on a message
  static Future<void> toggleReaction({
    required String roomId,
    required String messageId,
    required String emoji,
    String? currentEmoji,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    final msgRef = _db
        .collection('chatrooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId);
    await msgRef.update({
      'reactions.$myUid':
          currentEmoji == emoji ? FieldValue.delete() : emoji,
    });
  }

  /// Mark incoming messages as seen (drives WhatsApp blue double-ticks ✓✓)
  static Future<void> markMessagesSeen(
    String roomId,
    List<CloudMessage> messages,
  ) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    if (!appState.readReceiptsEnabled) return;
    final unseen = messages
        .where((m) => m.senderUid != myUid && !m.seenBy.contains(myUid))
        .toList();
    if (unseen.isEmpty) return;
    final batch = _db.batch();
    final col = _db.collection('chatrooms').doc(roomId).collection('messages');
    for (final m in unseen) {
      batch.update(col.doc(m.id), {
        'seenBy': FieldValue.arrayUnion([myUid]),
      });
    }
    try {
      await batch.commit();
    } catch (_) {}
  }

  /// Toggle star/unstar on a message for the current user
  static Future<void> toggleStarMessage({
    required String roomId,
    required String messageId,
    required bool isCurrentlyStarred,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    await _db
        .collection('chatrooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({
      'starredBy': isCurrentlyStarred
          ? FieldValue.arrayRemove([myUid])
          : FieldValue.arrayUnion([myUid]),
    });
  }

  /// Fetch all starred messages across all user's chatrooms
  static Future<List<({CloudChatroom room, CloudMessage message})>>
      fetchStarredMessages() async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return const [];
    final results = <({CloudChatroom room, CloudMessage message})>[];
    try {
      final rooms = await watchMyChatrooms().first;
      await Future.wait(rooms.map((room) async {
        try {
          final snap = await _db
              .collection('chatrooms')
              .doc(room.id)
              .collection('messages')
              .where('starredBy', arrayContains: myUid)
              .get();
          for (final doc in snap.docs) {
            final msg = CloudMessage.fromDoc(doc);
            if (!msg.isDeleted) {
              results.add((room: room, message: msg));
            }
          }
        } catch (_) {}
      }));
    } catch (_) {}
    results.sort((a, b) => b.message.createdAt.compareTo(a.message.createdAt));
    return results;
  }

  /// WhatsApp-style "Delete for me" — hides the message only for the current user
  static Future<void> deleteMessageForMe({
    required String roomId,
    required String messageId,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    await _db
        .collection('chatrooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({
      'deletedFor': FieldValue.arrayUnion([myUid]),
    });
  }

  /// WhatsApp-style "Delete for everyone" tombstone
  static Future<void> deleteMessageForEveryone({
    required String roomId,
    required String messageId,
  }) async {
    if (!isReady) return;
    await _db
        .collection('chatrooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({
      'isDeleted': true,
      'text': 'This message was deleted',
      'type': 'text',
      'audioBase64': null,
      'fileBase64': null,
      'reactions': <String, String>{},
    });
  }

  /// Post a WhatsApp-style 24-hour story (text and/or photo) to Firestore `stories`
  static Future<String?> postStory({
    required String text,
    Uint8List? imageBytes,
    int bgColorHex = 0xFF2563EB,
  }) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) {
      return 'Sign in with a Firebase account to post a story.';
    }
    String? imageBase64;
    if (imageBytes != null) {
      if (imageBytes.length > 650 * 1024) {
        return 'Image is larger than 650 KB — please choose a smaller photo.';
      }
      imageBase64 = base64Encode(imageBytes);
    }
    if (text.trim().isEmpty && imageBase64 == null) {
      return 'Write something or pick a photo first.';
    }
    final now = DateTime.now();
    await _db.collection('stories').add({
      'uid': myUid,
      'userName': appState.name,
      'userAvatar': appState.avatarAsset,
      'text': text.trim(),
      'imageBase64': imageBase64,
      'bgColorHex': bgColorHex,
      'viewedBy': <String>[myUid],
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(now.add(const Duration(hours: 24))),
    });
    return null;
  }

  /// Stream all active (non-expired, last 24h) stories in real time
  static Stream<List<CloudStory>> watchActiveStories() {
    if (!isReady) return Stream.value(const []);
    return _db.collection('stories').snapshots().map((snap) {
      final now = DateTime.now();
      final list = snap.docs
          .map(CloudStory.fromDoc)
          .where((s) => s.expiresAt.isAfter(now))
          .toList();
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return list;
    });
  }

  /// Mark a story as viewed by the current user
  static Future<void> markStoryViewed(String storyId) async {
    final myUid = currentUid;
    if (!isReady || myUid == null) return;
    try {
      await _db.collection('stories').doc(storyId).update({
        'viewedBy': FieldValue.arrayUnion([myUid]),
      });
    } catch (_) {}
  }

  /// Delete a story from Firestore
  static Future<void> deleteStory(String storyId) async {
    if (!isReady) return;
    await _db.collection('stories').doc(storyId).delete();
  }
}

class CloudStory {
  final String id;
  final String uid;
  final String userName;
  final String userAvatar;
  final String text;
  final String? imageBase64;
  final int bgColorHex;
  final List<String> viewedBy;
  final DateTime createdAt;
  final DateTime expiresAt;

  CloudStory({
    required this.id,
    required this.uid,
    required this.userName,
    required this.userAvatar,
    required this.text,
    this.imageBase64,
    required this.bgColorHex,
    required this.viewedBy,
    required this.createdAt,
    required this.expiresAt,
  });

  bool isViewedBy(String myUid) => viewedBy.contains(myUid);

  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }

  factory CloudStory.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final createdTs = data['createdAt'];
    final expiresTs = data['expiresAt'];
    final created = createdTs is Timestamp ? createdTs.toDate() : DateTime.now();
    final expires = expiresTs is Timestamp
        ? expiresTs.toDate()
        : created.add(const Duration(hours: 24));
    return CloudStory(
      id: doc.id,
      uid: (data['uid'] as String?) ?? '',
      userName: (data['userName'] as String?) ?? 'User',
      userAvatar: (data['userAvatar'] as String?) ?? 'ai_bot_blue',
      text: (data['text'] as String?) ?? '',
      imageBase64: data['imageBase64'] as String?,
      bgColorHex: (data['bgColorHex'] as int?) ?? 0xFF2563EB,
      viewedBy:
          List<String>.from((data['viewedBy'] as List<dynamic>?) ?? const []),
      createdAt: created,
      expiresAt: expires,
    );
  }
}
