# Features

Everything below is implemented in the code in this repo (`lib/`). Nothing here is planned or promised — if it is not in the code, it is not on this page.

## Paste a link, get the media

Three tabs: **Download**, **History**, **Settings**. Paste a link in Download; FinalLink detects the service, resolves it to one or more download candidates (title, quality, extension, direct URL, size), and downloads the one you pick.

### Short links

Any short link is followed hop by hop — up to 12 manual redirect hops, with the hop chain shown — until the final URL is reached, then the matching handler takes over. Known shortener hosts include bit.ly, tinyurl, s.id, ouo.io, ouo.press, linkvertise, and shrinkme (full list in `lib/src/core/platform_detect.dart`).

Direct file links (mp4, mp3, pdf, zip, apk, …) download with progress, no resolver needed.

## Supported sources

### Terabox (`lib/src/platforms/terabox/`)

- Resolves share links to a file list with direct download links (WAP jsToken → shorturlinfo → dlink).
- **Requires your own login cookie `ndus`**, entered once in Settings. Anonymous access is blocked by Terabox. The cookie is stored on the device only (SharedPreferences key `terabox_ndus`) and sent to Terabox only.

### MEGA (`lib/src/platforms/mega/`)

- Public file links. The real filename is decrypted from the link attributes (AES-CBC), the file downloads on a single connection, and is decrypted afterwards (AES-128-CTR) into its final form. The encrypted `.enc` temp file is deleted after decryption.

### YouTube (`lib/src/platforms/youtube/`, raw InnerTube)

- Video+audio (muxed) single-file stream, video-only streams up to 2160p (H.264 first), and an audio-only track. Pick the quality you want from the candidate list.

### Facebook, Instagram, Threads, X, TikTok (`lib/src/platforms/social/`, Cobalt API)

- Resolved through the [Cobalt API](https://cobalt.tools). The Cobalt instance is configurable in Settings (default `rue-cobalt.xenon.zone`, stored on-device). If the configured instance fails, the client tries a fallback list of community instances in order. What each platform returns depends on Cobalt and on the source platform.

### Cloud drives (`lib/src/platforms/cloud/`)

- **Dropbox** — share links become direct download links (`dl=1` / `dl.dropboxusercontent.com`).
- **Google Drive** — export download; the large-file confirm token is handled automatically.
- **MediaFire** — direct link scraped from the share page.
- **PixelDrain** — file info + direct link.
- **GoFile** — file list + direct links.

## Downloads

- **Multi-connection chunked engine** (`lib/src/core/download_engine.dart`): a 1-byte Range probe checks size and Range support; files 2 MB and larger are split into segments downloaded in parallel — 8/16/32/48/60 connections, selectable in Settings, default 32. A segment that comes back empty is retried once. If the server does not support Range (or the file is small), the download falls back to a single connection.
- **MEGA is always single-connection**: the cipher state depends on the byte offset, so chunking is impossible.
- **Duplicate filenames** get a ` (n)` suffix instead of overwriting.
- **Foreground service** (Android and iOS only, `flutter_foreground_task`): downloads keep running with a progress + speed notification when the app leaves the foreground. On macOS, Windows, and Linux, downloads run inside the app.
- **History** — every finished download is appended to `finallink_history.json` in the app documents directory (title, size, date). The History tab lists it.

## Settings

- Terabox `ndus` cookie field (with a show/hide eye toggle).
- Cobalt instance address (default `rue-cobalt.xenon.zone`).
- Download connections: 8 / 16 / 32 / 48 / 60 (default 32).
- **Debug log (v1.3.1, diperluas v1.3.2 ke semua platform).** Pengaturan → Log debug: step-by-step record of every search (button tap, parsed URL, detected platform, each YouTube request with HTTP status + duration, candidate count, full error with type) — v1.3.2 adds Terabox, MEGA, Cobalt (per instance), Drive, MediaFire, PixelDrain, GoFile, shortlink hops, network-error detail (`netErr`: DioException type + message + underlying SocketException), and a "Tes koneksi" button (3 probes: Google generate_204, youtube.com, Cobalt instance). In-memory only, cleared when the app closes; Copy log + Clear buttons.

## Platform UI

Two design directions (v1.3.0, picked by Ruslim from 10 mockups): **Liquid Glass on phones, macOS Tahoe on desktop** — light themes everywhere (dark v1.2.x is gone), one system-blue accent, flat white cards with hairlines, no decorative gradients. Shared logic, native shell per platform (`lib/src/ui/` — `platform_style.dart` picks the style from the OS, `adaptive.dart` provides the `A*` widgets: `AdaptiveApp`, `AButton`, `ATextField`, `ACard`, `AListTile`, `ASegmented`, `AChip`, `ASectionTitle`, `AScreenTitle`, `AKbd`, `showAppMessage`).

| Platform | Style | Shell |
|---|---|---|
| Android | Liquid Glass (Material 3) | Big title + bottom tabs |
| iOS | Liquid Glass (Cupertino) | Big title + tab bar |
| macOS | macOS Tahoe (`macos_ui`) | Window + sidebar (Menu + Platform sections) |
| Windows | macOS Tahoe (Fluent, `fluent_ui`) | NavigationView + left pane |
| Linux | macOS Tahoe (GTK-adaptive) | Navigation rail + version footer |

History has a Semua / Berjalan / Selesai filter; running downloads show live progress in History too, with a Batal button. The Download tab shows an "N aktif" counter in its title while downloads run.

Linux note: the `yaru` and `adwaita` packages are intentionally not used — both depend on the `material_ui` fork whose `ThemeData` is incompatible with Flutter's `MaterialApp`. The Linux theme is hand-built instead.

## Project layout

```
lib/main.dart                  — UI (Download / History / Settings), one shared logic layer
lib/src/ui/                    — per-platform shells + adaptive widgets
lib/src/core/                  — platform_detect, link_resolver, download_engine
lib/src/platforms/youtube/     — YouTube
lib/src/platforms/terabox/     — Terabox
lib/src/platforms/mega/        — MEGA
lib/src/platforms/social/      — Facebook / IG / Threads / X / TikTok (Cobalt client inside)
lib/src/platforms/cloud/       — Dropbox / Drive / MediaFire / PixelDrain / GoFile
```

To fix one service, touch only its folder. Every platform returns the same `Candidate` (title, quality, extension, direct URL, size), so the download engine does not care where a link came from.
