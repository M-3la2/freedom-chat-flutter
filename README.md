# 💬 Freedom Chat — Real-Time Distributed Chat, WebRTC Calls, Stories, Media Hub & AI Assistant

[![Live Demo](https://img.shields.io/badge/Live%20Demo-Firebase%20Hosting-2563EB?style=for-the-badge&logo=firebase&logoColor=white)](https://chat-app-52efd.firebaseapp.com)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%26%20Firestore-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)
[![WebRTC](https://img.shields.io/badge/WebRTC-Live%20Audio%20%26%20Video-10B981?style=for-the-badge&logo=webrtc&logoColor=white)](https://webrtc.org)

A full-featured, cross-platform **Flutter** real-time messaging application powered by **Firebase Auth**, **Cloud Firestore**, **WebRTC (P2P Audio & Video Calls)**, **WhatsApp-style 24-hour Stories**, **Global & Per-Chat Media/Links/Docs Gallery**, **Per-Chat Themes**, **Starred & Archived Chats**, **Phone OTP Verification**, and a dedicated **Gemini AI Assistant** (English & Egyptian Arabic) — crafted with a clean **Swiss Minimalist Light & Dark UI** for **Web, macOS, iOS, and Android**.

🌐 **Try it Live:** [https://chat-app-52efd.firebaseapp.com](https://chat-app-52efd.firebaseapp.com) (also at [https://chat-app-52efd.web.app](https://chat-app-52efd.web.app))

---

## ✨ Key Features

### 🔥 Real-Time Distributed Messaging (Firebase Cloud Firestore)
- **Add Users by Phone Number, Email, or `@username`:** Find registered users effortlessly, send/accept/decline friend requests, and start instant 1-to-1 cloud chatrooms.
- **Phone Number + 4-Digit OTP Sign Up:** New accounts verify their phone number with a randomly generated 4-distinct-digit OTP verification flow (with resend countdown timer).
- **WhatsApp Chat Filters & Organization:**
  - Filter pills: **`All`**, **`Unread`**, **`Favorites`**, and **`Groups`**.
  - **Pin Chats** (keeps pinned conversations at the top), **Favorite**, **Mark Unread/Read**, **Mute**, and **Archive / Unarchive** (accessible from the **`Archived`** row above chats and the collapsible **`More ⌄`** sidebar).
- **Group Chats & Full Group Controls (`Group Settings`):**
  - Create multi-user groups (3+ members) via member picker or phone/email/`@username` search.
  - Edit **group name**, **description**, **custom photo**, or **AI avatar**, add/remove members live, and **delete groups** with full message cleanup.
- **Complete WhatsApp-Style Message Controls:**
  - **Live Typing Indicator:** Real-time `<Name> is typing...` presence in chats & groups.
  - **Blue Double-Tick Read Receipts (`✓✓`):** Timestamps on every message with live grey → sky-blue read status (`seenBy`).
  - **Emoji Reactions (`👍 ❤️ 😂 😮 😢 🙏` + `+` Full 400+ Emoji Picker):** React to any message with any emoji and see live aggregated reaction pills.
  - **Quoted Replies (`Reply`)**, **Starred Messages (`Star`)** collected in the **`Starred`** sidebar tab, **`Delete for me`**, and **`Delete for everyone`** (`🚫 This message was deleted`).
  - **Clean Chat Header:** Quick **Audio Call**, **Video Call**, and **`⋮` Menu** (In-chat Search, Chat Media/Links/Docs, Group Settings / Chat Info).

### 🖼️ Media, Links & Docs Gallery + Custom Chat Themes
- **Global `Media` Sidebar Tab & Per-Chat `Media, Links & Docs`:** Browse all shared **Photos & Videos** (grid with full-screen viewer), **Links** (one-tap copy), and **Documents** (file sizes & icons) globally or scoped to any single chat/group.
- **6 Custom Chat Themes & Wallpapers:** *Default*, *WhatsApp Emerald*, *Ocean Teal*, *Midnight Violet*, *Sunset Rose*, and *Warm Sand* — configurable globally or **per chatroom/group**.

### 📞 Live WebRTC Audio & Video Calls
- **Real Peer-to-Peer Streaming (`flutter_webrtc`):** Live microphone audio and camera video across Web, Mobile, and Desktop using **Firestore SDP/ICE Signaling** and Google STUN servers.
- **Hardware Controls:** **Mute / Unmute**, **Camera On / Off**, **Camera Flip**, **Picture-in-Picture (PiP)** preview, live timer, incoming **Join Call** banner, and cloud call history.

### 📸 WhatsApp-Style 24-Hour Stories
- **Dedicated `Stories` Sidebar Tab:** Organized into *My Story*, *Recent Updates*, and *Viewed Updates*.
- **Text & Photo Stories:** Post colorful text statuses (6 vibrant backgrounds) or photos with captions — automatically expiring after **24 hours**.
- **Full-Screen Story Viewer:** Auto-advancing 5-second segmented progress bars, tap left/right, long-press to pause, live **view count**, and delete.

### ⚙️ WhatsApp-Style Settings & Cloud Sync
- Click your avatar at the bottom-left of the rail to open full searchable **Settings**:
  - **Account & Profile** (name, `@username`, bio, phone, 12 AI vector avatars or custom photo, Sign Out)
  - **Privacy** (Last Seen, Profile Photo visibility, Show Active Status, Read Receipts `✓✓`)
  - **Chats** (Default Chat Theme, Font Size, Enter to Send, Keep Chats Archived, Gemini API Key)
  - **Appearance** (Light / Dark / System mode + Chat Wallpaper/Theme)
  - **Notifications** (Message & Group alerts, Previews, Sound)
  - **Storage and Data** (Live cloud media usage breakdown, Auto-download, Low-data calls)
  - **Help and Feedback**

### 🤖 Dedicated Sidebar `AI Assistant`
- **One-Click `AI` Sidebar Tab:** Powered by **Google Gemini (`gemini-3.5-flash-lite`)** (with optional local Ollama & offline fallback) — supports **English & Egyptian Arabic (مصري)**, text, voice notes, and photos.
- **Unified `Emojis | Stickers` Tray:** 400+ categorized emojis + 18 custom WhatsApp-style vector SVG stickers (*Reactions*, *مصري*, *Fun*) in one clean tabbed panel.

---

## 🏗️ Distributed Systems Architecture

| Layer | Technology | Protocol | Role |
| :--- | :--- | :--- | :--- |
| **Client Apps** | Flutter (Web, macOS, iOS, Android) | HTTPS / WSS | Responsive UI, local state & caching |
| **Authentication** | Firebase Auth + Phone OTP | HTTPS (REST / SDK) | User identity, email/password & phone verification |
| **Real-Time Database** | Cloud Firestore | HTTP/2 + gRPC / WebSockets (TCP) | Live messages, groups, typing, read receipts, reactions, starred, stories, settings & WebRTC signaling |
| **Live Media Calls** | WebRTC (`flutter_webrtc`) | UDP (SRTP / ICE / STUN) | Low-latency P2P audio & video streaming |
| **AI Intelligence** | Google Gemini API | HTTPS (REST JSON) | Multimodal AI Assistant replies |
| **Global Hosting** | Firebase Hosting (CDN) | HTTPS / HTTP/3 | Global edge delivery for Web & Mobile browsers |

> 📄 A complete Distributed Information Systems defense guide is included in [`Freedom_Chat_DIS_Defense_Guide.pdf`](Freedom_Chat_DIS_Defense_Guide.pdf).

---

## 🚀 Getting Started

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
Pass your Gemini API key at run/build time (or paste it inside **Settings → Chats → Gemini AI API Key**):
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
