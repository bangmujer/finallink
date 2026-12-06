import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/debug_log.dart';

const _scheme = 'http' + 's://';

/// Default instance: the official api.cobalt.tools now requires a JWT
/// (error.api.auth.jwt.missing), so it can no longer be the default.
/// This community instance answered properly in testing (Dec 2026).
const defaultCobaltInstance = 'rue-cobalt.xenon.zone';

/// Fallback instances, tried in order after the user's configured one.
/// Community instances come and go; trying several keeps social
/// downloads working when one instance dies or starts requiring auth.
const cobaltFallbackInstances = <String>[
  'rue-cobalt.xenon.zone',
  'cobaltapi.squair.xyz',
  'cobalt-api.kwiatekmiki.com',
  'api.cobalt.blackcat.sweeux.org',
  'cobalt.catterall.sh',
  'api.cobalt.tools',
];

/// Generic extractor for social / video hosts, via the open Cobalt API.
/// One POST returns a direct media link (or a picker list).
///
/// Every attempt has timeouts: without them a stalled instance hangs
/// the search button forever (no result, no error).
class CobaltClient {
  CobaltClient([this.instance = defaultCobaltInstance]);
  final String instance;

  Future<List<CobaltResult>> resolve(String url) async {
    final tried = <String>[];
    for (final host in [instance, ...cobaltFallbackInstances]) {
      if (tried.contains(host)) continue;
      tried.add(host);
      try {
        dlog('[cobalt] coba $host...');
        final r = await _resolveOn(host, url);
        dlog('[cobalt] $host OK: ${r.length} hasil');
        return r;
      } catch (e) {
        // Keep the last error; try the next instance.
        dlog('[cobalt] $host gagal: ${netErr(e)}');
        _lastError = e;
        continue;
      }
    }
    throw _lastError ??
        Exception('Tidak ada media yang bisa diambil dari link ini.');
  }

  Object? _lastError;

  Future<List<CobaltResult>> _resolveOn(String host, String url) async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );
    final endpoint = _scheme + host + '/';
    final resp = await dio.post(
      endpoint,
      data: jsonEncode({
        'url': url,
        'videoQuality': '720',
        'filenameStyle': 'basic',
        'downloadMode': 'auto',
      }),
      options: Options(
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        validateStatus: (_) => true,
      ),
    );
    final data = resp.data is Map
        ? resp.data as Map
        : jsonDecode(resp.data.toString()) as Map;
    final status = data['status']?.toString() ?? '';
    dlog('[cobalt] $host HTTP ${resp.statusCode}, status=$status');
    if (status == 'error') {
      throw Exception(
        (data['error']?['code'] ?? data['text'] ?? 'gagal').toString(),
      );
    }
    final results = <CobaltResult>[];
    if (status == 'redirect' || status == 'tunnel') {
      final u = data['url']?.toString() ?? '';
      final fn = data['filename']?.toString() ?? 'video.mp4';
      if (u.isNotEmpty) results.add(CobaltResult(fn, u));
    } else if (status == 'picker') {
      final items = (data['picker'] as List?) ?? [];
      for (final item in items) {
        final m = item as Map;
        final u = m['url']?.toString() ?? '';
        if (u.isEmpty) continue;
        results.add(
          CobaltResult(
            (m['type']?.toString() ?? 'media') + '.mp4',
            u,
          ),
        );
      }
    }
    if (results.isEmpty) {
      throw Exception('Tidak ada media yang bisa diambil dari link ini.');
    }
    return results;
  }
}

class CobaltResult {
  CobaltResult(this.filename, this.url);
  final String filename;
  final String url;
}
