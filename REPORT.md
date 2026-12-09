# MASTER REPORT — HNL Zalo RC0.9 APK Gate Patch

**Source input:** HNL-Zalo-Manager-Pro-RC0.9-FULL-SOURCE.zip (mounted). No Git exact HEAD.

**Changes:**
- Fix static type risk in substring clamp length; preserve file extensions when sanitizing long names.
- Clear current account UI immediately on logout, even if provider signOut fails.
- Show canceled login status and check uploaded size when Drive reports a size.
- Cleanup temporary file when verified rename fails.
- Add Android scaffold prep (INTERNET permission, label), Windows build script and executable GitHub Actions debug APK CI.
- Add offline test for idempotent Android manifest patch and filename tests.

**Limits:**
- Builds, lint and Dart tests not run here: no Flutter/Android SDK and external SDK DNS access blocked.
- OAuth not configured; Drive permissions, Android debug signing fingerprint and actual backup not verified.
- No GitHub push, no Drive upload, no APK or iOS IPA. NOT CERTIFIED.
- Current Drive backups are NOT encrypted end-to-end. Do not use with sensitive content.
