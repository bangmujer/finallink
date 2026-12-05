# Changelog

All notable changes to FinalLink. Versions 1.0.0 and 1.1.0 were built and verified locally during development; the first release published on GitHub is **1.2.0**.

## 1.2.0 — 2026-12-05

First published GitHub release (CI run #95). Install files: `FinalLink.apk`, `FinalLink.ipa`, `FinalLink-macos.dmg`, `FinalLink-Windows-Setup.exe`, `FinalLink-linux.deb`, in both the `v1.2.0` and `latest` releases.

### Added

- **Per-platform UI.** One shared logic layer with a native shell per platform: Material 3 on Android, Cupertino on iOS, Mac style on macOS (`macos_ui`), Fluent on Windows (`fluent_ui`), GTK-adaptive theme on Linux. Adaptive widget layer in `lib/src/ui/` (`platform_style.dart`, `adaptive.dart`).
- **Desktop targets.** macOS (DMG, Universal — Apple Silicon + Intel builds merged with `lipo`), Windows (single Inno Setup installer EXE), Linux (`.deb`).
- **CI publishes all five artifacts** to a versioned release (`v1.2.0`) and to the rolling `latest` release, with generated release notes. Concurrency cancels older runs when a newer push lands.
- **Automatic release notes.** The publish job formats every release from a standard template (`.github/scripts/make-release-body.sh` + `.github/release.yml`): summary, What's New / Improvements / Bug Fixes from this changelog, Downloads, Compatibility, Installation Notes, and a Full Changelog compare link. Pre-releases are detected automatically from the version (a hyphen, e.g. `1.3.0-beta.1`).

### Changed

- **Code restructured one folder per service** for easier maintenance: `lib/src/core/` (platform detection, link resolver, download engine) + `lib/src/platforms/{youtube,terabox,mega,social,cloud}/` (Cobalt client lives in `social/`), each with its own README, + `lib/src/ui/` for the platform shells.
- Linux does not use the `yaru`/`adwaita` packages: both are built on the `material_ui` fork whose `ThemeData` is incompatible with Flutter's `MaterialApp`. Linux uses a hand-built theme instead (Ubuntu orange seed, Adwaita-grey scaffold).

### Fixed (CI)

- `flutter analyze` exits 1 on info-level lints alone in Flutter 3.47.7 — CI now runs `flutter analyze --no-fatal-infos`.
- IPA packaging: `flutter build ipa --no-codesign` produces an `.xcarchive`, not an iphoneos `.app` — the IPA is now packed from the archive.
- Windows installer: Inno Setup 6 does not ship `Indonesian.isl` — the language line was removed.
- macOS Universal: `flutter build macos --release` already produces a universal binary, so the merge step checks architectures with `lipo -info` first; app bundles are zipped with `ditto` so symlinks survive the artifact round-trip; the bundle's real on-disk name is lowercase (`finallink.app`, engine framework `FlutterMacOS.framework`), and the merge step matches it case-insensitively.

## 1.1.0 — 2026-12-05 (development milestone, not published on GitHub)

### Added

- **Cloud drives:** Dropbox (share link to direct link), Google Drive (export download, large-file confirm token handled), MediaFire (scrape), PixelDrain, GoFile.
- **More shorteners** in the resolver (including ouo.io, linkvertise, shrinkme).
- **Multi-connection chunked downloader:** 1-byte Range probe, then segments downloaded in parallel — 8/16/32/48/60 connections, selectable in Settings, default 32. Single-connection fallback when the server does not support Range. MEGA stays single-connection (cipher state depends on byte offset).
- **Android foreground service** (`flutter_foreground_task`): downloads keep running with a progress notification when the app goes to the background.

## 1.0.0 — 2026-12-05 (initial development milestone)

### Added

- **Terabox:** share file list + direct download links (WAP jsToken flow). Requires the user's own `ndus` login cookie, entered once in Settings.
- **MEGA:** public file links; real filename decrypted; file decrypted (AES-128-CTR) after download.
- **YouTube:** video (muxed, video+audio) + audio-only, via `youtube_explode_dart`.
- **Social via Cobalt API:** Facebook, Instagram, Threads, X, TikTok. Cobalt instance configurable in Settings (default `api.cobalt.tools`).
- **Short-link resolver:** follows redirects by hand, up to 12 hops, hop chain shown.
- **Downloader:** Dio-based download with progress + JSON history (`finallink_history.json`).
- **Tabs:** Download / History / Settings.
