# Security

## Reporting a vulnerability

If you find a security problem in FinalLink, please report it privately instead of opening a public issue:

- Open a [security advisory](https://github.com/bangmujer/finallink/security/advisories/new) on this repository, or
- Open an issue at <https://github.com/bangmujer/finallink/issues> describing the problem **without** including any credential, cookie, or token.

The maintainer will assess the report and fix confirmed issues in a release. There is no bounty program.

## What to never include in a report

- Your Terabox `ndus` cookie or any other login credential.
- Download URLs that expose private files.
- API keys or tokens of any kind.

## Scope notes

- FinalLink has no account, no server, and no sync: the attack surface is the app on your device, the links you paste, and the third-party services it contacts (Terabox, MEGA, YouTube, the Cobalt instance you configured, and the cloud hosts).
- The Terabox `ndus` cookie is a live login credential for your Terabox account. Treat it like a password: keep it in the app's Settings field only, and rotate it if you believe it leaked.
- The app downloads and writes files from URLs you paste. Only paste links from sources you trust.
