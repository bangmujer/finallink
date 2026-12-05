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

## Desktop (macOS / Windows / Linux)

Satu codebase yang sama jalan juga di desktop — folder `macos/`,
`windows/`, `linux/` sudah ada di repo. Yang beda cuma satu:
foreground service (notifikasi unduhan) hanya ada di Android/iOS;
di desktop unduhan jalan biasa tanpa service, semua fitur lain sama
(Terabox, MEGA, YouTube, sosial, cloud, short link, multi-koneksi).

Build desktop dibuat otomatis oleh GitHub Actions di setiap push ke
`main`, dan diunggah ke release `latest` bareng APK + IPA:

- macOS: `FinalLink-macos.dmg` — **Universal** (jalan di Apple Silicon
  maupun Intel; CI me-build keduanya lalu digabung dengan `lipo`).
  Buka DMG, tarik app-nya ke Applications.
- Windows: `FinalLink-Windows-Setup.exe` — installer tunggal (Inno Setup).
  Jalankan, ikuti wizard, selesai — tidak perlu urus DLL.
- Linux: `FinalLink-linux.deb` — installer Debian/Ubuntu. Klik dua kali
  di Files, atau `sudo dpkg -i FinalLink-linux.deb`. Setelah terpasang,
  FinalLink muncul di menu aplikasi.

## Tampilan per platform

Tiap platform tampil beda, sesuai bahasa desainnya sendiri — bukan satu
tampilan iOS dipakai di mana-mana:

| Platform | Gaya | Cangkang |
|---|---|---|
| Android | Material 3 | AppBar + tab bawah |
| iOS | Cupertino | Tab bar + navigation bar ala iPhone |
| macOS | Gaya Mac | Jendela + sidebar kiri |
| Windows | Fluent | NavigationView + panel kiri |
| Linux | GTK/adaptif | Tema Ubuntu/Adwaita + rail navigasi kiri |

Logika (resolve, unduh, riwayat, pengaturan) tetap satu; yang berganti
hanya cangkang + widget lewat lapisan adaptif di `lib/src/ui/`. Catatan
jujur: paket `yaru`/`adwaita` tidak dipakai untuk Linux — keduanya
berdiri di atas fork `material_ui` yang `ThemeData`-nya tidak cocok
dengan `MaterialApp` Flutter, jadi Linux memakai tema manual (oranye
Ubuntu + abu Adwaita).

- `lib/main.dart` — UI (Unduh / Riwayat / Pengaturan). Logikanya satu;
  tampilannya beda per platform (lihat bawah).
- `lib/src/ui/` — tampilan per platform: `platform_style.dart`
  (pilih gaya dari `Platform`) + `adaptive.dart` (widget `A*`:
  `AdaptiveApp`, `AButton`, `ATextField`, `ACard`, `AListTile`,
  `ASegmented`, `AChip`, `showAppMessage`).
- `lib/src/core/` — mesin umum: `platform_detect.dart` (deteksi platform
  + daftar shortener), `link_resolver.dart` (resolve short link + dispatch),
  `download_engine.dart` (unduhan multi-koneksi + riwayat)
- `lib/src/platforms/youtube/` — YouTube
- `lib/src/platforms/terabox/` — Terabox
- `lib/src/platforms/mega/` — MEGA
- `lib/src/platforms/social/` — Facebook / IG / Threads / X / TikTok
- `lib/src/platforms/cloud/` — Dropbox / Drive / MediaFire / PixelDrain /
  GoFile

Mau perbaiki satu layanan, sentuh foldernya saja. Semua platform
mengembalikan `Candidate` yang sama (judul, kualitas, ekstensi,
URL langsung, ukuran), jadi mesin unduh tidak peduli asalnya dari mana.

Repo: github.com/bangmujer/finallink
