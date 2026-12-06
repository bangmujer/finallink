# social/

Facebook / Instagram / Threads / X / TikTok: diambil lewat Cobalt API
(server pengambil media, bisa diganti di Pengaturan).

Kalau satu layanan berubah, yang perlu diperbaiki hanya
`cobalt_client.dart` di folder ini (atau ganti server Cobalt-nya).

## Facebook — kenapa tidak pakai cara MJR Browser (2026-12-07)

MJR Browser mengambil video Facebook di dalam WebView-nya: halaman
dibuka di browser (tumpukan jaringan sistem + sesi login), lalu JS
memindai HTML halaman untuk URL `fbcdn.net` `.mp4`, meta `og:video`,
dan manifest DASH. Cara itu TIDAK bisa di-port mentah ke FinalLink
yang tanpa WebView — buktinya (diuji 2026-12-07, dua reel publik):

- `curl`/Python ke `m.facebook.com/reel/<id>/` (UA iPhone Safari):
  halaman lengkap ~300 KB, `og:video` + `fbcdn.net` mp4 ketemu, dan
  URL-nya teruji unduh (HTTP 206, `video/mp4`).
- `Dart`/`Dio` ke URL dan header yang SAMA: Facebook mengalihkan
  ke `login.php` (halaman 3.790 B, tanpa data video). Yang sudah
  disingkirkan sebagai penyebab: header `Accept` (harus seperti
  browser), `Accept-Encoding` (Dart otomatis kirim `gzip` — Facebook
  menjawab klien ber-kompresi dengan halaman ringkas tanpa video,
  tapi `identity` pun tetap kena login di Dart), besar-kecil huruf
  nama header, cookie, dan IP egress (Dart dan curl keluar lewat
  proxy yang sama, blok IP yang sama). Sisa penjelasan: sidik jari
  TLS tumpukan Dart (BoringSSL) — Facebook dikenal memakainya untuk
  deteksi bot. Di HP pun Dart memakai tumpukan yang sama, jadi klien
  Facebook langsung dari Dart kemungkinan besar tetap diblokir.
- Satu-satunya port yang setia ke cara MJR Browser: WebView di dalam
  FinalLink yang membuka link Facebook dan menjalankan JS pemindai
  MDM — itu fitur baru (bukan perbaikan kecil), belum dibangun.

Sampai WebView itu ada, Facebook tetap lewat Cobalt (berhasil di
sebagian video — reel 1827795168436645 jalan, reel 1484473698087938
gagal di `rue-cobalt.xenon.zone`; rantai fallback Cobalt mencoba
instansi lain secara berurutan).
