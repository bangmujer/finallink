# FinalLink

All-in-one downloader, Flutter untuk Android & iOS.

Tempel link apa saja — FinalLink mengikuti semua lompatan short link
sampai ke link final, lalu mengambil medianya:

- **Terabox** — daftar file share + link unduhan langsung
  (butuh cookie login `ndus`, diisi sekali di Pengaturan)
- **MEGA** — link file publik, nama asli didekripsi, file didekripsi
  otomatis setelah diunduh (AES-128-CTR)
- **YouTube** — video (muxed, video+audio) + audio saja
- **Facebook, Instagram, Threads, X, TikTok** — via Cobalt API
- **Dropbox** — share link jadi link langsung (dl=1)
- **Google Drive** — export-download, token konfirmasi file besar diurus
- **MediaFire, PixelDrain, GoFile** — link unduhan langsung
- **Short link** (bit.ly, tinyurl, s.id, ouo.io, linkvertise, dll) —
  semua di-resolve ke link final, rantai lompatannya ditampilkan
- **File langsung** — mp4, mp3, pdf, zip, apk, dll diunduh dengan progres

## Kecepatan (ala MDM)

Unduhan pakai mesin multi-koneksi: probe 1-byte Range dulu untuk tahu
ukuran + dukungan Range, lalu file dipecah jadi segmen (8/16/32/48/60
koneksi, bisa dipilih di Pengaturan, bawaan 32) dan semua segmen diunduh
bareng, masing-masing tulis di offset-nya. Segmen yang kosong diulang
sekali. Kalau server tidak mendukung Range, otomatis balik 1 koneksi.

Di Android, unduhan jalan di **foreground service** (notifikasi progres +
kecepatan), jadi tetap jalan walau app pindah ke background.

## Build lokal (Android)

```sh
source ~/development/flutter-env.sh
flutter pub get
flutter build apk --release
```

APK ada di `build/app/outputs/flutter-apk/app-release.apk`.

## Build via GitHub Actions

Sekali push ke `main`, workflow `FinalLink APK+IPA v1.0.0` jalan:

- job `build-apk` (ubuntu) → `app-release.apk`
- job `build-ipa` (macOS, unsigned) → `FinalLink.ipa`

Keduanya diunggah sebagai artifact, lalu dipublish ke release `latest`.

## Struktur

- `lib/src/platform_detect.dart` — deteksi platform dari link
- `lib/src/link_resolver.dart` — resolve short link + dispatch per platform
- `lib/src/terabox_client.dart` — alur WAP → shorturlinfo → dlink
- `lib/src/mega_client.dart` — API file + dekripsi atribut & file
- `lib/src/youtube_client.dart` — stream video/audio
- `lib/src/cobalt_client.dart` — Facebook / IG / Threads / X / TikTok
- `lib/src/cloud_clients.dart` — Dropbox / Drive / MediaFire /
  PixelDrain / GoFile
- `lib/src/download_engine.dart` — unduhan multi-koneksi + riwayat
- `lib/main.dart` — UI (Unduh / Riwayat / Pengaturan)

Repo: github.com/bangmujer/finallink
