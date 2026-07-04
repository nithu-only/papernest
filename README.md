# PaperNest

A local-first, privacy-focused personal document vault for Android. Store, organize, scan, and protect all your important documents — no account, no cloud, no internet required.

---

## Download

<p align="center">
  <a href="https://github.com/nithu-only/papernest/releases/download/v1.0.0/PaperNest-v1.0.0.apk">
    <img src="https://img.shields.io/badge/Download-PaperNest%20v1.0.0-blue?style=for-the-badge&logo=android&logoColor=white" alt="Download APK"/>
  </a>
</p>

> **Direct APK download** — [PaperNest-v1.0.0.apk](https://github.com/nithu-only/papernest/releases/download/v1.0.0/PaperNest-v1.0.0.apk) (~44.7 MB)
>
> All releases → [github.com/nithu-only/papernest/releases](https://github.com/nithu-only/papernest/releases)

### How to Install
1. Tap the download button above on your Android phone
2. Once downloaded, open the APK file
3. If prompted, go to **Settings → Install unknown apps** and allow your browser
4. Tap **Install** and open PaperNest

**Requires Android 7.0 (API 24) or higher.**

---

## Features

### Document Management
- **12 categories** — Identity, Education, Employment, Finance, Medical, Insurance, Travel, Property, Vehicle, Certificates, Personal, Others
- Import documents from **camera**, **gallery**, or **file picker** (PDF & images)
- **Rename**, add **tags**, write **notes** and **descriptions**
- Mark documents as **Favorites** or **Pinned** for quick access
- **Expiry date tracking** with local reminder notifications

### Search & Filter
- Full-text search across titles, tags, notes, and OCR-extracted text
- Filter by category, file type, favorites, date range

### Viewer
- Built-in **PDF viewer** with pinch-to-zoom and page navigation
- Built-in **image viewer** with interactive zoom and pan

### Scanner & OCR
- Scan documents using the **camera**
- Automatic **OCR text extraction** (Google ML Kit) — makes scanned documents searchable

### Security
- Optional **PIN lock** (4–6 digits)
- **Biometric unlock** — fingerprint and face recognition
- **App preview hiding** — content hidden from the recent apps screen

### Trash & Recovery
- Deleted documents go to **Trash** with a 30-day auto-purge timer
- Restore or permanently delete individual items
- Empty trash in one tap

### Backup & Restore
- Export all documents as a **ZIP archive** to local storage
- Restore from any previous backup
- Share backup files via any app (email, Drive, etc.)

### Dashboard
- Personalized greeting
- Quick-action shortcuts (Scan, Import, All Docs, Trash)
- Category grid, Pinned, Favorites, and Recent documents
- Storage usage indicator and document statistics

---

## Tech Stack

| Layer | Technology |
|---|---|
| UI | Flutter 3.44+ · Material Design 3 |
| State Management | Riverpod 2.x (manual providers) |
| Navigation | GoRouter 14.x (ShellRoute) |
| Local Database | Isar 3.1.0 |
| Auth & Security | local_auth · flutter_secure_storage |
| OCR | Google ML Kit Text Recognition |
| PDF Rendering | pdfx |
| Notifications | flutter_local_notifications |
| Backup | archive (ZIP) |
| Camera / Gallery | image_picker |

---

## Android Requirements

| Property | Value |
|---|---|
| Minimum SDK | Android 7.0 (API 24) |
| Target SDK | Android 15 (API 35) |
| Compile SDK | Android 16 (API 36) |
| NDK | 28.2.13676358 |
| Architecture | arm64-v8a, armeabi-v7a, x86, x86_64 |

> **Note on Android 16 (16 KB page size warning):** On devices running Android 16, a compatibility warning may appear on first launch. This is because some bundled native libraries (Isar, ML Kit) predate the 16 KB page-size standard. The app works fully despite this warning and it does not affect any functionality.

---

## Prerequisites

- [Flutter SDK](https://flutter.dev/docs/get-started/install) **3.44.0 or higher**
- Dart **3.12.0 or higher**
- Android Studio or VS Code with Flutter extension
- Android SDK with:
  - Build Tools 34+
  - NDK **28.2.13676358** (install via SDK Manager)
  - Platform SDK 36

---

## Getting Started

### 1. Clone the repository

```bash
git clone https://github.com/nithu-only/papernest.git
cd papernest
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Generate Isar database schema

This step is **required** before building. Isar uses code generation.

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### 4. Run on a connected device

```bash
flutter run
```

### 5. Build a debug APK

```bash
flutter build apk --debug
```

Output: `build/app/outputs/flutter-apk/app-debug.apk`

---

## Building a Release APK

### Step 1 — Create a keystore

```bash
keytool -genkey -v -keystore papernest.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias papernest
```

Store this file securely. **Do not commit it to version control.**

### Step 2 — Configure signing in `android/app/build.gradle.kts`

```kotlin
signingConfigs {
    create("release") {
        storeFile = file("../../papernest.jks")
        storePassword = System.getenv("KEYSTORE_PASSWORD")
        keyAlias = "papernest"
        keyPassword = System.getenv("KEY_PASSWORD")
    }
}
buildTypes {
    release {
        signingConfig = signingConfigs.getByName("release")
        isMinifyEnabled = false
    }
}
```

### Step 3 — Build

```bash
# Release APK
flutter build apk --release

# Release App Bundle (recommended for Play Store)
flutter build appbundle --release
```

---

## Deploying to a Physical Device (USB)

1. On your Android phone, go to **Settings → About phone** and tap **Build number** 7 times to unlock Developer Options.
2. Go to **Settings → Developer Options** and enable **USB Debugging**.
3. Connect your phone via USB cable (ensure it supports data transfer, not charge-only).
4. On your PC, verify the device is detected:
   ```bash
   flutter devices
   ```
5. Install and launch:
   ```bash
   flutter run
   ```
   Or install the already-built APK:
   ```bash
   flutter install
   ```

---

## Project Structure

```
lib/
├── core/
│   ├── constants/       # App-wide constants and category definitions
│   ├── database/        # Isar service and provider
│   ├── notifications/   # Local notification service
│   ├── platform/        # Native method channel (FLAG_SECURE)
│   ├── router/          # GoRouter configuration
│   ├── theme/           # Material 3 light & dark themes
│   ├── utils/           # File utilities
│   └── widgets/         # Shared widgets (document card, etc.)
├── features/
│   ├── auth/            # PIN setup, lock screen, biometric auth
│   ├── backup/          # ZIP backup and restore
│   ├── dashboard/       # Home screen
│   ├── document/        # Document model, repository, list, detail, add
│   ├── notifications/   # Notification triggers
│   ├── scanner/         # Camera scan + OCR
│   ├── search/          # Search screen
│   ├── settings/        # Theme, security, storage settings
│   ├── trash/           # Trash screen with swipe actions
│   └── viewer/          # PDF and image viewer
└── main.dart
```

---

## Known Issues & Limitations

| Issue | Details |
|---|---|
| 16 KB page-size warning on Android 16 | Caused by older native libraries (Isar 3.x, ML Kit). App functions normally. Will be resolved when library authors release 16 KB-aligned builds. |
| Windows Developer Mode required | Flutter on Windows needs symlink support for plugin linking. Enable at `start ms-settings:developers`. |
| Isar 3.x namespace patch required | The cached `isar_flutter_libs` build.gradle must have a namespace declaration added manually. See build setup notes. |

---

## Permissions

| Permission | Purpose |
|---|---|
| `CAMERA` | Scan documents |
| `READ_MEDIA_IMAGES` | Import images from gallery (API 33+) |
| `READ_EXTERNAL_STORAGE` | Import files (API ≤ 32) |
| `USE_BIOMETRIC` / `USE_FINGERPRINT` | Biometric unlock |
| `POST_NOTIFICATIONS` | Expiry reminders |
| `SCHEDULE_EXACT_ALARM` | Precise notification scheduling |
| `VIBRATE` | Lock screen feedback |

---

## Developer

<p>
  <a href="https://github.com/nithu-only">
    <img src="https://img.shields.io/badge/GitHub-nithu--only-181717?style=flat-square&logo=github" alt="GitHub"/>
  </a>
  &nbsp;
  <a href="https://www.instagram.com/nithu-only">
    <img src="https://img.shields.io/badge/Instagram-nithu--only-E4405F?style=flat-square&logo=instagram&logoColor=white" alt="Instagram"/>
  </a>
</p>

---

## License

MIT License — see [LICENSE](LICENSE) for details.

---

> Built with Flutter · Powered by Isar · Secured locally
