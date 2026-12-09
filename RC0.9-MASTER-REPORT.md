# HNL Zalo Manager Pro RC0.9 – MASTER REPORT

## Source and scope
- Baseline: user conversation attachment RC0.8 FULL SOURCE ZIP, not a Git commit. No verified exact HEAD.
- Changed: lib/main.dart, pubspec.yaml, test/safe_file_name_test.dart, .github/workflows/flutter-ci.yml.
- Minimal hardening: sanitize cloud-sourced filenames, write restore into `.part` until SHA-256 verified, resync after ambiguous upload failure, add tests and least-privilege CI.
- Google Drive remains the only cloud data store. No Zalo internal data access.

## Verification
- Python ZIP integrity and source static checks only; no Flutter SDK, no Android build, no OAuth test.
- GitHub push / Drive backup: NOT DONE. No Android/iOS runtime Golden.
- WARNING: Drive uploads are not end-to-end encrypted. Do not use for sensitive Zalo data.
- WARNING: Google OAuth client configuration, platform project scaffolding, and runtime tests are outstanding.
- WARNING: Concurrent uploads from two devices may still duplicate the same file; full transaction coordination not implemented.

## Next actions
1. Establish repo exact HEAD and compare with this source.
2. Generate and commit native Android/iOS scaffolding; choose application ID and Google OAuth SHA fingerprints.
3. Run CI, fix analyzer/test/build failures, validate Android Google login on device.
4. Test offline, concurrent upload, Drive quota errors, file corruption, account switching, and restore on second device.
5. Implement authenticated encryption before sensitive data, then Runtime Golden and Drive handoff.
