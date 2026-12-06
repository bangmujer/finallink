import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/debug_log.dart';

const _scheme = 'http' + 's://';
const _ua =
    'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) '
    'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 '
    'Mobile/15E148 Safari/604.1';

String _join(List<String> parts) => parts.join('.');

/// Dropbox share link -> direct download link.
/// A share page with dl=0 becomes dl=1; content links are already direct.
String dropboxDirect(Uri uri) {
  final host = uri.host.toLowerCase();
  if (host == _join(['dl', 'dropboxusercontent', 'com'])) {
    return uri.toString();
  }
  final q = Map<String, String>.from(uri.queryParameters);
  q['dl'] = '1';
  return uri.replace(queryParameters: q).toString();
}

/// Google Drive share link -> export-download link.
/// Large files answer with a confirm page; the confirm token is
/// extracted and retried once. Returns the best direct URL found.
Future<String> googleDriveDirect(Uri uri) async {
  String? id;
  final segs = uri.pathSegments;
  final dIdx = segs.indexOf('d');
  if (dIdx >= 0 && dIdx + 1 < segs.length) {
    id = segs[dIdx + 1];
  }
  id ??= uri.queryParameters['id'];
  if (id == null || id.isEmpty) {
    throw Exception('Link Google Drive tidak dikenali (id file hilang).');
  }
  final host = _join(['drive', 'google', 'com']);
  var url =
      _scheme + host + '/uc?export=download&id=' + Uri.encodeComponent(id);
  final client = HttpClient();
  client.connectionTimeout = const Duration(seconds: 10);
  client.userAgent = _ua;
  try {
    for (var attempt = 0; attempt < 3; attempt++) {
      final req = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      req.followRedirects = false;
      final resp = await req
          .close()
          .timeout(const Duration(seconds: 15));
      final loc = resp.headers.value('location');
      final type = resp.headers.contentType?.mimeType ?? '';
      dlog(
        '[drive] percobaan $attempt: HTTP ${resp.statusCode}, '
        'location: ${loc != null && loc.isNotEmpty ? 'ada' : 'tidak ada'}, '
        'tipe: ${type.isEmpty ? '(kosong)' : type}',
      );
      if (loc != null && loc.isNotEmpty) {
        url = Uri.parse(url).resolve(loc).toString();
        // A redirect to the content host is the final link.
        if (!url.contains('drive') && !url.contains('google')) return url;
        continue;
      }
      if (type.contains('text/html')) {
        final body = await resp.transform(utf8.decoder).join();
        final confirm = RegExp(
          'confirm=([0-9A-Za-z_\\-]+)',
        ).firstMatch(body)?.group(1);
        final uuid = RegExp('uuid=([0-9A-Za-z_\\-]+)')
            .firstMatch(body)
            ?.group(1);
        if (confirm != null) {
          url =
              _scheme +
              host +
              '/uc?export=download&confirm=' +
              confirm +
              '&id=' +
              Uri.encodeComponent(id) +
              (uuid != null ? '&uuid=' + uuid : '');
          continue;
        }
        // Virus-scan warning page without a parseable token:
        // hand back the export URL; the downloader still tries it.
        return url;
      }
      await resp.drain<List<int>>([]);
      return url;
    }
    return url;
  } catch (e) {
    dlog('[drive] gagal: ${netErr(e)}');
    rethrow;
  } finally {
    client.close(force: true);
  }
}

/// MediaFire share page -> the real download button link (best effort).
Future<String> mediafireDirect(Uri uri) async {
  final dio = Dio(
    BaseOptions(
      headers: {'User-Agent': _ua},
      validateStatus: (_) => true,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );
  Response resp;
  try {
    resp = await dio.getUri(uri);
    dlog('[mediafire] GET ${resp.statusCode}');
  } catch (e) {
    dlog('[mediafire] GET gagal: ${netErr(e)}');
    rethrow;
  }
  final body = resp.data is String
      ? resp.data as String
      : resp.data.toString();
  // The download button carries the content-host link.
  final m = RegExp(
    'href="(https?://download[0-9]*\\.[^"]+)"',
  ).firstMatch(body);
  if (m != null) return m.group(1)!;
  final m2 = RegExp(
    '"(https?://[^"]*download[^"]*)"',
  ).firstMatch(body);
  if (m2 != null) return m2.group(1)!;
  throw Exception(
    'MediaFire tidak memberi link unduhan (halaman berubah / butuh tunggu).',
  );
}

class PixeldrainInfo {
  PixeldrainInfo(this.name, this.size, this.directUrl);
  final String name;
  final int size;
  final String directUrl;
}

/// PixelDrain share link -> API info + direct download link.
Future<PixeldrainInfo> pixeldrainInfo(Uri uri) async {
  final segs = uri.pathSegments;
  if (segs.isEmpty) throw Exception('Link PixelDrain tidak dikenali.');
  final id = segs.last;
  final host = _join(['pixeldrain', 'com']);
  final dio = Dio(
    BaseOptions(
      headers: {'User-Agent': _ua},
      validateStatus: (_) => true,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );
  Response resp;
  try {
    resp = await dio.get(_scheme + host + '/api/file/' + id + '/info');
    dlog('[pixeldrain] GET ${resp.statusCode}');
  } catch (e) {
    dlog('[pixeldrain] GET gagal: ${netErr(e)}');
    rethrow;
  }
  final data = resp.data is Map
      ? resp.data as Map
      : jsonDecode(resp.data.toString()) as Map;
  if (data['success'] == false) {
    throw Exception('PixelDrain: ${data['value'] ?? 'file tidak ditemukan'}');
  }
  final name = (data['name'] ?? 'file').toString();
  final size = (data['size'] as num?)?.toInt() ?? 0;
  return PixeldrainInfo(
    name,
    size,
    _scheme + host + '/api/file/' + id,
  );
}

class GofileFile {
  GofileFile(this.name, this.size, this.link);
  final String name;
  final int size;
  final String link;
}

/// GoFile share link -> guest token + contents API -> direct links.
Future<List<GofileFile>> gofileFiles(Uri uri) async {
  final segs = uri.pathSegments;
  if (segs.isEmpty) throw Exception('Link GoFile tidak dikenali.');
  final contentId = segs.last;
  final host = _join(['api', 'gofile', 'io']);
  final dio = Dio(
    BaseOptions(
      headers: {'User-Agent': _ua},
      validateStatus: (_) => true,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );
  Response acc;
  try {
    acc = await dio.post(
      _scheme + host + '/accounts',
      data: {},
    );
    dlog('[gofile] akun HTTP ${acc.statusCode}');
  } catch (e) {
    dlog('[gofile] akun gagal: ${netErr(e)}');
    rethrow;
  }
  final accData = acc.data is Map
      ? acc.data as Map
      : jsonDecode(acc.data.toString()) as Map;
  final token = accData['data']?['token']?.toString() ?? '';
  dlog('[gofile] token: ${token.isEmpty ? 'tidak ada' : 'ada'}');
  if (token.isEmpty) {
    throw Exception('GoFile menolak (tidak dapat token tamu).');
  }
  final res = await dio.get(
    _scheme +
        host +
        '/contents?contentId=' +
        Uri.encodeComponent(contentId) +
        '&token=' +
        token +
        '&wt=4fd6sg89d7s6',
  );
  dlog('[gofile] contents HTTP ${res.statusCode}');
  final data = res.data is Map
      ? res.data as Map
      : jsonDecode(res.data.toString()) as Map;
  final contents = data['data']?['contents'] as Map?;
  if (contents == null) {
    throw Exception('GoFile: folder kosong / link mati.');
  }
  final out = <GofileFile>[];
  for (final entry in contents.values) {
    final m = entry as Map;
    if (m['type'] == 'file') {
      out.add(
        GofileFile(
          (m['name'] ?? 'file').toString(),
          (m['size'] as num?)?.toInt() ?? 0,
          (m['link'] ?? '').toString(),
        ),
      );
    }
  }
  if (out.isEmpty) throw Exception('GoFile: tidak ada file di share ini.');
  return out;
}
