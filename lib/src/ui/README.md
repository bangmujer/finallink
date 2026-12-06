# UI per platform — `lib/src/ui/`

Tiap platform tampil beda, sesuai bahasa desainnya sendiri (permintaan
Ruslim 2026-12-05). Logika (resolve link, unduh, riwayat, pengaturan)
tetap satu di `lib/main.dart`; yang berganti hanya cangkang + widget.

Dua arah desain (v1.3.0, dipilih Ruslim dari 10 mockup): **Liquid Glass
buat HP, macOS Tahoe buat desktop** — keduanya rasa "programmer yang
paham desain": latar terang datar, satu aksen biru sistem (#007AFF),
kartu putih + hairline, tanpa gradien dekoratif, info padat dan jujur,
state nyata. Tema gelap v1.2.x sudah tidak ada.

| Platform | Gaya | Paket | Cangkang |
|---|---|---|---|
| Android | Liquid Glass (Material 3) | Flutter bawaan | Judul besar + tab bawah |
| iOS | Liquid Glass (Cupertino) | Flutter bawaan | Judul besar + tab bar |
| macOS | macOS Tahoe | `macos_ui` | MacosWindow + Sidebar (Menu + Platform) |
| Windows | macOS Tahoe (Fluent) | `fluent_ui` | NavigationView + panel kiri |
| Linux | macOS Tahoe (GTK/adaptif) | — | NavigationRail + footer versi |

## File

- `platform_style.dart` — enum `AppStyle` + `currentStyle` (dari
  `dart:io` `Platform`) + `isDesktopStyle` (desktop = sidebar, HP = tab
  bawah) + `isMobileStyle`. Satu-satunya tempat yang memutuskan
  "platform apa ini".
- `adaptive.dart` — token desain bersama (`kAccent`, `kScreenBg`,
  `kHairline`, warna status) + widget adaptif yang dipakai halaman:
  `AdaptiveApp` (MaterialApp / CupertinoApp / MacosApp / FluentApp /
  MaterialApp + tema GTK manual), `AButton` (primary lebar penuh +
  text), `AIconButton`, `ATextField`, `ACard`, `AListTile`,
  `ASegmented`, `AChip` (dengan `selected` biru), `ASectionTitle`
  (label kecil kapital), `AScreenTitle` (judul layar besar-tegas),
  `AKbd` (penanda pintasan keyboard), `AMutedText`, `showAppMessage`
  (SnackBar di Material/GTK, toast melayang di Cupertino/macOS/Fluent
  yang tidak punya SnackBar).

## Aturan

- Tambah halaman/fitur baru: pakai widget `A*` di atas, jangan widget
  Material langsung — supaya tampilan di 5 platform ikut berubah.
- Jangan bikin 5 salinan halaman. Kalau satu kontrol belum ada
  padanannya di suatu platform, tambah satu widget `A*` baru di sini.
- Ikon aksi di isi halaman masih memakai glyph Material (`Icons.*`) —
  polish berikutnya: petakan ke CupertinoIcons / FluentIcons per
  platform di `AIconButton`.
- Verifikasi lokal di sandbox hanya bisa jalur Android (APK) +
  `flutter analyze` + tes; macOS/Windows/Linux/iOS dibuktikan CI
  (workflow `build.yml` membangun kelimanya).
