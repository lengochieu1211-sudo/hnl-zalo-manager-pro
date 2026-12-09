# HNL Zalo Manager Pro RC0.8 — MASTER REPORT

## Source of truth
Input: RC0.7 FULL SOURCE ZIP; GitHub HEAD unavailable, no repository created/verified. Work performed only on a local copy. Version 0.8.0+8.

## Minimal patch
- Fix filename sanitization regex for restored filenames.
- Prevent a file picker returning after logout/account switch from starting an upload.
- Refresh the Drive catalog before upload so deduplication considers uploads from other devices.
- Guard restore error/finally updates against stale account sessions.
- Drain a downloaded media stream when the session has already changed.

## Validation
- Python source invariants: PASS (8/8), *static checks only*, not Dart compilation.
- ZIP integrity and SHA256: see handoff.
- Flutter analyze/test/build: NOT RUN (Flutter SDK unavailable).
- Google Drive OAuth integration: NOT TESTED.
- Android/iOS runtime: NOT TESTED.
- GitHub CI: NOT RUN.

## Blocking issues
- Native Android/iOS platform project and OAuth client configuration are missing.
- Encryption at rest before upload is NOT implemented. Do not use for sensitive Zalo data.
- Android APK and iOS IPA have NOT been produced.
- No automatic access to Zalo private chat content, no automatic personal message sending.
- No verified real-device backup/restore or multi-device regression.

## Next steps
1. Initialize platform scaffolding with Flutter SDK and configure package/bundle IDs.
2. Configure Google Cloud OAuth Android SHA-1 and iOS URL schemes; keep secrets out of Public GitHub.
3. Run flutter pub get, flutter analyze, flutter test and build debug APK.
4. Test Drive upload, deduplication, restoration, sign-out during transfer, and lost connectivity.
5. Add authenticated encryption, background scheduling and restore UI before a production release.
