# PowerShell in project root (Windows 11 + Flutter SDK + Android SDK installed).
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Flutter SDK is not installed or not on PATH.' }
if (-not (Get-Command python -ErrorAction SilentlyContinue)) { throw 'Python is not installed or not on PATH.' }
flutter doctor -v
if ($LASTEXITCODE -ne 0) { Write-Warning 'Flutter doctor reported issues. Android toolchain must be ready.' }
flutter create --platforms=android --org=vn.hnl --project-name=hnl_zalo_manager .
if ($LASTEXITCODE -ne 0) { throw 'flutter create failed' }
python scripts/prepare_android.py
if ($LASTEXITCODE -ne 0) { throw 'manifest configuration failed' }
python scripts/prepare_zalo_share.py
if ($LASTEXITCODE -ne 0) { throw 'Android share receiver configuration failed' }
python scripts/test_zalo_share.py
if ($LASTEXITCODE -ne 0) { throw 'Android share receiver test failed' }
python scripts/check_source.py
if ($LASTEXITCODE -ne 0) { throw 'source invariant checks failed' }
python scripts/test_prepare_android.py
if ($LASTEXITCODE -ne 0) { throw 'Android manifest patch test failed' }
python scripts/test_backup_contract.py
if ($LASTEXITCODE -ne 0) { throw 'backup commit / OAuth contract failed' }
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }
flutter analyze
if ($LASTEXITCODE -ne 0) { throw 'flutter analyze failed' }
flutter test
if ($LASTEXITCODE -ne 0) { throw 'flutter test failed' }
if ($env:HNL_GOOGLE_WEB_CLIENT_ID) {
    flutter build apk --debug --dart-define="HNL_GOOGLE_WEB_CLIENT_ID=$env:HNL_GOOGLE_WEB_CLIENT_ID"
} else {
    Write-Warning 'Web Client ID missing: APK UI only, Drive sign-in will stay disabled.'
    flutter build apk --debug
}
if ($LASTEXITCODE -ne 0) { throw 'flutter build apk failed' }
$apk = 'build/app/outputs/flutter-apk/app-debug.apk'
if (-not (Test-Path $apk)) { throw 'APK file not found' }
$hash = (Get-FileHash -Algorithm SHA256 $apk).Hash
"SHA256=$hash" | Out-File 'build/app/outputs/flutter-apk/SHA256.txt' -Encoding utf8
Write-Host "APK debug TEST: $apk"
Write-Host "SHA256: $hash"
$keyPath = Join-Path $env:USERPROFILE '.android\debug.keystore'
if (Test-Path $keyPath) {
    keytool -list -v -keystore $keyPath -alias androiddebugkey -storepass android -keypass android | Select-String 'SHA1:|SHA256:' | Out-File 'build/app/outputs/flutter-apk/DEBUG-SIGNING-FINGERPRINTS.txt' -Encoding utf8
}

Write-Warning 'Google OAuth requires an Android OAuth client with matching package and signing SHA-1. Do not publish this debug APK.'
