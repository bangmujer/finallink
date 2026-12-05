import 'dart:io';

/// Bahasa desain yang dipakai FinalLink di tiap platform.
///
/// Android = Material 3, iOS = Cupertino, macOS = gaya Mac (macos_ui),
/// Windows = Fluent (fluent_ui), Linux = GTK/adaptif (tema manual).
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
