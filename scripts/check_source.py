from pathlib import Path
import sys
base=Path(__file__).resolve().parents[1]
source=(base/'lib/main.dart').read_text()
checks={
 'drive limited scope': 'drive.DriveApi.driveFileScope' in source,
 'stream upload': 'drive.Media(source.openRead(), size)' in source,
 'hash verification restore': "digest.toString() != record['sha256']" in source,
 'partial restore cleanup': 'await temporaryFile.delete()' in source,
 'no complete file before verification': 'SHA-256 verification failed' in source and 'await temporaryFile.rename(' in source,
 'export verified files via system share sheet': 'Share.shareXFiles([XFile(exported.path)]' in source,
 'refresh Google token headers per request': 'await googleAccount.authHeaders' in source,
 'drive reindex before backup': 'await syncDriveIndex(expectedSession: requestedSession);' in source,
 'session checked after picker': 'requestedSession != session' in source,
 'picker locked before opening': source.index('setState(() => busy = true);', source.index('Future<void> pickAndBackup')) < source.index('FilePicker.platform.pickFiles', source.index('Future<void> pickAndBackup')),
 'remote MD5 checksum compared': 'created.md5Checksum' in source and 'localMd5' in source,
 'inaccessible paths explicitly reported': 'inaccessible++' in source and 'không thể truy cập' in source,
 'Android app Auto Backup disabled': "app.set('{' + ns + '}allowBackup', 'false')" in (base/'scripts/prepare_android.py').read_text(),
 'no Zalo private database access': 'content://com.zing.zalo' not in source,
 'RC0.9 version preserved': 'version: 0.9.0+9' in (base/'pubspec.yaml').read_text(),
 'phone UI scrollable': 'body: SafeArea(child: ListView' in source,
 'bounded group metadata': 'final backupGroup' in source,
 'confidentiality warning displayed': 'chưa được mã hóa đầu cuối' in source,
 'self-contained analyzer config': (base/'analysis_options.yaml').exists(),
 'exclude credentials from git': (base/'.gitignore').exists() and 'key.properties' in (base/'.gitignore').read_text(),
 'UTF-8-safe restored filename': 'utf8.encode(cleaned).length <= maxBytes' in source and 'name.runes' in source,
 'warn on duplicate across groups': 'otherGroupDuplicates' in source and 'chưa được gán sang nhóm mới' in source,
 'indexed storage totals': 'Dung lượng dữ liệu HNL đã lập chỉ mục' in source,
}
for name,ok in checks.items(): print(('PASS' if ok else 'FAIL')+' '+name)
sys.exit(0 if all(checks.values()) else 1)
