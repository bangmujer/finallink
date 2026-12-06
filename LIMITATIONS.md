# Limitations

Honest limits of FinalLink 1.3.0. Nothing here is a bug report — these are boundaries of the services, the platforms, or the approach.

## Accounts and logins

- **Terabox needs your own login.** Share links cannot be listed anonymously — Terabox blocks that. You must paste your own `ndus` cookie in Settings. If the cookie expires, Terabox refuses the file list until you paste a fresh one.
- **No accounts in the app.** There is no FinalLink account, no sync, and no cloud history. Everything lives on the device.

## iOS

- The IPA is **unsigned** (`flutter build ipa --release --no-codesign`). It is not on the App Store and cannot be installed directly — sideload it with a tool of your choice (AltStore, Sideloadly, TrollStore, …). Sideloaded apps may need re-signing after the usual 7-day (free account) period.

## Downloads

- **MEGA is single-connection only.** The cipher state depends on the byte offset, so the file cannot be split into parallel segments.
- **Multi-connection needs Range support.** If the server does not send `Accept-Ranges`, or the file is under 2 MB, the download uses one connection.
- **Speed depends on the server.** Parallel segments help only when the server serves each range at full speed; some hosts throttle per connection or per IP.
- **No background downloads on desktop.** The foreground service exists on Android and iOS only. On macOS, Windows, and Linux, downloads pause if the app is closed.

## Resolving

- **Some shorteners cannot be resolved.** Short links that hide behind JavaScript challenges, CAPTCHAs, or human verification cannot be followed by plain HTTP hops. The resolver follows up to 12 redirect hops; anything beyond that, or anything that needs a browser, stops with an error.
- **Social links depend on Cobalt.** Facebook, Instagram, Threads, X, and TikTok are resolved through the Cobalt instance you configured (default `rue-cobalt.xenon.zone`). If Cobalt or the source platform changes its responses, those links can fail until Cobalt catches up. A self-hosted Cobalt instance can be entered in Settings.
- **YouTube formats depend on YouTube's InnerTube responses.** Available qualities are whatever YouTube serves to the VISIONOS, ANDROID, and IOS clients used by the extractor. DRM-protected content is not supported anywhere in the app.
- **Cloud links depend on the host.** Google Drive large-file confirm tokens, MediaFire page layouts, and GoFile/PixelDrain APIs can change without notice; a host change can break that resolver until it is updated.

## Platforms

- **Web is not a supported target.** The repo contains a `web/` folder from `flutter create`, but CI does not build it and it is not tested.
- **Linux uses a hand-built theme** (Ubuntu orange + Adwaita grey) instead of the `yaru`/`adwaita` packages — those depend on the `material_ui` fork whose `ThemeData` is incompatible with Flutter's `MaterialApp`.
