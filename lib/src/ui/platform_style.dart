import 'dart:io';

/// Bahasa desain yang dipakai FinalLink di tiap platform.
///
/// DUA arah desain (dipilih Ruslim 2026-12-07, v1.3.0) — keduanya rasa
/// "programmer yang paham desain": tanpa gradien dekoratif, satu aksen
/// biru, komponen native, info padat dan jujur, state nyata.
///
/// - HP (Android + iOS) = Liquid Glass: latar abu sistem datar,
///   kartu putih dengan hairline, aksen biru sistem, judul kecil-tegas,
///   kolom link sebagai hero, baris daftar ala iOS.
/// - Desktop (macOS + Windows + Linux) = macOS Tahoe: sidebar solid,
///   kaca hanya di toolbar, tabel/daftar padat ala Finder, pintasan
///   keyboard terlihat, aksen biru yang sama.
///
/// Logika (resolve link, unduh, riwayat, pengaturan) tetap satu di
/// `lib/main.dart`; yang berganti per platform hanya cangkang + widget
/// (lihat `adaptive.dart`). Jangan bikin 5 salinan halaman.
enum AppStyle { material, cupertino, macos, fluent, gtk }

/// Gaya aktif di perangkat ini. Dipakai sekali di `AdaptiveApp` dan di
/// `HomePage.build` untuk memilih cangkang (tab bawah vs sidebar).
AppStyle get currentStyle {
  if (Platform.isIOS) return AppStyle.cupertino;
  if (Platform.isMacOS) return AppStyle.macos;
  if (Platform.isWindows) return AppStyle.fluent;
  if (Platform.isLinux) return AppStyle.gtk;
  return AppStyle.material; // Android + fallback
}

/// true untuk desktop (macOS / Windows / Linux): navigasi pakai sidebar,
/// bukan tab bawah seperti HP.
bool get isDesktopStyle =>
    currentStyle == AppStyle.macos ||
    currentStyle == AppStyle.fluent ||
    currentStyle == AppStyle.gtk;

/// true untuk HP (Android / iOS): arah Liquid Glass.
bool get isMobileStyle => !isDesktopStyle;
