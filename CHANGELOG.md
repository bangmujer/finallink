# Changelog

All notable changes to FinalLink. Versions 1.0.0 and 1.1.0 were built and verified locally during development; the first release published on GitHub is **1.2.0**.

## 1.3.2 — 2026-12-07

Debug semua platform: log v1.3.1 dari HP Ruslim membuktikan tombol bekerja (ketukan sampai ke kode), tapi **semua request YouTube gagal di level koneksi dalam <1 detik** (ketiga player POST + watch page: DioException) — bukan timeout, bukan HTTP 403 — dan Terabox pun error. Artinya masalahnya kemungkinan di jaringan/akses internet app-nya, bukan di YouTube saja.

### Added

- **Log debug untuk SEMUA platform.** Terabox (WAP → shorturlinfo → download → HEAD, per langkah dengan status HTTP + durasi), MEGA, Cobalt (tiap instance dicoba satu per satu), Google Drive, MediaFire, PixelDrain, GoFile, dan shortlink (tiap hop) — semuanya mencatat status + durasi atau detail kegagalan.
- **Detail error jaringan (`netErr`).** Dulu kegagalan cuma tercatat "DioException"; sekarang jenisnya dicatat (connectionError vs timeout vs badCertificate vs badResponse) + pesan + error aslinya (mis. `SocketException: Failed host lookup` vs `Network is unreachable`) — supaya ketahuan apakah ini DNS, data seluler per-app mati, atau blokir carrier.
- **Tombol "Tes koneksi" (Pengaturan → Log debug).** Tiga probe cepat: `connectivitycheck.gstatic.com/generate_204` (internet umum), `youtube.com` (khusus YouTube), instance Cobalt (jalur sosial). Kalau probe pertama gagal, app tidak bisa keluar internet sama sekali.

### Fixed

- **Keyboard kini menutup sendiri begitu pencarian selesai**, supaya hasil / pesan error langsung terlihat. Di v1.3.0 error-nya ada tapi ketutup keyboard, makanya kelihatan seperti tombol tidak merespons.

## 1.3.1 — 2026-12-07

Build debug: tombol "Cari link final" tidak merespons saat Ruslim mengetes link YouTube di iPhone (v1.3.0) — link sudah tertempel, tombol tetap "Cari link final", tanpa hasil dan tanpa pesan error.

### Added

- **Log debug (Pengaturan → Log debug).** Setiap langkah pencarian dicatat dengan jam: ketukan tombol, URL yang diurai, platform yang terdeteksi, tiap request YouTube (watch page visitorData, player POST VISIONOS / ANDROID / IOS dengan status HTTP + durasi), jumlah kandidat, dan error lengkap dengan tipenya. Log hanya tersimpan di RAM (hilang saat app ditutup), bisa disalin dan dibersihkan dari layar yang sama.

### Fixed

- **`_resolve()` tidak lagi diam total sebelum spinner.** URL kini diurai di dalam blok try dan `_busy` dinyalakan dulu, jadi kegagalan apa pun sebelum pencarian selalu menampilkan kotak error merah — tombol tidak bisa lagi tidak merespons tanpa pesan.

## 1.3.0 — 2026-12-07

Redesain UI/UX penuh, dipilih Ruslim dari 10 arah mockup: **Liquid Glass buat HP, macOS Tahoe buat desktop** — keduanya dengan rasa "programmer yang paham desain": tanpa gradien dekoratif, satu aksen biru sistem, komponen native, info padat dan jujur, state nyata (bukan semua sempurna). Tema gelap v1.2.x diganti terang di semua platform.

### Added

- **Liquid Glass (Android + iOS).** Latar abu sistem datar, kartu putih dengan hairline, judul layar besar-tegas, kolom link sebagai hero, tombol "Unduh" teks biru per kandidat, progress bar saat mengunduh, penanda "N aktif" di judul Unduh.
- **macOS Tahoe (macOS + Windows + Linux).** Sidebar dengan seksi Menu + Platform (Terabox / YouTube / MEGA membuka tab Unduh), footer versi, daftar Riwayat padat ala Finder, pintasan keyboard terlihat (Enter untuk mencari).
- **Filter Riwayat.** Segmented Semua / Berjalan / Selesai — unduhan yang sedang berjalan kini tampil di Riwayat dengan progress hidup + kecepatan + tombol Batal, bukan hanya di tab Unduh.
- **Tombol mata di cookie ndus.** Cookie Terabox bisa ditampilkan/disembunyikan di Pengaturan.

### Changed

- Semua tema jadi terang (dulu gelap di kelima platform); kartu tanpa bayangan, chip platform netral kecuali platform hasil resolve (biru).
- Pesan error memakai latar merah muda terang + teks merah tua (dulu kotak merah gelap).

### Fixed

- **Versi paket .deb kini diambil dari pubspec.yaml.** Sebelumnya hardcode `1.1.0` di workflow, jadi apt tidak mendeteksi upgrade ke versi baru.

## 1.2.2 — 2026-12-06

YouTube now uses the same extraction as MJR Browser (MDM): raw InnerTube `player` calls as the VISIONOS client (with the watch page's `visitorData` as `X-Goog-Visitor-Id`), ANDROID for the muxed single-file stream, IOS as fallback. The `youtube_explode_dart` library is gone — its `videos.get` threw `VideoUnavailableException` whenever YouTube bot-gated a network, and its manifest fetch took 7–50+ s. The same video now resolves in ~1.5 s with up to 2160p video-only + audio, and the VISIONOS/ANDROID stream URLs were range-tested (HTTP 206 at byte 0, 2,000,000 and 8,000,000).

### Added

- YouTube: video-only streams up to 2160p (H.264 first) alongside the 360p video+audio single file and the audio-only track.

### Changed

- YouTube extraction rewritten on raw InnerTube (VISIONOS + ANDROID + IOS), ported from MJR Browser's `YouTubeExtraction.swift`; `youtube_explode_dart` dependency removed.

## 1.2.1 — 2026-12-06

Search could silently do nothing: the resolve path had no timeouts anywhere, so a stalled request left the button stuck on "Mencari…" forever — no result, no error. This release also fixes the dead default Cobalt instance.

### Fixed

- **Search never hangs silently anymore.** Timeouts on every network step (short-link resolver 10–15 s per hop, YouTube 30 s, Cobalt 12/20 s per instance, MEGA / MediaFire / PixelDrain / GoFile 15/20 s, Terabox 15/30 s, Google Drive 10/15 s) plus a global 60-second guard in the search button: it always comes back with either results or a readable Indonesian error message.
- **Cobalt default instance replaced.** The official `api.cobalt.tools` now requires a JWT (`error.api.auth.jwt.missing`), so Facebook / Instagram / Threads / X / TikTok all failed. Default is now `rue-cobalt.xenon.zone` (verified answering in Dec 2026), and the client tries a fallback list of community instances in order when the configured one fails — the instance is still configurable in Settings.
- **YouTube errors in plain words.** A `VideoUnavailableException` from `youtube_explode_dart` now shows as "Video YouTube tidak bisa dibuka…" instead of the raw library text.
- **youtube_explode_dart reverted 3.1.0 → 2.5.3.** Version 3.1.0 failed every sandbox test (4/4) while 2.5.3 resolved the same video at least once; the 3.x Deno-based signature solver has no runtime on iOS/Android. YouTube itself bot-gates datacenter IPs ("Sign in to confirm you're not a bot"), so sandbox verification of YouTube stays limited — the real test is on a phone.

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
