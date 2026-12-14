param([switch]$Create)
$ErrorActionPreference='Stop'
$dir=Join-Path $env:LOCALAPPDATA 'HNL-Zalo-Private'
$key=Join-Path $dir 'hnl-zalo-test.keystore'
$tool=(Get-Command keytool.exe -CommandType Application).Source
if (!(Test-Path -LiteralPath $key)) {
  if (!$Create) { throw 'No local TEST key. Check prior backups before using -Create.' }
  [void][IO.Directory]::CreateDirectory($dir)
  & $tool -genkeypair -keystore $key -storetype JKS -alias androiddebugkey -storepass android -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=Android Debug,O=Android,C=US'
  if ($LASTEXITCODE -ne 0) { throw 'Key generation failed' }
}
& $tool -list -v -keystore $key -alias androiddebugkey -storepass android
if ($LASTEXITCODE -ne 0) { throw 'Invalid TEST key. Do not replace it.' }
