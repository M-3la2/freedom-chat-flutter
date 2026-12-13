// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:io';

import 'package:chat/main.dart';
import 'package:chat/models/chat.dart';
import 'package:chat/models/chat_message.dart';
import 'package:chat/screens/chats/chats_screen.dart';
import 'package:chat/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('chat_test_');
    StorageService.overrideDirectory = tempDir;
    StorageService.enabled = true;
  });

  tearDown(() {
    StorageService.overrideDirectory = null;
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('StorageService saves and restores chats and messages across restarts',
      () {
    final target = chatsData.first;
    final marker = 'Saved message ${DateTime.now().millisecondsSinceEpoch}';
    target.messages.add(
      ChatMessage(
        text: marker,
        messageType: ChatMessageType.text,
        messageStatus: MessageStatus.viewed,
        isSender: true,
      ),
    );
    StorageService.saveAll();

    chatsData.clear();
    expect(chatsData, isEmpty);

    StorageService.loadAll();
    expect(chatsData, isNotEmpty);
    expect(
      chatsData.first.messages.any((m) => m.text == marker),
      isTrue,
    );
  });

  testWidgets('App opens directly on Sign In / Sign Up screen with distinct flows',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);

    // Switch to Sign Up tab and verify extra fields appear
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
  });

  testWidgets('Opening a chat shows that contact, replies smartly, and bumps to top',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: ChatsScreen()));

    await tester.tap(find.text('Albert Flores'));
    await tester.pumpAndSettle();

    expect(find.text('Albert Flores'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'ازيك عامل ايه');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();

    expect(find.text('ازيك عامل ايه'), findsOneWidget);
    // Albert Flores should now be moved to the top of chatsData
    expect(chatsData.first.name, 'Albert Flores');

    // Wait for smart Arabic reply
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('الحمد لله'), findsOneWidget);

    // Photo icon is removed; only file attach icon remains
    expect(find.byIcon(Icons.photo_outlined), findsNothing);
    expect(find.byIcon(Icons.attach_file), findsOneWidget);

    // Emoji button opens full categorized emoji picker
    await tester.tap(find.byIcon(Icons.sentiment_satisfied_alt_outlined));
    await tester.pumpAndSettle();
    expect(find.text('😀'), findsOneWidget);

    // Open Contact Profile sheet and verify edit & block controls
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    expect(find.text('Contact Profile'), findsOneWidget);
    expect(find.text('Block'), findsOneWidget);
  });

  testWidgets('Bottom navigation switches between Chats, People, Calls, Profile',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: ChatsScreen()));

    await tester.tap(find.text('People'));
    await tester.pumpAndSettle();
    expect(find.text('All (5)'), findsOneWidget);

    await tester.tap(find.text('Calls'));
    await tester.pumpAndSettle();
    expect(find.text('All Calls'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile Details'), findsOneWidget);
    expect(find.text('Save Profile'), findsOneWidget);
  });
}
