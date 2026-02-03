# Memory Atlas Diary

A private, local-first diary app where entries become an explorable atlas of memories.

## Features

- **Diary entries** with text, mood, photos, and tags
- **Visual atlas** to explore memories by theme and time
- **Automatic backups** with versioning and integrity checks
- **Full-text search** across all entries
- **Home screen widget** for quick access
- **Daily reminders** to encourage reflection
- **PDF export** for your memories
- **Offline-first** — works without internet

## Tech Stack

- Flutter (Android + iOS)
- SQLite with drift (local storage)
- Riverpod (state management)

## Getting Started

```bash
# Install dependencies
flutter pub get

# Generate code (drift, riverpod)
dart run build_runner build

# Run the app
flutter run
```

## Building for Release

```bash
# Build APK
flutter build apk --release

# Install without data loss (important!)
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

> **Warning:** Never use `flutter install` — it deletes all user data.

## Philosophy

This is a diary about memory, safety, and reflection. Features prioritize calmness and data integrity over complexity.

## License

Private project.
