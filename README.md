# Kadak Store

**By Tech Kadak** — Founder & Developer: **Rohit Saini**

Premium open-source Android app store. Roz naye verified open-source apps,
asal official download links, Hinglish guide aur sach limit ke saath.
Koi fake rating, fake download count ya mod app nahi.

- Website: https://techkadak.github.io/
- Instagram: https://www.instagram.com/techkadak/
- YouTube: https://www.youtube.com/@techkadak
- Telegram: https://t.me/techkadak

## Tech

- Flutter + Dart (main), Kotlin native jahan zaroori
- Riverpod state management, go_router navigation
- Gradle, GitHub Actions CI
- Package: `com.techkadak.kadakstore` (purane users ke upar update ke liye same)

## Setup

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Release build ke liye signing secrets environment se aate hain
(`KADAK_KEYSTORE_PATH`, `KADAK_KEYSTORE_PASSWORD`, `KADAK_KEY_ALIAS`,
`KADAK_KEY_PASSWORD`). Secrets na hon toh release build fail ho jata hai —
debug key se release kabhi nahi banta. Keystore repo mein kabhi commit nahi hota.

## Architecture

Feature-first modular structure. Detail: `docs/architecture.md`.

## Status

Phase 1 foundation: structure, design tokens, 9 themes, navigation shell,
asal catalog home/search/categories/details, Miku Browser, Kadak Cleaner
(apni cache), settings (theme/font/bookmarks persist).
