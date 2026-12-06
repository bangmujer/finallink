# youtube/

YouTube: ambil stream video (muxed video+audio, video-only, audio saja)
pakai panggilan InnerTube `player` mentah (Dio) — tanpa pustaka
ekstraksi. Pendekatan ini di-port dari MJR Browser
(`YouTubeExtraction.swift`), yang sudah terbukti di HP:

- **VISIONOS** (client id 101, `visitorData` dari watch page
  sebagai `X-Goog-Visitor-Id`): format adaptif — video-only
  sampai 2160p + audio. URL-nya disajikan Google Video utuh
  (tanpa PO token, tanpa parameter `n`) — teruji: ranged request
  di byte 0 dan 2.000.000 sama-sama HTTP 206.
- **ANDROID** (client 20.10.38): stream muxed satu file
  (360p video+audio). URL-nya juga teruji range penuh.
- **IOS**: fallback kalau VISIONOS tidak memberi format
  (mis. video "made for kids").

Kalau YouTube mengubah format player-nya, yang perlu diperbaiki
hanya `youtube_client.dart` di folder ini.
