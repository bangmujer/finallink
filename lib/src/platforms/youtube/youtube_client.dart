import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/debug_log.dart';

class YoutubeCandidate {
  YoutubeCandidate(this.title, this.quality, this.ext, this.url, this.size);
  final String title;
  final String quality;
  final String ext;
  final String url;
  final int size;
}

/// YouTube stream extraction, ported from MJR Browser
/// (MDM `Sources/YouTube/YouTubeExtraction.swift`, proven on-device).
/// Raw InnerTube `player` calls via Dio — no extraction library:
///
/// 1. VISIONOS client (clientName VISIONOS 1.02, deviceModel
///    RealityDevice17,1, client id 101), with the watch page's
///    `visitorData` sent as `X-Goog-Visitor-Id`. Google Video serves
///    VISIONOS stream URLs whole — no PO token, no `n` parameter —
///    verified: ranged requests at byte 0 and byte 2,000,000 both
///    return HTTP 206. VISIONOS serves adaptive formats only
///    (video-only + audio-only), never muxed.
/// 2. ANDROID client (clientVersion 20.10.38) for the muxed
///    single-file stream (360p video+audio in one file). Its URL
///    was range-tested too: 206 at byte 0, 2,000,000 and 8,000,000.
/// 3. IOS client as the fallback when VISIONOS returns no usable
///    format (e.g. "made for kids" videos refuse VISIONOS).
///    Same behaviour as MJR Browser, 403-after-1MB included.
///
/// The previous `youtube_explode_dart` path is gone: its
/// `videos.get` (IOS client + watch page) throws
/// VideoUnavailableException whenever YouTube bot-gates a network,
/// and its manifest fetch took 7–50+ s from the sandbox. The title
/// now comes from the player response itself.
///
/// Timeouts are essential: without them a stalled request hangs
/// the search button forever (no result, no error).
class YoutubeClient {
  static const _playerHost = 'www.youtube.com';
  // Public web-client API key (the same key YouTube's own web
  // client ships; not a secret, no account attached).
  static const _apiKey = 'AIzaSyAO_FJ2SlqU8Q4STEHLGCilw_Y9_11qcW8';

  static const _safariUa =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) '
      'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 '
      'Safari/605.1.15';
  static const _iosUa =
      'com.google.ios.youtube/20.10.4 (iPhone16,2; U; '
      'CPU iOS 18_3_2 like Mac OS X;)';
  static const _androidUa =
      'com.google.android.youtube/20.10.38 (Linux; U; Android 11) gzip';

  Future<List<YoutubeCandidate>> candidates(String url) async {
    final videoId = _videoId(url);
    if (videoId == null) {
      throw Exception('Link YouTube tidak dikenali (id video hilang).');
    }
    dlog('[youtube] videoId: $videoId');
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        validateStatus: (_) => true,
      ),
    );
    final visitorData = await _visitorData(videoId, dio);
    dlog('[youtube] visitorData: ${visitorData == null ? 'tidak ada' : 'ada'}');

    // VISIONOS + ANDROID in parallel; IOS only if VISIONOS is empty.
    final results = await Future.wait([
      _player(dio, videoId, _Client.visionOS, visitorData),
      _player(dio, videoId, _Client.android, visitorData),
    ]);
    var vision = results[0];
    final android = results[1];
    if (!_hasUsableFormat(vision)) {
      vision = await _player(dio, videoId, _Client.ios, visitorData);
    }
    final title = _titleOf(vision) != 'YouTube video'
        ? _titleOf(vision)
        : _titleOf(android) != 'YouTube video'
            ? _titleOf(android)
            : 'YouTube video';

    final out = <YoutubeCandidate>[];
    final seenUrls = <String>{};
    void add(
      String quality,
      String ext,
      String url,
      int size,
    ) {
      if (seenUrls.add(url)) {
        out.add(YoutubeCandidate(title, quality, ext, url, size));
      }
    }

    // Muxed single-file streams (ANDROID) first: one file, audio
    // included — the most useful candidate.
    final androidStreaming = android['streamingData'] as Map? ?? {};
    for (final raw in (androidStreaming['formats'] as List?) ?? const []) {
      final f = raw as Map;
      final u = f['url']?.toString();
      if (u == null || u.isEmpty) continue;
      final label = _resolutionLabel(f['qualityLabel']?.toString());
      add(
        '${label ?? 'Video'} (video+audio)',
        _containerOf(f['mimeType']?.toString() ?? ''),
        u,
        _sizeOf(f),
      );
    }

    // Adaptive formats (VISIONOS, IOS fallback): video-only
    // (H.264 first, one row per resolution) + best audio.
    final streaming = vision['streamingData'] as Map? ?? {};
    final adaptive = (streaming['adaptiveFormats'] as List?) ?? const [];
    final formats = (streaming['formats'] as List?) ?? const [];
    final videos = <String, Map>{};
    for (final raw in [...formats, ...adaptive]) {
      final f = raw as Map;
      final mime = (f['mimeType'] ?? '').toString();
      if (!mime.startsWith('video/')) continue;
      if (f['url'] == null) continue; // signatureCipher: no decipherer
      final label = _resolutionLabel(f['qualityLabel']?.toString());
      if (label == null) continue;
      final prev = videos[label];
      if (prev == null || _videoRank(f) > _videoRank(prev)) {
        videos[label] = f;
      }
    }
    final sortedVideos = videos.entries.toList()
      ..sort((a, b) => _heightOf(b.key).compareTo(_heightOf(a.key)));
    for (final e in sortedVideos) {
      final f = e.value;
      add(
        '${e.key} (video saja)',
        _containerOf(f['mimeType']?.toString() ?? ''),
        f['url'].toString(),
        _sizeOf(f),
      );
    }

    Map? bestAudio;
    for (final raw in adaptive) {
      final f = raw as Map;
      final mime = (f['mimeType'] ?? '').toString();
      if (!mime.startsWith('audio/')) continue;
      if (f['url'] == null) continue;
      if (bestAudio == null || _audioRank(f) > _audioRank(bestAudio)) {
        bestAudio = f;
      }
    }
    if (bestAudio != null) {
      final kbps = ((bestAudio['bitrate'] as num?)?.toInt() ?? 0) ~/ 1000;
      add(
        'Audio saja ($kbps kbps)',
        _containerOf(bestAudio['mimeType']?.toString() ?? ''),
        bestAudio['url'].toString(),
        _sizeOf(bestAudio),
      );
    }

    if (out.isEmpty) {
      dlog('[youtube] TIDAK ADA kandidat — throw');
      throw Exception(
        'Video YouTube tidak bisa dibuka (video tidak tersedia, privat, '
        'atau YouTube menolak permintaan ini). Coba lagi nanti.',
      );
    }
    dlog('[youtube] ${out.length} kandidat, judul: $title');
    return out;
  }

  /// InnerTube player response for one video, as the given client.
  /// Returns the decoded JSON map (empty on failure — the caller
  /// falls back or reports "tidak bisa dibuka").
  Future<Map<String, dynamic>> _player(
    Dio dio,
    String videoId,
    _Client client,
    String? visitorData,
  ) async {
    try {
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (visitorData != null) 'X-Goog-Visitor-Id': visitorData,
      };
      final query = <String, String>{'prettyPrint': 'false'};
      final Map<String, dynamic> body;
      switch (client) {
        case _Client.visionOS:
          query['key'] = _apiKey;
          headers['Accept'] =
              'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8';
          headers['User-Agent'] = _safariUa;
          headers['Accept-Language'] = 'en;q=0.9';
          headers['Origin'] = 'https://www.youtube.com/';
          headers['Referer'] = 'https://www.youtube.com/';
          headers['X-Origin'] = 'https://www.youtube.com';
          headers['X-Youtube-Client-Name'] = '101';
          headers['X-Youtube-Client-Version'] = '1.02';
          body = {
            'contentCheckOk': true,
            'context': {
              'client': {
                'clientName': 'VISIONOS',
                'clientVersion': '1.02',
                'deviceMake': 'Apple',
                'deviceModel': 'RealityDevice17,1',
                'hl': 'en',
                'osName': 'visionOS',
                'osVersion': '26.5.23O471',
                'timeZone': 'UTC',
                'userAgent': _safariUa,
                'utcOffsetMinutes': 0,
              },
            },
            'playbackContext': {
              'contentPlaybackContext': {
                'html5Preference': 'HTML5_PREF_WANTS',
              },
            },
            'racyCheckOk': true,
            'videoId': videoId,
          };
        case _Client.android:
          headers['User-Agent'] = _androidUa;
          headers['X-Youtube-Client-Name'] = '3';
          headers['X-Youtube-Client-Version'] = '20.10.38';
          body = {
            'context': {
              'client': {
                'clientName': 'ANDROID',
                'clientVersion': '20.10.38',
                'androidSdkVersion': 30,
                'userAgent': _androidUa,
                'hl': 'en',
                'timeZone': 'UTC',
                'utcOffsetMinutes': 0,
                'osName': 'Android',
                'osVersion': '11',
              },
            },
            'racyCheckOk': true,
            'contentCheckOk': true,
            'videoId': videoId,
          };
        case _Client.ios:
          query['key'] = _apiKey;
          headers['User-Agent'] = _iosUa;
          headers['X-Youtube-Client-Name'] = '3';
          headers['X-Youtube-Client-Version'] = '20.10.4';
          body = {
            'contentCheckOk': true,
            'context': {
              'client': {
                'clientName': 'IOS',
                'clientVersion': '20.10.4',
                'deviceMake': 'Apple',
                'deviceModel': 'iPhone16,2',
                'userAgent': _iosUa,
                'hl': 'en',
                'platform': 'MOBILE',
                'osName': 'IOS',
                'osVersion': '18.1.0.22B83',
                'timeZone': 'UTC',
                'gl': 'US',
                'utcOffsetMinutes': 0,
              },
            },
            'playbackContext': {
              'contentPlaybackContext': {
                'html5Preference': 'HTML5_PREF_WANTS',
              },
            },
            'racyCheckOk': true,
            'videoId': videoId,
          };
      }
      final started = DateTime.now();
      final resp = await dio.post(
        'https://$_playerHost/youtubei/v1/player',
        queryParameters: query,
        data: jsonEncode(body),
        options: Options(headers: headers),
      );
      final ms = DateTime.now().difference(started).inMilliseconds;
      if (resp.statusCode != 200) {
        dlog('[youtube] ${client.name} POST HTTP ${resp.statusCode} (${ms}ms)');
        return {};
      }
      final data = resp.data;
      if (data is Map<String, dynamic>) {
        dlog(
          '[youtube] ${client.name} POST 200 (${ms}ms), format: '
          '${_hasUsableFormat(data) ? 'ada' : 'kosong'}',
        );
        return data;
      }
      if (data is Map) {
        final m = Map<String, dynamic>.from(data);
        dlog(
          '[youtube] ${client.name} POST 200 (${ms}ms), format: '
          '${_hasUsableFormat(m) ? 'ada' : 'kosong'}',
        );
        return m;
      }
      dlog('[youtube] ${client.name} POST 200 (${ms}ms), isi bukan JSON');
      return {};
    } catch (e) {
      dlog('[youtube] ${client.name} POST gagal: ${netErr(e)}');
      return {};
    }
  }

  /// The `visitorData` the watch page assigned to this session.
  /// Missing is tolerated — the player request still goes out.
  Future<String?> _visitorData(String videoId, Dio dio) async {
    try {
      final resp = await dio.get(
        'https://$_playerHost/watch',
        queryParameters: {'v': videoId},
        options: Options(
          responseType: ResponseType.plain,
          headers: {'User-Agent': _safariUa},
          validateStatus: (_) => true,
        ),
      );
      final body = resp.data?.toString() ?? '';
      final m = RegExp('"visitorData":"([^"]+)"').firstMatch(body);
      final v = m?.group(1);
      return (v == null || v.isEmpty) ? null : v;
    } catch (e) {
      // Dulu gagalnya diam-diam (return null tanpa jejak); sekarang
      // dicatat supaya ketahuan kalau watch page pun tidak terjangkau.
      dlog('[youtube] visitorData gagal: ${netErr(e)}');
      return null;
    }
  }

  bool _hasUsableFormat(Map<String, dynamic> player) {
    final streaming = player['streamingData'] as Map?;
    if (streaming == null) return false;
    bool hasUrl(List? list) =>
        (list ?? const []).any((f) => (f as Map)['url'] != null);
    return hasUrl(streaming['formats'] as List?) ||
        hasUrl(streaming['adaptiveFormats'] as List?);
  }

  String _titleOf(Map<String, dynamic> player) {
    final details = player['videoDetails'] as Map?;
    final title = details?['title']?.toString().trim() ?? '';
    return title.isEmpty ? 'YouTube video' : title;
  }

  String? _videoId(String url) {
    Uri? uri;
    try {
      uri = Uri.parse(url);
    } catch (_) {
      return null;
    }
    final host = uri.host.toLowerCase();
    if (host == 'youtu.be') {
      final id = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
      return id.isEmpty ? null : id;
    }
    if (!host.endsWith('youtube.com') &&
        !host.endsWith('youtube-nocookie.com')) {
      return null;
    }
    for (final prefix in ['shorts', 'embed', 'live']) {
      if (uri.pathSegments.isNotEmpty &&
          uri.pathSegments.first == prefix &&
          uri.pathSegments.length >= 2) {
        return uri.pathSegments[1];
      }
    }
    return uri.queryParameters['v'];
  }

  String? _resolutionLabel(String? qualityLabel) {
    if (qualityLabel == null) return null;
    final m = RegExp(r'(\d+p)').firstMatch(qualityLabel);
    return m?.group(1);
  }

  int _heightOf(String label) => int.tryParse(label.replaceAll('p', '')) ?? 0;

  /// Prefer mp4/H.264, then higher bitrate (same rule as MJR
  /// Browser: only H.264 rows are offered on iPhone, VP9/AV1
  /// files will not play in AVFoundation).
  int _videoRank(Map f) {
    final mime = (f['mimeType'] ?? '').toString();
    var rank = (f['bitrate'] as num?)?.toInt() ?? 0;
    if (mime.contains('avc1')) rank += 100000000;
    if (mime.startsWith('video/mp4')) rank += 10000000;
    return rank;
  }

  /// Prefer AAC (plays everywhere), then higher bitrate.
  int _audioRank(Map f) {
    final mime = (f['mimeType'] ?? '').toString();
    var rank = (f['bitrate'] as num?)?.toInt() ?? 0;
    if (mime.contains('mp4a')) rank += 100000000;
    return rank;
  }

  String _containerOf(String mimeType) {
    final type = mimeType.split(';').first.trim();
    final parts = type.split('/');
    if (parts.length == 2 && parts[1].isNotEmpty) return parts[1];
    return 'mp4';
  }

  int _sizeOf(Map f) =>
      int.tryParse((f['contentLength'] ?? '').toString()) ?? 0;
}

enum _Client { visionOS, android, ios }
