# 💬 Freedom Chat — Real-Time Distributed Chat, WebRTC Calls, Stories & AI Assistant

[![Live Demo](https://img.shields.io/badge/Live%20Demo-Firebase%20Hosting-2563EB?style=for-the-badge&logo=firebase&logoColor=white)](https://chat-app-52efd.firebaseapp.com)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%26%20Firestore-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)
[![WebRTC](https://img.shields.io/badge/WebRTC-Live%20Audio%20%26%20Video-10B981?style=for-the-badge&logo=webrtc&logoColor=white)](https://webrtc.org)

A modern, cross-platform **Flutter** real-time messaging application powered by **Firebase Auth**, **Cloud Firestore**, **WebRTC (P2P Audio & Video)**, **WhatsApp-style 24-hour Stories**, and a built-in **Gemini AI Assistant** (English & Egyptian Arabic) — designed with a clean **Swiss Minimalist Light & Dark UI** for **Web, macOS, iOS, and Android**.

🌐 **Try it Live:** [https://chat-app-52efd.firebaseapp.com](https://chat-app-52efd.firebaseapp.com) (also available at [https://chat-app-52efd.web.app](https://chat-app-52efd.web.app))

---

## ✨ Key Features

### 🔥 Real-Time Distributed Messaging (Firebase Cloud Firestore)
- **User Discovery & Friend Requests:** Add real registered users by **email** or **`@username`**, send/accept/decline friend requests, and open instant 1-to-1 cloud chatrooms.
- **Group Chats & Full Group Controls (`Group Settings`):**
  - Create groups with multiple users (3+ members) via selection or email/`@username` search.
  - Edit **group name**, **group description**, **custom group photo**, or **AI avatar**.
  - **Add or remove members** live and **delete groups** (with confirmation and full message cleanup).
- **WhatsApp-Style Messaging UX:**
  - **Live Typing Indicator:** Real-time `<Name> is typing...` presence in both 1-to-1 chats and groups.
  - **Blue Double-Tick Read Receipts (`✓✓`):** Timestamps on every bubble with live grey → sky-blue read status (`seenBy`).
  - **Emoji Reactions (`👍 ❤️ 😂 😮 😢 🙏`):** React to any message with live aggregated reaction pills.
  - **Quoted Replies (`Reply`):** Reply to any specific message with an inline quoted preview box.
  - **Delete for Everyone:** Soft-delete messages across all connected clients (`🚫 This message was deleted`).
  - **In-Chat Message Search:** Filter messages, senders, and filenames inside any conversation.

### 📞 Live WebRTC Audio & Video Calls
- **Real Peer-to-Peer Streaming (`flutter_webrtc`):** Hear live voice and see live camera video across Web, Mobile, and Desktop using **Firestore SDP/ICE Signaling** and Google STUN servers.
- **Full Call Controls:** Real hardware **Mute / Unmute**, **Camera On / Off**, **Camera Flip**, **Picture-in-Picture (PiP)** local preview, live duration timer, and incoming call **Join Call** banner inside the chatroom.
- **Cloud Call History:** All calls are logged in Firestore (`calls` collection).

### 📸 WhatsApp-Style 24-Hour Stories
- **Horizontal Stories Tray (`STORIES`):** Displayed at the top of Messages with glowing unviewed rings and a `My Story +` bubble.
- **Text & Photo Stories:** Post colorful text statuses (6 vibrant backgrounds) or upload photos with captions — stored in Firestore and automatically expiring after **24 hours**.
- **Full-Screen Story Viewer:** Auto-advancing 5-second segmented progress bars, tap left/right to navigate, long-press to pause, live **view count**, and story deletion for the owner.

### 🤖 Built-In Multimodal AI Assistant
- **Dedicated `AI Assistant` Chat:** Powered by **Google Gemini (`gemini-3.5-flash-lite`)** (with optional local Ollama & offline fallback) — helps with coding, studying, summarizing, translating, and general questions in **English & Egyptian Arabic (مصري)**.
- **Multimodal Support:** Understands text, recorded voice notes, and photos.

### 🎨 Rich Media & Adaptive Swiss UI
- **Live Voice Notes:** Record from your microphone and play back inside chat bubbles (saved in Firestore).
- **File & Photo Sharing:** Send images and files in both 1-to-1 chats and groups.
- **WhatsApp-Style Stickers & Emojis:** 18 custom vector SVG stickers (*Reactions*, *مصري*, *Fun*) + 400+ categorized emojis.
- **Adaptive Responsive Layout:** Desktop split-pane workspace with navigation rail (≥ 840px) and Mobile bottom navigation (< 840px), with instant **Light / Dark / System** theme switching.
- **12 Custom AI Vector Avatars** + custom profile photo upload and full profile editing.

---

## 🏗️ Distributed Systems Architecture

| Layer | Technology | Protocol | Role |
| :--- | :--- | :--- | :--- |
| **Client Apps** | Flutter (Web, macOS, iOS, Android) | HTTPS / WSS | Responsive UI, local state & caching |
| **Authentication** | Firebase Auth | HTTPS (REST / SDK) | User accounts, email/password identity |
| **Real-Time Database** | Cloud Firestore | HTTP/2 + gRPC / WebSockets (TCP) | Live messages, groups, typing, read receipts, reactions, stories & WebRTC signaling |
| **Live Media Calls** | WebRTC (`flutter_webrtc`) | UDP (SRTP / ICE / STUN) | Low-latency P2P audio & video streaming |
| **AI Intelligence** | Google Gemini API | HTTPS (REST JSON) | Multimodal AI Assistant replies |
| **Global Hosting** | Firebase Hosting (CDN) | HTTPS / HTTP/3 | Global edge delivery for Web & Mobile browsers |

> 📄 A full Distributed Information Systems technical breakdown is also included in [`Freedom_Chat_DIS_Defense_Guide.pdf`](Freedom_Chat_DIS_Defense_Guide.pdf).

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.5.0` Dart SDK)
- Firebase CLI (`firebase-tools`) if deploying your own Firebase project

### Run Locally
```bash
git clone https://github.com/M-3la2/freedom-chat-flutter.git
cd freedom-chat-flutter
flutter pub get

# Run on Web (Chrome)
flutter run -d chrome

# Or run on macOS
flutter run -d macos
```

### Enable Gemini AI Assistant
1. Get a free API key from [Google AI Studio](https://aistudio.google.com/apikey).
2. Paste your key in the **Profile** tab inside the app, **or** pass it at build/run time:
   ```bash
   flutter run -d chrome --dart-define=GEMINI_API_KEY=your_api_key_here
   ```

### Deploy to Firebase Hosting
```bash
flutter build web --release --pwa-strategy=none --dart-define=GEMINI_API_KEY=your_api_key_here
cp web/flutter_service_worker.js build/web/flutter_service_worker.js
firebase deploy --only hosting,firestore:rules
```

---

## 🧪 Tests & Analysis
```bash
flutter analyze
flutter test
```
