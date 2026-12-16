# Member 6 — Voice-First UI & Shared Widgets Guide (ArogyaVaani)

## 1. Shared Widgets (`lib/widgets/common/`)
Import and reuse these elder-accessible widgets across all modules:
- `AvAppBar(title: '...')` — Top bar with `EN / ಕನ್ನಡ` toggle & `108` emergency button.
- `AvBottomNav(currentIndex: idx, onTap: ...)` — 5-tab navigation bar.
- `AvButton(label: '...', icon: ..., onPressed: ...)` — 58dp high-contrast primary button.
- `AvCard(onTap: ..., speakText: '...', child: ...)` — Accessible card with optional TTS read-aloud.
- `AvVoiceButton(isListening: ..., label: ..., onPressed: ...)` — Full-width mic trigger.
- `AvFilePicker(onFileSelected: (XFile? file) => ...)` — Camera + Gallery buttons for prescriptions/reports.
- `AvSafetyDisclaimer()` — Tap-to-listen Kannada/English medical disclaimer banner.
- `AvLoading(message: '...')`, `AvDialog(...)`, `AvTextField(...)`.

## 2. How to Mount Your Module in `lib/config/routes.dart`
Replace `_ModulePlaceholderScreen` on your route:
- **Member 1 (Profile & Auth):** `path: '/profile'`
- **Member 3 (Medicine Vision AI):** `path: '/medicine'`
- **Member 4 (Lab Reports):** `path: '/reports'`

## 3. Using Voice & Language State
```dart
final langCode = context.watch<LanguageProvider>().languageCode; // 'kn' or 'en'
context.read<VoiceProvider>().speak('ನಿಮ್ಮ ಔಷಧಿ ವಿವರಗಳು', languageCode: langCode);