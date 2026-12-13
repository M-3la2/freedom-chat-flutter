# 💬 Freedom Chat — Modern Cross-Platform AI Messaging App

A sleek, responsive **Flutter** chat & messaging app built with a clean **Swiss Minimalist** UI, full **Light & Dark themes**, **multimodal AI replies** (English & Egyptian Arabic), **live voice recording & playback**, **WhatsApp-style stickers**, **file & photo sharing**, and **automatic local persistence**.

---

## ✨ Key Features

- **Adaptive Desktop & Mobile UI**
  - **Desktop / Tablet (≥ 840px):** Split-pane workspace with a sleek navigation rail, searchable conversation list, and live side-by-side chat pane.
  - **Mobile (< 840px):** Clean bottom navigation bar across **Chats**, **People**, **Calls**, and **Profile**.
  - Instant **Light / Dark / System** theme switching with high-contrast semantic color tokens.
- **Smart Multimodal AI Conversations (English & Egyptian Arabic — مصري)**
  - Supports **Gemini (`gemini-3.5-flash-lite`)** via your own API key (configured directly inside the **Profile** tab) — understands text, **recorded voice notes**, **photos**, and **stickers**.
  - Supports local **Ollama** chat models and a natural built-in offline responder.
  - Per-chat language selector (**Auto** / **English** / **مصري**) and contact personality presets.
- **Rich Messaging Experience**
  - **Live Voice Messages:** Record directly from your microphone with a live timer and play back inside chat bubbles with real-time progress.
  - **WhatsApp-Style Stickers:** 18 custom vector SVG stickers across *Reactions*, *مصري*, and *Fun* packs.
  - **Full Emoji Picker:** 400+ categorized emojis across 8 categories.
  - **File & Photo Sharing:** Pick any file or photo from your computer with full-screen photo preview and file cards.
  - **Quick Replies:** One-tap quick messages in both English and Egyptian Arabic.
  - **Smart Chat Ordering:** Active conversations automatically bump to the top (below pinned chats).
- **Full Profile & Contact Controls**
  - **Sign In & Sign Up** flows with validation and an optional **Complete Your Profile** onboarding step.
  - **12 Custom AI Vector Avatars** plus custom photo upload from your computer.
  - **Contact Profile Sheet:** Edit contact name, avatar, bio, phone, email, personality, and language — plus **Pin**, **Mute**, **Block/Unblock**, **Clear Chat**, and **Delete Chat**.
- **Automatic Local Persistence**
  - All messages, voice recordings, contacts, call history, accounts, theme preferences, and profile edits are saved locally and restored automatically on restart.

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.5.0` Dart SDK)
- macOS / iOS / Android / Windows / Linux toolchain

### Run Locally
```bash
git clone https://github.com/M-3la2/freedom-chat-flutter.git
cd freedom-chat-flutter
flutter pub get
flutter run -d macos
```

### Enable AI Replies (Optional)
1. Get a free Gemini API key from [Google AI Studio](https://aistudio.google.com/apikey).
2. Open the **Profile** tab inside the app and paste your key under **AI Smart Replies & Voice Understanding** (or pass `--dart-define=GEMINI_API_KEY=your_key` when running).

### Demo Account
- **Email:** `mo@gmail.com`
- **Password:** `dodo12`

---

## 🛠️ Tech Stack
- **Flutter & Dart** (`material_ui`, `google_fonts`, `flutter_svg`)
- **Audio:** `record` (microphone capture) & `audioplayers` (playback)
- **Files:** `file_picker` (photos & attachments)
- **AI:** Google Gemini API (`gemini-3.5-flash-lite`) + Ollama local LLM fallback

---

## 🧪 Tests
```bash
flutter analyze
flutter test
```
