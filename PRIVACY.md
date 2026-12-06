# Privacy & Security

## What FinalLink does not do

- **No account.** There is no sign-up, no login, and no FinalLink server.
- **No analytics, no tracking.** The app contains no analytics SDK and sends no usage data anywhere. (The dependency list in `pubspec.yaml` has no analytics, crash-reporting, or advertising package.)
- **No ads.**

## What is stored on the device

Everything below stays in the app's local storage and never leaves the device except where stated:

| Item | Where | Sent to |
|---|---|---|
| Terabox `ndus` cookie | SharedPreferences (`terabox_ndus`) | Terabox only, as the `ndus` cookie, when listing/downloading Terabox shares |
| Cobalt instance address | SharedPreferences (`cobalt_instance`) | Nowhere — it is the address the app contacts for social links |
| Download connections setting | SharedPreferences (`connections`) | Nowhere |
| Download history | `finallink_history.json` in the app documents directory | Nowhere |
| Downloaded files | The FinalLink folder on the device | Nowhere |

The Terabox cookie is a login credential for your Terabox account. Anyone with it can act as your Terabox session until it expires — keep it private, and do not paste it anywhere except the Settings field in this app.

## What leaves the device

- **Pasted URLs** are sent to the service that hosts them (Terabox, MEGA, YouTube, Dropbox, Google Drive, …) and, for social links, to the **Cobalt instance you configured** (default `rue-cobalt.xenon.zone`, a third-party service not run by this project). Cobalt sees the URL you paste and returns the direct media links.
- **Downloads** come directly from the hosting service (or its CDN) to the device. FinalLink adds no proxy in between.
- Nothing else is uploaded. The app makes no requests on its own — every request starts with a link you paste or a download you start.

## Permissions

- **Storage / files** — to write downloads and history.
- **Network** — to resolve links and download.
- **Notifications (Android/iOS)** — the foreground-service progress notification while a download runs. No other notification is sent.

## If something is wrong

If you believe a download or a link resolution leaks something it should not, open an issue at <https://github.com/bangmujer/finallink/issues> with the steps to reproduce (never include your `ndus` cookie or any other credential in an issue). See [SECURITY.md](SECURITY.md) for security reports.
