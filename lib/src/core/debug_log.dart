/// Log debug in-memory untuk diagnosa di HP (v1.3.1).
///
/// Bukan telemetri: baris log hanya tersimpan di RAM perangkat, hilang
/// saat app ditutup, dan hanya terlihat di layar Pengaturan → Log debug.
/// Dipakai untuk mencari kenapa tombol "Cari link final" tidak
/// merespons di HP Ruslim (video 2026-12-07 04:01 WIT: link YouTube
/// sudah tertempel, tombol tetap "Cari link final", tanpa hasil dan
/// tanpa pesan error).
///
/// v1.3.2: log diperluas ke SEMUA platform (Terabox, MEGA, Cobalt,
/// Drive, MediaFire, PixelDrain, GoFile, shortlink) + detail error
/// jaringan, karena log v1.3.1 membuktikan semua request YouTube gagal
/// di level koneksi (DioException, <1 detik) dan Terabox pun error.
///
/// File ini murni Dart (tanpa import Flutter) supaya bisa dipakai dari
/// `lib/src/core/` dan `lib/src/platforms/` tanpa dependensi UI.
import 'package:dio/dio.dart';
final debugLogLines = <String>[];

/// Pendengar yang dipanggil tiap ada baris baru (UI mendaftarkan
/// setState di sini supaya tampilan log ikut bergerak).
final _debugLogListeners = <void Function()>[];

void addDebugLogListener(void Function() fn) {
  _debugLogListeners.add(fn);
}

void removeDebugLogListener(void Function() fn) {
  _debugLogListeners.remove(fn);
}

void dlog(String msg) {
  final now = DateTime.now();
  final t = '${now.hour.toString().padLeft(2, '0')}:'
      '${now.minute.toString().padLeft(2, '0')}:'
      '${now.second.toString().padLeft(2, '0')}';
  debugLogLines.add('[$t] $msg');
  if (debugLogLines.length > 300) {
    debugLogLines.removeRange(0, debugLogLines.length - 300);
  }
  for (final fn in _debugLogListeners) {
    fn();
  }
}

void clearDebugLog() {
  debugLogLines.clear();
  for (final fn in _debugLogListeners) {
    fn();
  }
}

/// Detail kegagalan jaringan dalam satu baris, dengan info yang
/// membedakan penyebabnya — jenis DioException (connectionError vs
/// timeout vs badCertificate vs badResponse), pesan, dan error aslinya
/// (SocketException: "Failed host lookup", "Network is unreachable",
/// "Connection refused", ...). Tanpa ini, semua kegagalan cuma terbaca
/// "DioException" dan tidak bisa dibedakan.
String netErr(Object e) {
  if (e is DioException) {
    final inner = e.error?.toString() ?? '';
    final msg = e.message ?? '';
    final parts = <String>[e.type.toString()];
    if (msg.isNotEmpty) parts.add(msg);
    if (inner.isNotEmpty && inner != msg) parts.add('asli: $inner');
    final code = e.response?.statusCode;
    if (code != null) parts.add('HTTP $code');
    return parts.join(' | ');
  }
  return e.toString();
}
