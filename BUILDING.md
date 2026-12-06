# Building FinalLink

## Prerequisites

- **Flutter 3.47.7, channel stable** — the exact version CI uses (pinned in `.github/workflows/build.yml`). Other Flutter versions may work but are untested.
- **Dart 3.13.5** (comes with that Flutter).
- Per target, the platform SDK:
  - Android: Android SDK (API 35/36) + JDK 17.
  - iOS / macOS: Xcode on a Mac.
  - Windows: Visual Studio with the C++ desktop workload, on Windows.
  - Linux: ninja + the GTK 3 development libraries. On Debian/Ubuntu, CI installs `clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev libstdc++-12-dev`.

## Build from source

```sh
git clone https://github.com/bangmujer/finallink.git
cd finallink
flutter pub get

flutter build apk --release                 # Android
flutter build ipa --release --no-codesign   # iOS, unsigned — sideload it afterwards
flutter build macos --release               # macOS
flutter build windows --release             # Windows
flutter build linux --release               # Linux
```

Output locations (standard Flutter layout):

- Android APK: `build/app/outputs/flutter-apk/app-release.apk`
- iOS IPA: `build/ios/ipa/*.ipa` (built from the archive at `build/ios/archive/Runner.xcarchive`)
- macOS app: `build/macos/Build/Products/Release/FinalLink.app` (on disk the bundle is lowercase `finallink.app`)
- Windows: `build/windows/x64/runner/Release/` (the release installer is built from it with Inno Setup, see below)
- Linux: `build/linux/x64/release/bundle/`

Check the build first:

```sh
flutter analyze --no-fatal-infos   # info-level lints are non-fatal; plain `flutter analyze` exits 1 on them in Flutter 3.47.7
flutter test
```

## How CI builds and releases

Workflow `.github/workflows/build.yml` — **"FinalLink all platforms v1.3.0"**. It runs on every push to `main` and on manual dispatch (`workflow_dispatch`). A concurrency group (`finallink-main`, `cancel-in-progress: true`) cancels an older run when a newer push lands.

Jobs (8):

| Job | Runner | Produces |
|---|---|---|
| `build-apk` | ubuntu-latest | `FinalLink.apk` |
| `build-ipa` | macos-15 | `FinalLink.ipa` (unsigned, packed from the `.xcarchive`) |
| `build-macos-arm64` | macos-15 | arm64 `.app`, zipped with `ditto` (keeps symlinks) |
| `build-macos-intel` | macos-15-intel | Intel `.app`, zipped with `ditto` |
| `build-macos-universal` | macos-15 | `FinalLink-macos.dmg` (Universal) |
| `build-windows` | windows-latest | `FinalLink-Windows-Setup.exe` (Inno Setup, `windows/installer.iss`) |
| `build-linux` | ubuntu-latest | `FinalLink-linux.deb` |
| `publish` | ubuntu-latest | releases `v<version>` + `latest` |

The **build-windows** job injects the installer version from `pubspec.yaml` into `windows/installer.iss` before running `iscc` — the literal in the script is only the fallback for local builds.

The **macOS Universal DMG** merges the arm64 and Intel builds: `flutter build macos --release` already produces a universal binary, so the merge step checks each binary with `lipo -info` first and only runs `lipo -create` when the two inputs are still single-architecture and different. The three merged binaries are the main executable, `App.framework/App`, and `FlutterMacOS.framework/FlutterMacOS`. The bundle is packed into the DMG with `hdiutil`.

The **publish** job reads the version from `pubspec.yaml` and creates two releases with the same five files: a versioned tag (`v<version>`, currently `v1.3.0`) and the rolling `latest` tag. A version containing a hyphen (e.g. `1.3.0-beta.1`) is published as a pre-release automatically. After the upload, the **Format release notes** step rebuilds both release bodies from a standard template (`.github/scripts/make-release-body.sh`): summary, What's New / Improvements / Bug Fixes from this changelog, Downloads (only assets actually attached), Compatibility, Installation Notes, and a Full Changelog compare link against the previous version tag. Pull-request notes, when there are any, are categorized by `.github/release.yml`. The step is idempotent — every run re-applies the same body, so re-runs converge instead of leaving stale text. The softprops-generated notes remain as a fallback if the format step ever fails.

## Project layout

See [FEATURES.md](FEATURES.md#project-layout) for the `lib/` layout. To fix one service, touch only its folder under `lib/src/platforms/`.
