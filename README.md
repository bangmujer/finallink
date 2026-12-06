# FinalLink

[![Build](https://github.com/bangmujer/finallink/actions/workflows/build.yml/badge.svg)](https://github.com/bangmujer/finallink/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/bangmujer/finallink)](https://github.com/bangmujer/finallink/releases/latest)
[![Flutter](https://img.shields.io/badge/Flutter-3.47.7-02569B?logo=flutter)](https://flutter.dev)

Paste any link — FinalLink follows every short-link hop to the final URL, then grabs the media. One Flutter codebase, five platforms, each with its own native look: Android, iOS, macOS, Windows, and Linux.

**Supported sources:** Terabox · MEGA · YouTube · Facebook, Instagram, Threads, X, TikTok (via Cobalt) · Dropbox · Google Drive · MediaFire · PixelDrain · GoFile · any short link · any direct file link.

## Install

Every green push to `main` publishes the same files to the versioned release and to the rolling `latest` release.

| Platform | File | Size | How to install |
|---|---|---|---|
| Android | [FinalLink.apk](https://github.com/bangmujer/finallink/releases/download/v1.2.0/FinalLink.apk) | ~54.5 MB | Download, allow install from unknown sources, install |
| iOS | [FinalLink.ipa](https://github.com/bangmujer/finallink/releases/download/v1.2.0/FinalLink.ipa) | ~7.9 MB | Unsigned — install with a sideloading tool of your choice (AltStore, Sideloadly, TrollStore, …) |
| macOS | [FinalLink-macos.dmg](https://github.com/bangmujer/finallink/releases/download/v1.2.0/FinalLink-macos.dmg) | ~22 MB | Universal (Apple Silicon + Intel). Open the DMG, drag the app to Applications |
| Windows | [FinalLink-Windows-Setup.exe](https://github.com/bangmujer/finallink/releases/download/v1.2.0/FinalLink-Windows-Setup.exe) | ~10.7 MB | Single installer (Inno Setup). Run it and follow the wizard |
| Linux | [FinalLink-linux.deb](https://github.com/bangmujer/finallink/releases/download/v1.2.0/FinalLink-linux.deb) | ~8.2 MB | Debian/Ubuntu: `sudo dpkg -i FinalLink-linux.deb` |

The rolling build is always at [github.com/bangmujer/finallink/releases/latest](https://github.com/bangmujer/finallink/releases/latest). Versioned releases (for example `v1.2.0`) keep the same files per version — see [CHANGELOG.md](CHANGELOG.md).

## What it does

- **Resolves first, downloads second.** Short links are followed hop by hop (up to 12 hops, chain shown) until the final URL, then the matching service handler takes over. Direct file links (mp4, mp3, pdf, zip, apk, …) download with progress.
- **Terabox** — share file list + direct download links. Needs your own login cookie (`ndus`), entered once in Settings.
- **MEGA** — public file links; the real filename is decrypted and the file itself is decrypted (AES-128-CTR) after download.
- **YouTube** — video+audio (muxed, best quality first) or audio-only.
- **Social** — Facebook, Instagram, Threads, X, TikTok via the [Cobalt API](https://cobalt.tools). The Cobalt instance is configurable in Settings (default `rue-cobalt.xenon.zone`; the client tries a fallback list of community instances when the configured one fails).
- **Cloud drives** — Dropbox share links become direct links; Google Drive handles large-file confirm tokens; MediaFire, PixelDrain, and GoFile resolve to direct links.
- **Fast downloads** — a 1-byte Range probe, then the file is split into segments downloaded in parallel (8/16/32/48/60 connections, default 32, changeable in Settings). Falls back to a single connection when the server does not support Range. MEGA always downloads on one connection: the cipher state depends on the byte offset.
- **Keeps going in the background** — on Android and iOS downloads run in a foreground service with a progress notification. On desktop they run in the app.
- **History** — every finished download is recorded in local JSON history with title, size, and date.

Full detail: [FEATURES.md](FEATURES.md).

## One app, five faces

The resolving, downloading, history, and settings logic is shared. Only the shell and widgets change per platform — see `lib/src/ui/` (`platform_style.dart` + `adaptive.dart`).

| Platform | Style | Shell |
|---|---|---|
| Android | Material 3 | AppBar + bottom tabs |
| iOS | Cupertino | Tab bar + navigation bar |
| macOS | Mac style | Window + left sidebar |
| Windows | Fluent | NavigationView + left pane |
| Linux | GTK-adaptive | Ubuntu-orange / Adwaita-grey theme + navigation rail |

## Build from source

Requires Flutter 3.47.7 (stable) — the same version CI uses.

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

Full instructions, prerequisites per platform, and how CI builds and releases: [BUILDING.md](BUILDING.md).

## Limitations

- Terabox needs your own `ndus` login cookie; anonymous access is blocked by Terabox.
- The iOS build is unsigned and must be sideloaded.
- Some shorteners use JavaScript challenges or CAPTCHAs that plain HTTP hops cannot pass.
- What each service allows depends on that service and on the Cobalt instance you use.

Full list: [LIMITATIONS.md](LIMITATIONS.md).

## Privacy & security

- No account, no analytics, no tracking. Download history and settings (including the Terabox cookie and the Cobalt instance) are stored on the device only.
- Your Terabox cookie is sent to Terabox only. URLs you paste are sent to the Cobalt instance you configured when resolving social links.

Full detail: [PRIVACY.md](PRIVACY.md).

## Documentation

- [FEATURES.md](FEATURES.md) — every supported source and option, in detail
- [BUILDING.md](BUILDING.md) — build from source and CI
- [CHANGELOG.md](CHANGELOG.md) — version history
- [LIMITATIONS.md](LIMITATIONS.md) — honest limits
- [PRIVACY.md](PRIVACY.md) — privacy and security

## License & credits

FinalLink is licensed under the Apache License 2.0 — see [LICENSE](LICENSE).

Built with [Flutter](https://flutter.dev), [youtube_explode_dart](https://pub.dev/packages/youtube_explode_dart), [Dio](https://pub.dev/packages/dio), [pointycastle](https://pub.dev/packages/pointycastle), [macos_ui](https://pub.dev/packages/macos_ui), [fluent_ui](https://pub.dev/packages/fluent_ui), and the [Cobalt API](https://cobalt.tools). Social downloads are resolved through Cobalt; FinalLink is not affiliated with Cobalt, Terabox, MEGA, Google, Meta, ByteDance, or X.
