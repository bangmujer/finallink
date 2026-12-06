# Contributing

FinalLink is maintained by Bang Mujer as part of MJR LABS. Contributions are welcome — bug reports first, code second.

## Reporting issues

- Check [existing issues](https://github.com/bangmujer/finallink/issues) for duplicates.
- Include: the link (or its type) that failed, the platform and app version, and what you expected. Never include your Terabox `ndus` cookie or any other credential.
- For security problems, see [SECURITY.md](SECURITY.md) instead of opening a public issue.

## Code

- One folder per service under `lib/src/platforms/` — to fix a service, touch only its folder. See [FEATURES.md](FEATURES.md#project-layout).
- New UI must use the `A*` adaptive widgets in `lib/src/ui/` so all five platforms stay consistent.
- Before opening a pull request, run:
  - `flutter analyze --no-fatal-infos`
  - `flutter test`
- Build with Flutter 3.47.7 (stable), the version CI uses. See [BUILDING.md](BUILDING.md).
