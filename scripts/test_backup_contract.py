#!/usr/bin/env python3
"""Static contract gates only. Not a substitute for Dart/Flutter runtime tests."""
from pathlib import Path
r=Path(__file__).resolve().parents[1]
s=(r/'lib/main.dart').read_text()
y=(r/'.github/workflows/flutter-ci.yml').read_text()
start=s.index('final metadata = drive.File()')
upload=s.index('final created = await driveApi.files.create(',start)
checks={
  'pending before upload': start < s.index("..description = 'HNL_PENDING|$catalogEntry'",start) < upload,
  'remote MD5 verified before commit': upload < s.index('created.md5Checksum',upload) < s.index('driveApi.files.update(',upload),
  'sha rechecked before commit': upload < s.index('afterUploadSha',upload) < s.index('driveApi.files.update(',upload),
  'catalog only after integrity checks': s.index('driveApi.files.update(',upload) < s.index('records.add({',upload),
  'active session checked on commit': 'requestedSession != session' in s[s.index('final committed =',upload):s.index('records.add({',upload)],
  'scope drive.file only': 'drive.DriveApi.driveFileScope' in s and 'drive.DriveApi.driveScope' not in s,
  'OAuth compile variable': "String.fromEnvironment('HNL_GOOGLE_WEB_CLIENT_ID')" in s,
  'OAuth explicit missing warning': 'Chưa cấu hình Google OAuth' in s,
  'pending kept out of valid catalog': "description.startsWith('HNL_PENDING|')" in s and 'pendingUploads = pendingFound' in s,
  'CI emits signing fingerprint': 'DEBUG-SIGNING-FINGERPRINTS.txt' in y,
  'CI does not publish secrets': 'client_secret' not in y and 'SERVICE_ACCOUNT' not in y,
}
for name,ok in checks.items(): print(('PASS' if ok else 'FAIL')+' '+name)
raise SystemExit(0 if all(checks.values()) else 1)
