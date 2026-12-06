/// Log debug in-memory untuk diagnosa di HP (v1.3.1).
///
/// Bukan telemetri: baris log hanya tersimpan di RAM perangkat, hilang
/// saat app ditutup, dan hanya terlihat di layar Pengaturan → Log debug.
/// Dipakai untuk mencari kenapa tombol "Cari link final" tidak
/// merespons di HP Ruslim (video 2026-12-07 04:01 WIT: link YouTube
/// sudah tertempel, tombol tetap "Cari link final", tanpa hasil dan
/// tanpa pesan error).
///
/// File ini murni Dart (tanpa import Flutter) supaya bisa dipakai dari
/// `lib/src/core/` dan `lib/src/platforms/` tanpa dependensi UI.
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
