import 'dart:async';

import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class YoutubeCandidate {
  YoutubeCandidate(this.title, this.quality, this.ext, this.url, this.size);
  final String title;
  final String quality;
  final String ext;
  final String url;
  final int size;
}

/// Video + audio streams for a video link, via the public player data.
///
/// Timeouts are essential here: without them a stalled request hangs
/// the search button forever (no result, no error). YouTube also
/// bot-gates some networks, so a failure is reported in plain words
/// instead of the raw library exception.
class YoutubeClient {
  Future<List<YoutubeCandidate>> candidates(String url) async {
    final yt = YoutubeExplode();
    try {
      final video = await yt.videos
          .get(url)
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () => throw TimeoutException(
              'YouTube tidak merespons dalam 30 detik.',
            ),
          );
      final manifest = await yt.videos.streamsClient
          .getManifest(url)
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () => throw TimeoutException(
              'YouTube tidak merespons dalam 30 detik.',
            ),
          );
      final out = <YoutubeCandidate>[];
      final muxed = List.of(manifest.muxed)
        ..sort((a, b) => b.videoQuality.index - a.videoQuality.index);
      for (final s in muxed) {
        out.add(
          YoutubeCandidate(
            video.title,
            '${s.qualityLabel} (video+audio)',
            s.container.name,
            s.url.toString(),
            s.size.totalBytes,
          ),
        );
      }
      final audio = List.of(manifest.audioOnly)
        ..sort((a, b) => b.bitrate.compareTo(a.bitrate));
      if (audio.isNotEmpty) {
        final a = audio.first;
        out.add(
          YoutubeCandidate(
            video.title,
            'Audio saja (${a.bitrate.kiloBitsPerSecond.round()} kbps)',
            a.container.name,
            a.url.toString(),
            a.size.totalBytes,
          ),
        );
      }
      if (out.isEmpty) {
        throw Exception('Tidak ada stream yang bisa diunduh.');
      }
      return out;
    } on VideoUnavailableException {
      throw Exception(
        'Video YouTube tidak bisa dibuka (video tidak tersedia, privat, '
        'atau YouTube menolak permintaan ini). Coba lagi nanti.',
      );
    } finally {
      yt.close();
    }
  }
}
