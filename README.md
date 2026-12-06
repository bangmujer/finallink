<div align="center">

# FinalLink

**Paste any link. Get the file.**

[![Build](https://github.com/bangmujer/finallink/actions/workflows/build.yml/badge.svg)](https://github.com/bangmujer/finallink/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/bangmujer/finallink)](https://github.com/bangmujer/finallink/releases/latest)
[![License](https://img.shields.io/github/license/bangmujer/finallink)](LICENSE)

Part of [MJR LABS](https://github.com/bangmujer) — Independent Software Development.

</div>

## Overview

FinalLink is an all-in-one downloader for Android, iOS, macOS, Windows, and Linux. Paste any link and it follows every short-link hop to the final URL, then downloads the media — Terabox, MEGA, YouTube, Facebook, Instagram, Threads, X, TikTok, Dropbox, Google Drive, MediaFire, PixelDrain, GoFile, any short link, or any direct file link.

One Flutter codebase, five platforms. The resolving, downloading, history, and settings logic is shared; only the shell changes per platform, each in its own native style. There is no account, no analytics, and no tracking — everything stays on the device.

## Screenshots

No screenshots are in the repository yet. See [docs/SCREENSHOTS.md](docs/SCREENSHOTS.md) for the four screens to capture before this section is filled in.

## Features

### Resolve first, download second

- Short links are followed hop by hop (up to 12 hops, chain shown) until the final URL, then the matching service handler takes over.
- Direct file links (mp4, mp3, pdf, zip, apk, …) download with progress, no resolver needed.
- Known shorteners include bit.ly, tinyurl, s.id, ouo.io, linkvertise, and shrinkme — 30 hosts in total (full list in `lib/src/core/platform_detect.dart`).

### Supported sources

- **Terabox** — share links resolve to a file list with direct download links. Requires your own `ndus` login cookie, entered once in Settings.
- **MEGA** — public file links; the real filename is decrypted and the file is decrypted (AES-128-CTR) after download.
- **YouTube** — video-only streams up to 2160p (H.264 first), a 360p video+audio single file, and an audio-only track, via raw InnerTube calls (VISIONOS + ANDROID + IOS).
- **Social** — Facebook, Instagram, Threads, X, TikTok via the Cobalt API. The instance is configurable in Settings (default `rue-cobalt.xenon.zone`, with a fallback list of community instances).
- **Cloud drives** — Dropbox share links become direct links; Google Drive handles large-file confirm tokens; MediaFire, PixelDrain, and GoFile resolve to direct links.

### Downloads

- **Multi-connection chunked engine** — a 1-byte Range probe, then files 2 MB and larger are split into segments downloaded in parallel (8/16/32/48/60 connections, default 32, changeable in Settings). Falls back to a single connection when the server does not support Range. MEGA always downloads on one connection: the cipher state depends on the byte offset.
- **Background downloads** — on Android and iOS downloads run in a foreground service with a progress notification. On desktop they run in the app.
- **History** — every finished download is recorded locally with title, size, and date. The History tab filters All / Running / Done, and running downloads show live progress with a Cancel button.
- **Duplicate filenames** get a ` (n)` suffix instead of overwriting.

### One app, five faces

| Platform | Style | Shell |
|---|---|---|
| Android | Liquid Glass (Material 3) | Large title + bottom tabs |
| iOS | Liquid Glass (Cupertino) | Large title + tab bar |
| macOS | macOS Tahoe | Window + sidebar (Menu + Platform sections) |
| Windows | macOS Tahoe (Fluent) | NavigationView + left pane |
| Linux | macOS Tahoe (GTK-adaptive) | Navigation rail + version footer |

Full detail: [FEATURES.md](FEATURES.md).

## Platform compatibility

| Platform | Minimum | Notes |
|---|---|---|
| Android | 7.0 (API 24) | APK includes arm64-v8a, armeabi-v7a, x86_64 |
| iOS | 15.0 (arm64) | Unsigned IPA — sideload |
| macOS | 12.0 | Universal (Apple Silicon + Intel) |
| Windows | 10, 64-bit (x64) | Single installer |
| Linux | 64-bit (x64) | Debian/Ubuntu `.deb` |

Web is not a supported target.

## Installation

Every push to `main` that passes CI publishes the same five files to a versioned release and to the rolling `latest` release. Download the current release (**v1.3.0**) from the [v1.3.0 release page](https://github.com/bangmujer/finallink/releases/tag/v1.3.0), or the newest build from [releases/latest](https://github.com/bangmujer/finallink/releases/latest).

| Platform | File | How to install |
|---|---|---|
| Android | `FinalLink.apk` | Download, allow install from unknown sources, install |
| iOS | `FinalLink.ipa` | Unsigned — install with a sideloading tool of your choice (AltStore, Sideloadly, TrollStore, …) |
| macOS | `FinalLink-macos.dmg` | Universal (Apple Silicon + Intel). Open the DMG, drag FinalLink to Applications |
| Windows | `FinalLink-Windows-Setup.exe` | Single installer (Inno Setup). Run it and follow the wizard |
| Linux | `FinalLink-linux.deb` | Debian/Ubuntu: `sudo dpkg -i FinalLink-linux.deb` |

Older versions: [all releases](https://github.com/bangmujer/finallink/releases).

## Development

Requires Flutter 3.47.7 (stable) — the same version CI uses — and Dart 3.13.5.

```sh
git clone https://github.com/bangmujer/finallink.git
cd finallink
flutter pub get
flutter build apk --release                 # Android
flutter build ipa --release --no-codesign   # iOS (unsigned)
flutter build macos --release               # macOS
flutter build windows --release             # Windows
flutter build linux --release               # Linux
```

Check changes with `flutter analyze --no-fatal-infos` and `flutter test`. Full prerequisites per platform and how CI builds and releases: [BUILDING.md](BUILDING.md).

## Privacy & security

- No account, no analytics, no tracking, no ads. Download history and settings — including the Terabox cookie and the Cobalt instance — are stored on the device only.
- Your Terabox cookie is sent to Terabox only. URLs you paste are sent to the Cobalt instance you configured when resolving social links.

Full detail: [PRIVACY.md](PRIVACY.md). To report a security issue, see [SECURITY.md](SECURITY.md).

## Documentation

- [FEATURES.md](FEATURES.md) — every supported source and option, in detail
- [BUILDING.md](BUILDING.md) — build from source and CI
- [CHANGELOG.md](CHANGELOG.md) — version history
- [LIMITATIONS.md](LIMITATIONS.md) — honest limits
- [PRIVACY.md](PRIVACY.md) — privacy and security
- [SECURITY.md](SECURITY.md) — reporting security issues
- [docs/SCREENSHOTS.md](docs/SCREENSHOTS.md) — screenshots to capture

## License

FinalLink is licensed under the Apache License 2.0 — see [LICENSE](LICENSE).

Built with [Flutter](https://flutter.dev), [Dio](https://pub.dev/packages/dio), [pointycastle](https://pub.dev/packages/pointycastle), [macos_ui](https://pub.dev/packages/macos_ui), [fluent_ui](https://pub.dev/packages/fluent_ui), and the [Cobalt API](https://cobalt.tools). Social downloads are resolved through Cobalt; FinalLink is not affiliated with Cobalt, Terabox, MEGA, Google, Meta, ByteDance, or X.

---

Maintained by Bang Mujer — MJR LABS.
