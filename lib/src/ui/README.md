# UI per platform — `lib/src/ui/`

Tiap platform tampil beda, sesuai bahasa desainnya sendiri (permintaan
Ruslim 2026-12-05). Logika (resolve link, unduh, riwayat, pengaturan)
tetap satu di `lib/main.dart`; yang berganti hanya cangkang + widget.

| Platform | Gaya | Paket | Cangkang |
|---|---|---|---|
| Android | Material 3 | Flutter bawaan | AppBar + tab bawah |
| iOS | Cupertino | Flutter bawaan | CupertinoTabScaffold + navigation bar |
| macOS | Gaya Mac | `macos_ui` | MacosWindow + Sidebar |
| Windows | Fluent | `fluent_ui` | NavigationView + panel kiri |
| Linux | GTK/adaptif | `yaru` | YaruTheme + NavigationRail |

## File

- `platform_style.dart` — enum `AppStyle` + `currentStyle` (dari
  `dart:io` `Platform`) + `isDesktopStyle` (desktop = sidebar, HP = tab
  bawah). Satu-satunya tempat yang memutuskan "platform apa ini".
- `adaptive.dart` — widget adaptif yang dipakai halaman:
  `AdaptiveApp` (MaterialApp / CupertinoApp / MacosApp / FluentApp /
  MaterialApp + YaruTheme), `AButton` (primary + text), `AIconButton`,
  `ATextField`, `ACard`, `AListTile`, `ASegmented`, `AChip`,
  `ASectionTitle`, `AMutedText`, `showAppMessage` (SnackBar di
  Material/Yaru, toast melayang di Cupertino/macOS/Fluent yang tidak
  punya SnackBar).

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
