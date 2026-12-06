import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import '../platforms/cloud/cloud_clients.dart';
import '../platforms/social/cobalt_client.dart';
import '../platforms/mega/mega_client.dart';
import 'debug_log.dart';
import 'platform_detect.dart';
import '../platforms/terabox/terabox_client.dart';
import '../platforms/youtube/youtube_client.dart';

class Candidate {
  Candidate({
    required this.title,
    required this.quality,
    required this.ext,
    required this.url,
    this.size = 0,
    this.megaLink,
    this.isMegaEncrypted = false,
  });
  final String title;
  final String quality;
  final String ext;
  final String url;
  final int size;
  final MegaLink? megaLink;
  final bool isMegaEncrypted;
}

class ResolveResult {
  ResolveResult({
    required this.originalUrl,
    required this.finalUrl,
    required this.chain,
    required this.platform,
    required this.candidates,
    this.note,
    this.needsTeraboxLogin = false,
  });
  final String originalUrl;
  final String finalUrl;
  final List<String> chain;
  final DlPlatform platform;
  final List<Candidate> candidates;
  final String? note;
  final bool needsTeraboxLogin;
}

/// Follow redirects by hand (max 12 hops) and return the final address.
///
/// Every hop has a timeout: without one a stalled host hangs the
/// search button forever (no result, no error).
Future<(String, List<String>)> resolveShortLink(String url) async {
  final chain = <String>[url];
  var current = url;
  final client = HttpClient();
  client.connectionTimeout = const Duration(seconds: 10);
  client.userAgent =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) '
      'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 '
      'Mobile/15E148 Safari/604.1';
  try {
    for (var i = 0; i < 12; i++) {
      final uri = Uri.parse(current);
      final req = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 15));
      req.followRedirects = false;
      final resp = await req
          .close()
          .timeout(const Duration(seconds: 15));
      final loc = resp.headers.value('location');
      // Drain so the connection can close cleanly.
      await resp.drain<List<int>>([]).timeout(
        const Duration(seconds: 5),
        onTimeout: () => <int>[],
      );
      if (loc == null || loc.isEmpty) break;
      final next = uri.resolve(loc).toString();
      if (next == current) break;
      current = next;
      chain.add(current);
      final code = resp.statusCode;
      dlog('[shortlink] hop ${chain.length - 1}: $code → $current');
      if (code < 300 || code >= 400) break;
    }
  } catch (e) {
    dlog('[shortlink] gagal: ${netErr(e)}');
    rethrow;
  } finally {
    client.close(force: true);
  }
  return (current, chain);
}

Future<ResolveResult> resolveLink(
  String raw, {
  String? teraboxNdus,
  String cobaltInstance = defaultCobaltInstance,
}) async {
  final original = normalizeUrl(raw);
  final detected = detectPlatform(Uri.parse(original));
  dlog('[resolve] $original → platform ${platformLabel(detected)}');
  var finalUrl = original;
  var chain = <String>[original];
  // Short links and share links always resolve first: the final address
  // is what the platform step needs.
  if (detected == DlPlatform.shortlink ||
      detected == DlPlatform.tiktok ||
      detected == DlPlatform.unknown ||
      detected == DlPlatform.dropbox ||
      detected == DlPlatform.googledrive ||
      detected == DlPlatform.mediafire ||
      detected == DlPlatform.pixeldrain ||
      detected == DlPlatform.gofile) {
    try {
      final r = await resolveShortLink(original);
      finalUrl = r.$1;
      chain = r.$2;
      dlog('[resolve] shortlink ${chain.length} hop → $finalUrl');
    } catch (_) {
      // Keep the original link; the platform step may still work.
      dlog('[resolve] shortlink gagal, pakai link asli');
    }
  }
  final platform = detectPlatform(Uri.parse(finalUrl));
  final uri = Uri.parse(finalUrl);

  switch (platform) {
    case DlPlatform.youtube:
      dlog('[youtube] candidates($finalUrl)');
      final list = await YoutubeClient().candidates(finalUrl);
      dlog('[youtube] ${list.length} kandidat');
      return ResolveResult(
        originalUrl: original,
        finalUrl: finalUrl,
        chain: chain,
        platform: platform,
        candidates: list
            .map(
              (c) => Candidate(
                title: c.title,
                quality: c.quality,
                ext: c.ext,
                url: c.url,
                size: c.size,
              ),
            )
            .toList(),
      );
    case DlPlatform.mega:
      final link = parseMegaLink(uri);
      if (link == null) {
        throw Exception('Link MEGA tidak dikenali (id / kunci hilang).');
      }
      dlog('[mega] info(${link.nodeId})');
      final info = await megaFileInfo(link);
      dlog('[mega] ${info.name} (${info.size} byte)');
      return ResolveResult(
        originalUrl: original,
        finalUrl: finalUrl,
        chain: chain,
        platform: platform,
        candidates: [
          Candidate(
            title: info.name,
            quality: 'File MEGA (terenkripsi, didekripsi otomatis)',
            ext: info.name.contains('.')
                ? info.name.split('.').last
                : 'bin',
            url: info.downloadUrl,
            size: info.size,
            megaLink: link,
            isMegaEncrypted: true,
          ),
        ],
      );
    case DlPlatform.terabox:
      if (teraboxNdus == null || teraboxNdus.isEmpty) {
        return ResolveResult(
          originalUrl: original,
          finalUrl: finalUrl,
          chain: chain,
          platform: platform,
          candidates: const [],
          needsTeraboxLogin: true,
          note:
              'Terabox butuh login: isi cookie ndus di Pengaturan dulu. '
              'Tanpa login, Terabox menolak daftar file.',
        );
      }
      final tb = TeraboxClient(teraboxNdus);
      dlog('[terabox] listFiles($uri)');
      final files = await tb.listFiles(uri);
      dlog('[terabox] ${files.length} item di share');
      final cands = <Candidate>[];
      for (final f in files.where((f) => !f.isDir)) {
        final dl = await tb.directLink(uri, f);
        cands.add(
          Candidate(
            title: f.name,
            quality: 'Terabox',
            ext: f.name.contains('.') ? f.name.split('.').last : 'bin',
            url: dl,
            size: f.size,
          ),
        );
      }
      if (cands.isEmpty) {
        throw Exception('Share Terabox ini tidak berisi file.');
      }
      return ResolveResult(
        originalUrl: original,
        finalUrl: finalUrl,
        chain: chain,
        platform: platform,
        candidates: cands,
      );
    case DlPlatform.facebook:
    case DlPlatform.instagram:
    case DlPlatform.threads:
    case DlPlatform.x:
    case DlPlatform.tiktok:
      dlog('[cobalt] $cobaltInstance → $finalUrl');
      final results = await CobaltClient(
        cobaltInstance,
      ).resolve(finalUrl);
      return ResolveResult(
        originalUrl: original,
        finalUrl: finalUrl,
        chain: chain,
        platform: platform,
        candidates: results
            .map(
              (r) => Candidate(
                title: r.filename,
                quality: platformLabel(platform),
                ext: r.filename.contains('.')
                    ? r.filename.split('.').last
                    : 'mp4',
                url: r.url,
              ),
            )
            .toList(),
      );
    case DlPlatform.dropbox:
      final direct = dropboxDirect(uri);
      final name = uri.pathSegments.isEmpty
          ? 'file'
          : uri.pathSegments.last;
      return ResolveResult(
        originalUrl: original,
        finalUrl: direct,
        chain: chain,
        platform: platform,
        candidates: [
          Candidate(
            title: name,
            quality: 'Dropbox',
            ext: name.contains('.') ? name.split('.').last : 'bin',
            url: direct,
          ),
        ],
      );
    case DlPlatform.googledrive:
      dlog('[drive] direct($uri)');
      final direct = await googleDriveDirect(uri);
      return ResolveResult(
        originalUrl: original,
        finalUrl: direct,
        chain: chain,
        platform: platform,
        candidates: [
          Candidate(
            title: 'Google Drive file',
            quality: 'Google Drive',
            ext: 'bin',
            url: direct,
          ),
        ],
        note:
            'Nama file Drive baru ketahuan saat unduhan mulai; '
            'file besar kadang minta konfirmasi dulu.',
      );
    case DlPlatform.mediafire:
      dlog('[mediafire] direct($uri)');
      final direct = await mediafireDirect(uri);
      final name = uri.pathSegments.isEmpty
          ? 'file'
          : uri.pathSegments.last;
      return ResolveResult(
        originalUrl: original,
        finalUrl: direct,
        chain: chain,
        platform: platform,
        candidates: [
          Candidate(
            title: name,
            quality: 'MediaFire',
            ext: name.contains('.') ? name.split('.').last : 'bin',
            url: direct,
          ),
        ],
      );
    case DlPlatform.pixeldrain:
      dlog('[pixeldrain] info($uri)');
      final info = await pixeldrainInfo(uri);
      return ResolveResult(
        originalUrl: original,
        finalUrl: finalUrl,
        chain: chain,
        platform: platform,
        candidates: [
          Candidate(
            title: info.name,
            quality: 'PixelDrain',
            ext: info.name.contains('.')
                ? info.name.split('.').last
                : 'bin',
            url: info.directUrl,
            size: info.size,
          ),
        ],
      );
    case DlPlatform.gofile:
      dlog('[gofile] files($uri)');
      final files = await gofileFiles(uri);
      return ResolveResult(
        originalUrl: original,
        finalUrl: finalUrl,
        chain: chain,
        platform: platform,
        candidates: files
            .map(
              (f) => Candidate(
                title: f.name,
                quality: 'GoFile',
                ext: f.name.contains('.') ? f.name.split('.').last : 'bin',
                url: f.link,
                size: f.size,
              ),
            )
            .toList(),
      );
    case DlPlatform.direct:
      final name = uri.pathSegments.isEmpty
          ? 'file'
          : uri.pathSegments.last;
      return ResolveResult(
        originalUrl: original,
        finalUrl: finalUrl,
        chain: chain,
        platform: platform,
        candidates: [
          Candidate(
            title: name,
            quality: 'File langsung',
            ext: name.contains('.') ? name.split('.').last : 'bin',
            url: finalUrl,
          ),
        ],
      );
    case DlPlatform.shortlink:
    case DlPlatform.unknown:
      // After resolving, if the final address is a media/file page,
      // offer it as a direct download; otherwise hand back the link.
      try {
        final dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
          ),
        );
        final head = await dio.head(
          finalUrl,
          options: Options(
            followRedirects: true,
            validateStatus: (_) => true,
          ),
        );
        final type =
            head.headers.value('content-type')?.toLowerCase() ?? '';
        final len =
            int.tryParse(head.headers.value('content-length') ?? '') ?? 0;
        dlog('[shortlink] HEAD ${head.statusCode} ${type.isEmpty ? '(tanpa tipe)' : type}');
        if (!type.contains('text/html') && type.isNotEmpty) {
          final name = uri.pathSegments.isEmpty
              ? 'file'
              : uri.pathSegments.last;
          return ResolveResult(
            originalUrl: original,
            finalUrl: finalUrl,
            chain: chain,
            platform: DlPlatform.direct,
            candidates: [
              Candidate(
                title: name,
                quality: type,
                ext: name.contains('.') ? name.split('.').last : 'bin',
                url: finalUrl,
                size: len,
              ),
            ],
          );
        }
      } catch (_) {}
      return ResolveResult(
        originalUrl: original,
        finalUrl: finalUrl,
        chain: chain,
        platform: platform,
        candidates: const [],
        note: chain.length > 1
            ? 'Link final sudah ketemu di bawah — salin / buka dari sana.'
            : 'Tidak ada media langsung di link ini. Salin link finalnya.',
      );
  }
}
