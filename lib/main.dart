import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

String safeFileName(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f\x7f]'), '_').replaceAll(RegExp(r'^\.+$'), '_').trim();
  if (cleaned.isEmpty) return 'unnamed_file';
  // Android/Linux file systems limit a path segment in UTF-8 bytes, not Dart
  // UTF-16 code units. A 160-character Vietnamese/emoji name could overflow.
  // Leave room for the restore timestamp and temporary ".part" suffix.
  const maxBytes = 160;
  if (utf8.encode(cleaned).length <= maxBytes) return cleaned;
  final dot = cleaned.lastIndexOf('.');
  final suffix = dot > 0 && cleaned.length - dot <= 24 ? cleaned.substring(dot) : '';
  final budget = maxBytes - utf8.encode(suffix).length;
  final name = suffix.isEmpty ? cleaned : cleaned.substring(0, dot);
  final head = StringBuffer();
  var usedBytes = 0;
  for (final codePoint in name.runes) {
    final character = String.fromCharCode(codePoint);
    final width = utf8.encode(character).length;
    if (usedBytes + width > budget) break;
    head.write(character);
    usedBytes += width;
  }
  return '${head.toString()}$suffix';
}

// Public OAuth client ID only. Android package name and SHA-1 still need to be
// registered in Google Cloud; this is NOT a secret or an API key.
const googleWebClientId = String.fromEnvironment('HNL_GOOGLE_WEB_CLIENT_ID');

void main() => runApp(const HnlApp());

class HnlApp extends StatelessWidget {
  const HnlApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'HNL Zalo Manager Pro',
    theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
    home: const HomePage(),
  );
}

class AuthClient extends http.BaseClient {
  AuthClient(this.googleAccount);
  final GoogleSignInAccount googleAccount;
  final http.Client _client = http.Client();
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    // Ask google_sign_in for current headers before each request rather than
    // reusing an access token that may expire during a long backup session.
    request.headers.addAll(await googleAccount.authHeaders);
    return _client.send(request);
  }
  @override
  void close() => _client.close();
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GoogleSignIn signIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveFileScope],
    serverClientId: googleWebClientId.isEmpty ? null : googleWebClientId,
  );
  GoogleSignInAccount? account;
  drive.DriveApi? api;
  String? folderId;
  String group = 'Chưa phân nhóm';
  String status = 'Chưa kết nối Google Drive';
  bool busy = false;
  bool connected = false;
  int session = 0;
  AuthClient? activeClient;
  List<Map<String, dynamic>> records = [];
  int pendingUploads = 0; // Not verified; never counted as valid backups.
  String filter = '';
  String? groupFilter;
  File? lastRestoredFile; // Last verified file, available to export via the system share sheet.

  static const _shareChannel = MethodChannel('hnl.zalo/share_inbox');
  List<Map<String, dynamic>> shareInbox = [];
  final selectedShareIds = <String>{};
  String inboxNotice = 'Chưa nhận dữ liệu chia sẻ.';

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      _shareChannel.setMethodCallHandler((call) async {
        if (call.method == 'changed') await refreshInbox();
      });
      refreshInbox();
    }
  }

  Future<void> refreshInbox() async {
    if (!Platform.isAndroid) return;
    try {
      final result = await _shareChannel.invokeMapMethod<String, dynamic>('list');
      final rawItems = result?['items'];
      final items = <Map<String, dynamic>>[];
      if (rawItems is List) {
        for (final raw in rawItems) {
          if (raw is Map && raw['id'] is String && raw['name'] is String &&
              raw['path'] is String && raw['size'] is int) {
            items.add(Map<String, dynamic>.from(raw));
          }
        }
      }
      if (mounted) setState(() {
        shareInbox = items;
        selectedShareIds.retainAll(items.map((item) => item['id'] as String).toSet());
        inboxNotice = result?['notice'] as String? ?? 'Hộp tiếp nhận đã cập nhật.';
      });
    } catch (_) {
      if (mounted) setState(() => inboxNotice = 'Không đọc được hộp tiếp nhận; hãy thử làm mới.');
    }
  }

  Future<void> backupShared() async {
    if (busy || !connected || account == null || selectedShareIds.isEmpty) return;
    final snapshot = shareInbox.where((item) => selectedShareIds.contains(item['id'])).toList();
    if (snapshot.isEmpty) return;
    final chosenGroup = group.trim();
    final targetEmail = account!.email;
    final requestedSession = session;
    if (chosenGroup.isEmpty || chosenGroup == 'Chưa phân nhóm' || chosenGroup.length > 120) {
      setState(() => status = 'Nhập tên nhóm Zalo (tối đa 120 ký tự) trước khi sao lưu dữ liệu chia sẻ.');
      return;
    }
    final approved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Xác nhận sao lưu dữ liệu chia sẻ'),
      content: Text('${snapshot.length} mục • Nhóm: $chosenGroup\nTài khoản: $targetEmail\n'
          'Chỉ sao lưu nội dung đã chia sẻ từ ứng dụng gửi. Tên nhóm do bạn nhập; chưa xác minh nguồn Zalo, chưa được mã hóa đầu cuối.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Hủy')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Sao lưu')),
      ],
    ));
    if (!mounted || approved != true || busy || session != requestedSession ||
        account?.email != targetEmail || group.trim() != chosenGroup) return;
    await pickAndBackup(shared: snapshot, approvedGroup: chosenGroup);
  }

  Future<void> discardShared() async {
    if (busy || selectedShareIds.isEmpty) return;
    final ids = selectedShareIds.toList();
    final approved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Bỏ bản tiếp nhận cục bộ?'),
      content: Text('Bỏ ${ids.length} mục đang tiếp nhận, kể cả mục chưa sao lưu. '
          'Không xóa nội dung gốc Zalo hay bản sao lưu trên Drive.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Hủy')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Bỏ bản tiếp nhận')),
      ],
    ));
    if (!mounted || approved != true || busy) return;
    setState(() => busy = true);
    try {
      await _shareChannel.invokeMethod<int>('discard', ids);
      await refreshInbox();
    } catch (_) {
      if (mounted) setState(() => inboxNotice = 'Không bỏ hết bản tiếp nhận; hãy làm mới.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // Never restore a global cached index before Google account verification.
  // Drive is the source of truth for the currently authenticated account.
  @override
  void dispose() {
    session++;
    if (Platform.isAndroid) _shareChannel.setMethodCallHandler(null);
    activeClient?.close();
    super.dispose();
  }
  Future<void> connect() async {
    if (busy) return;
    if (googleWebClientId.isEmpty) {
      if (mounted) setState(() => status = 'Chưa cấu hình Google OAuth. Cần Web Client ID, Android package và SHA-1 hợp lệ trước khi kết nối Drive.');
      return;
    }
    final currentSession = ++session;
    if (mounted) setState(() => busy = true);
    try {
      final user = await signIn.signIn();
      if (user == null) {
        if (mounted && currentSession == session) setState(() => status = 'Đã hủy đăng nhập Google');
        return;
      }
      if (!mounted || currentSession != session) return;
      await user.authHeaders; // Verify access before initializing Drive client.
      if (!mounted || currentSession != session) return;
      activeClient?.close();
      activeClient = AuthClient(user);
      setState(() { records = []; pendingUploads = 0; lastRestoredFile = null; connected = false; account = user; api = drive.DriveApi(activeClient!); folderId = null; });
      final newFolder = await getFolder();
      if (!mounted || currentSession != session) return;
      folderId = newFolder;
      await syncDriveIndex(expectedSession: currentSession);
      if (!mounted || currentSession != session) return;
      setState(() { connected = true; status = 'Đã kết nối: ${user.email} • ${records.length} bản sao lưu hợp lệ'; });
    } catch (_) { if (mounted && currentSession == session) { activeClient?.close(); activeClient = null; setState(() { account = null; connected = false; api = null; folderId = null; records = []; pendingUploads = 0; lastRestoredFile = null; status = 'Không kết nối được Google Drive. Hãy kiểm tra mạng và cấu hình đăng nhập.'; }); } }
    finally { if (mounted && currentSession == session) setState(() => busy = false); }
  }
  Future<String> getFolder() async {
    final result = await api!.files.list(q: "name = 'HNL_ZALO_MANAGER' and mimeType = 'application/vnd.google-apps.folder' and trashed = false", spaces: 'drive', $fields: 'files(id,name)', pageSize: 100);
    final existing = (result.files ?? []).where((f) => f.id != null).toList();
    if (existing.isNotEmpty) return existing.first.id!;
    final folder = await api!.files.create(drive.File()..name='HNL_ZALO_MANAGER'..mimeType='application/vnd.google-apps.folder', $fields:'id');
    return folder.id!;
  }
  // Rebuild the catalog from Drive so a replacement phone can see older backups.
  // The app uses drive.file scope: only app-created files are visible.
  Future<void> syncDriveIndex({int? expectedSession}) async {
    final requestedSession = expectedSession ?? session;
    final driveApi = api;
    final targetFolder = folderId;
    if (driveApi == null || targetFolder == null) return;
    final found = <Map<String, dynamic>>[];
    int pendingFound = 0;
    String? token;
    do {
      final page = await driveApi.files.list(
        q: "'$targetFolder' in parents and trashed = false",
        spaces: 'drive',
        pageSize: 1000,
        pageToken: token,
        $fields: 'nextPageToken,files(id,name,size,description,createdTime)',
      );
      for (final item in page.files ?? <drive.File>[]) {
        final description = item.description ?? '';
        if (description.startsWith('HNL_PENDING|')) { pendingFound++; continue; }
        if (!description.startsWith('HNLv1|')) continue;
        try {
          final data = jsonDecode(description.substring(6)) as Map<String, dynamic>;
          final hash = data['sha256'];
          if (item.id == null || hash is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash)) continue;
          found.add({
            'id': item.id!,
            'name': safeFileName(data['name'] is String ? data['name'] as String : (item.name ?? 'file')),
            'sha256': hash,
            'size': (int.tryParse(item.size ?? '') ?? 0).clamp(0, 1 << 62),
            'group': data['group'] is String ? (data['group'] as String).substring(0, (data['group'] as String).length > 120 ? 120 : (data['group'] as String).length) : 'Chưa phân nhóm',
            'created': item.createdTime?.toIso8601String() ?? '',
          });
        } catch (_) { /* Ignore foreign/malformed metadata. */ }
      }
      token = page.nextPageToken;
      if (requestedSession != session) return;
    } while (token != null);
    if (!mounted || requestedSession != session) return;
    setState(() { records = found; pendingUploads = pendingFound; });
  }
  Future<void> pickAndBackup({List<Map<String, dynamic>>? shared, String? approvedGroup}) async {
    if (busy || !connected || api == null || folderId == null) {
      if (mounted) setState(() => status = 'Hãy kết nối Google Drive trước');
      return;
    }
    // Lock the UI *before* opening the system picker. Otherwise two taps can
    // start two backups, and exceptions from the picker used to escape the task.
    final requestedSession = session;
    final driveApi = api!;
    final targetFolder = folderId!;
    setState(() => busy = true);
    try {
      final selected = shared == null
          ? (await FilePicker.pickFiles()).map((p) => (path: p.path, name: p.name)).toList()
          : shared.map((p) => (path: p['path'] as String?, name: p['name'] as String)).toList();
      if (selected.isEmpty || !mounted || requestedSession != session) return;
      // Another device might have uploaded since our last local sync.
      await syncDriveIndex(expectedSession: requestedSession);
      if (!mounted || requestedSession != session) return;
      int uploaded = 0, skipped = 0, inaccessible = 0, otherGroupDuplicates = 0;
      final trimmedGroup = (approvedGroup ?? group).trim();
      final backupGroup = trimmedGroup.isEmpty
          ? 'Chưa phân nhóm'
          : trimmedGroup.substring(0, trimmedGroup.length > 120 ? 120 : trimmedGroup.length);
      for (final picked in selected) {
        if (!mounted || requestedSession != session) return;
        final pickedPath = picked.path;
        if (pickedPath == null) { inaccessible++; continue; }
        final source = File(pickedPath);
        if (!await source.exists()) { inaccessible++; continue; }
        final hash = (await sha256.bind(source.openRead()).first).toString();
        final size = await source.length();
        final duplicates = records.where((r) => r['sha256'] == hash && r['size'] == size);
        if (duplicates.isNotEmpty) {
          skipped++;
          // The backup is already safe, but its original group remains
          // unchanged. Do not silently pretend the file is in this group.
          if (!duplicates.any((r) => r['group'] == backupGroup)) {
            otherGroupDuplicates++;
          }
          continue;
        }
        if (!mounted || requestedSession != session) return;
        // Drive provides an MD5 checksum for ordinary uploaded files. Compare
        // it with a locally calculated checksum to detect an incomplete or
        // changed upload; SHA-256 remains the long-term restore integrity check.
        final localMd5 = (await md5.bind(source.openRead()).first).toString();
        if (!mounted || requestedSession != session) return;
        final name = safeFileName(picked.name);
        final catalogEntry = jsonEncode({'sha256': hash, 'name': name, 'group': backupGroup});
        // TWO-PHASE COMMIT: unfinished or corrupted uploads must never enter
        // the HNLv1 catalog. After a crash they remain pending and can be
        // reviewed manually, rather than being mistaken for valid backups.
        final metadata = drive.File()
          ..name = '${hash.substring(0,12)}_$name'
          ..parents = [targetFolder]
          ..description = 'HNL_PENDING|$catalogEntry';
        final created = await driveApi.files.create(
          metadata,
          uploadMedia: drive.Media(source.openRead(), size),
          $fields: 'id,name,size,md5Checksum',
        );
        if (!mounted || requestedSession != session) return;
        if (created.id == null || created.size != size.toString() ||
            created.md5Checksum == null || created.md5Checksum!.toLowerCase() != localMd5) {
          // Never promote a corrupted or truncated upload into the catalog.
          // The source file is never deleted, including after network errors.
          throw StateError('Uploaded file integrity could not be verified');
        }
        // If the file changed between pre-flight checks, its stored SHA-256
        // would not necessarily match uploaded bytes. Do not commit it.
        final afterUploadSha = (await sha256.bind(source.openRead()).first).toString();
        if (afterUploadSha != hash || !mounted || requestedSession != session) {
          throw StateError('Source file changed or account was switched');
        }
        final committed = await driveApi.files.update(
          drive.File()..description = 'HNLv1|$catalogEntry',
          created.id!,
          $fields: 'id,description',
        );
        if (committed.id != created.id ||
            committed.description != 'HNLv1|$catalogEntry' ||
            !mounted || requestedSession != session) {
          throw StateError('Catalog commit could not be confirmed');
        }
        records.add({
          'id': created.id, 'name': name, 'sha256': hash, 'size': size,
          'group': backupGroup, 'created': DateTime.now().toIso8601String(),
        });
        uploaded++;
      }
      if (mounted && requestedSession == session) {
        final groupNote = otherGroupDuplicates == 0
            ? ''
            : ' $otherGroupDuplicates file trùng đã lưu ở nhóm khác, chưa được gán sang nhóm mới.';
        setState(() => status = inaccessible == 0
            ? 'Đã sao lưu $uploaded file, bỏ qua $skipped file trùng.$groupNote'
            : 'Đã sao lưu $uploaded file, bỏ qua $skipped file trùng; $inaccessible file không thể truy cập, chưa được sao lưu.$groupNote');
      }
    } catch (_) {
      if (mounted && requestedSession == session) {
        try { await syncDriveIndex(expectedSession: requestedSession); } catch (_) {}
        if (mounted && requestedSession == session) {
          setState(() => status = 'Sao lưu gián đoạn hoặc không xác minh được file trên Drive. Giữ nguyên file gốc; hãy đồng bộ rồi thử lại.');
        }
      }
    } finally {
      if (mounted && requestedSession == session) setState(() => busy = false);
    }
  }
  Future<void> restore(Map<String,dynamic> record) async {
    if (busy || !connected || api == null) {
      if (mounted) setState(() => status = 'Kết nối Drive trước khi khôi phục');
      return;
    }
    final requestedSession = session;
    final driveApi = api!;
    File? temporaryFile;
    setState(() => busy = true);
    try {
      final response = await driveApi.files.get(
        record['id'] as String,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;
      if (requestedSession != session) {
        await response.stream.drain<void>();
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final outputDir = Directory('${dir.path}/HNL_Restored');
      await outputDir.create(recursive: true);
      final cleanName = safeFileName(record['name'] as String);
      temporaryFile = File('${outputDir.path}/${DateTime.now().microsecondsSinceEpoch}_$cleanName.part');
      final sink = temporaryFile.openWrite();
      try {
        await sink.addStream(response.stream);
        await sink.flush();
      } finally {
        await sink.close();
      }
      if (requestedSession != session) return;
      final digest = await sha256.bind(temporaryFile.openRead()).first;
      if (requestedSession != session) return;
      if (digest.toString() != record['sha256']) {
        throw StateError('SHA-256 verification failed');
      }
      final verified = await temporaryFile.rename(
        temporaryFile.path.substring(0, temporaryFile.path.length - 5),
      );
      temporaryFile = null; // A validated file is now complete; never delete it on a share error.
      if (mounted && requestedSession == session) {
        setState(() {
          lastRestoredFile = verified;
          status = 'Khôi phục thành công và đã xác minh SHA-256. Chọn Xuất file để lưu ra ngoài ứng dụng.';
        });
      }
    } catch (_) {
      if (mounted && requestedSession == session) {
        setState(() => status = 'Khôi phục thất bại hoặc file không toàn vẹn.');
      }
    } finally {
      // Includes failures during stream download, flush, SHA verification and rename.
      // Never delete an already verified restored file.
      if (temporaryFile != null) {
        try {
          if (await temporaryFile.exists()) await temporaryFile.delete();
        } catch (_) { /* Reported as failure; best-effort cleanup on restricted storage. */ }
      }
      if (mounted && requestedSession == session) setState(() => busy = false);
    }
  }

  Future<void> exportLastRestoredFile() async {
    final exported = lastRestoredFile;
    if (busy || exported == null || !await exported.exists()) {
      if (mounted) setState(() => status = 'Không có file đã xác minh để xuất.');
      return;
    }
    final renderObject = context.findRenderObject();
    final origin = renderObject is RenderBox && renderObject.hasSize
        ? renderObject.localToGlobal(Offset.zero) & renderObject.size
        : const Rect.fromLTWH(0, 0, 1, 1);
    try {
      // Share the file path, not an in-memory byte array: large videos stay stream-friendly.
      // User chooses Save to Files, another storage provider, or a receiving app.
      await SharePlus.instance.share(ShareParams(
        files: [XFile(exported.path)],
        sharePositionOrigin: origin,
      ));
    } catch (_) {
      if (mounted) setState(() => status = 'Không mở được bảng chia sẻ file. File đã xác minh vẫn được giữ trong HNL.');
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('HNL Zalo Manager Pro')),
    // Scroll the entire settings area on small phones. A fixed Column with
    // Expanded at the bottom previously overflowed short screens/keyboards.
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Sao lưu dữ liệu Zalo lên Google Drive', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8), Text(status),
      if (googleWebClientId.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('Chế độ demo: cần cấu hình Google OAuth để sao lưu thật.',
            style: TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.w600)),
        ),
      if (connected) Text('Tài khoản: ${account?.email ?? ''}', style: const TextStyle(fontSize: 12)),
      const SizedBox(height: 12), ElevatedButton.icon(onPressed: busy ? null : connect, icon: const Icon(Icons.login), label: const Text('Kết nối Google Drive')),
      const SizedBox(height: 8), OutlinedButton.icon(onPressed: busy || api == null ? null : () async { setState(() => busy = true); try { await syncDriveIndex(); if (mounted) setState(() => status = 'Đã đồng bộ ${records.length} file từ Drive'); } catch (e) { if (mounted) setState(() => status = 'Đồng bộ thất bại. Kiểm tra mạng rồi thử lại.'); } finally { if (mounted) setState(() => busy = false); } }, icon: const Icon(Icons.sync), label: const Text('Đồng bộ danh sách từ Drive')),
      const SizedBox(height: 8), if (connected) TextButton.icon(onPressed: busy ? null : () async { ++session; activeClient?.close(); activeClient = null; if (mounted) setState(() { account = null; api = null; folderId = null; connected = false; records = []; pendingUploads = 0; lastRestoredFile = null; status = 'Đã ngắt kết nối'; }); try { await signIn.signOut(); } catch (_) { if (mounted) setState(() => status = 'Đã xóa phiên trong ứng dụng; chưa xác nhận đăng xuất Google.'); } }, icon: const Icon(Icons.logout), label: const Text('Ngắt kết nối')),
      const SizedBox(height: 12), TextFormField(initialValue: group, decoration: const InputDecoration(labelText: 'Tên nhóm / công trình', border: OutlineInputBorder()), onChanged: (v) => group = v.trim().isEmpty ? 'Chưa phân nhóm' : v.trim()),
      if (Platform.isAndroid) ...[
        const SizedBox(height: 16),
        const Text('Nhận dữ liệu từ Zalo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const Text('Trong Zalo, chọn nội dung → Chia sẻ sang ứng dụng khác → HNL Zalo Manager Pro (nếu Zalo hỗ trợ). Không tự đọc cuộc trò chuyện.'),
        Text('Hộp tiếp nhận: ${shareInbox.length} mục • $inboxNotice'),
        if (shareInbox.isNotEmpty) ...[
          const Text('Chỉ chọn những mục thuộc cùng nhóm Zalo. Nhập đúng tên nhóm ở trên.'),
          TextButton(
            onPressed: busy ? null : () => setState(() {
              if (selectedShareIds.length == shareInbox.length) {
                selectedShareIds.clear();
              } else {
                selectedShareIds.addAll(shareInbox.map((item) => item['id'] as String));
              }
            }),
            child: Text(selectedShareIds.length == shareInbox.length ? 'Bỏ chọn tất cả' : 'Chọn tất cả'),
          ),
          for (final item in shareInbox)
            CheckboxListTile(
              dense: true,
              value: selectedShareIds.contains(item['id']),
              onChanged: busy ? null : (value) => setState(() {
                final id = item['id'] as String;
                if (value == true) {
                  selectedShareIds.add(id);
                } else {
                  selectedShareIds.remove(id);
                }
              }),
              title: Text(safeFileName(item['name'] as String), maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text('${((item['size'] as int) / 1048576).toStringAsFixed(2)} MB • Bản tiếp nhận cục bộ'),
            ),
        ],
        OutlinedButton.icon(onPressed: busy ? null : refreshInbox, icon: const Icon(Icons.refresh), label: const Text('Làm mới hộp tiếp nhận')),
        FilledButton.icon(onPressed: busy || !connected || selectedShareIds.isEmpty ? null : backupShared,
          icon: const Icon(Icons.cloud_upload), label: const Text('Sao lưu dữ liệu chia sẻ theo nhóm')),
        TextButton(onPressed: busy || selectedShareIds.isEmpty ? null : discardShared, child: const Text('Bỏ bản tiếp nhận cục bộ')),
        const Text('Giới hạn thử nghiệm: 20 mục, 256 MiB/mục, 512 MiB tổng. Bản tiếp nhận được giữ riêng trên máy đến khi bạn chủ động bỏ; chưa mã hóa đầu cuối.'),
      ],
      const SizedBox(height: 12), OutlinedButton.icon(onPressed: busy ? null : () => pickAndBackup(), icon: const Icon(Icons.folder_open), label: const Text('Nhập file Zalo đã tải về (phụ)')),
      const SizedBox(height: 16), Text('Danh sách sao lưu hợp lệ (${records.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
      Text('Dung lượng dữ liệu HNL đã lập chỉ mục: ${(records.fold<int>(0, (sum, r) => sum + (r['size'] as int)) / 1048576).toStringAsFixed(2)} MB', style: const TextStyle(fontSize: 12)),
      if (pendingUploads > 0)
        Text('Có $pendingUploads bản tải lên chưa xác minh trên Drive. HNL không tính chúng là bản sao lưu thành công và không tự xóa.',
          style: const TextStyle(color: Colors.deepOrange, fontSize: 12)),
      if (lastRestoredFile != null) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: busy ? null : exportLastRestoredFile,
          icon: const Icon(Icons.ios_share),
          label: const Text('Xuất file đã khôi phục (Lưu vào Tệp / Chia sẻ)'),
        ),
      ],
      const SizedBox(height: 8), TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Tìm theo tên file hoặc nhóm', border: OutlineInputBorder()), onChanged: (value) => setState(() => filter = value.toLowerCase().trim())),
      const SizedBox(height: 8), DropdownButtonFormField<String>(key: ValueKey('${groupFilter ?? ''}:${records.map((r) => r['group']).toSet().join('|')}'), initialValue: records.any((r) => r['group'] == groupFilter) ? groupFilter : '', decoration: const InputDecoration(labelText: 'Lọc nhóm / công trình', border: OutlineInputBorder()), items: [const DropdownMenuItem(value: '', child: Text('Tất cả nhóm')), ...records.map((r) => r['group'].toString()).toSet().map((g) => DropdownMenuItem(value: g, child: Text(g)))], onChanged: (v) => setState(() => groupFilter = v == '' ? null : v)),
      if (busy) const LinearProgressIndicator(),
      SizedBox(height: 320, child: Builder(builder: (context) {
        final visible = records.where((r) => (groupFilter == null || r['group'] == groupFilter) && ('${r['name']} ${r['group']}'.toLowerCase().contains(filter))).toList().reversed.toList();
        return ListView.builder(itemCount: visible.length, itemBuilder: (context, index) {
        final r = visible[index];
        return ListTile(leading: const Icon(Icons.insert_drive_file), title: Text(r['name'] as String), subtitle: Text('${r['group']} • ${((r['size'] as num)/1048576).toStringAsFixed(2)} MB'), trailing: IconButton(icon: const Icon(Icons.download), tooltip: 'Khôi phục', onPressed: busy ? null : () => restore(r)));
      });
      })),
      const Text('Chỉ sao lưu file bạn chọn. Không đọc trực tiếp dữ liệu riêng của Zalo.', style: TextStyle(fontSize: 12)),
      const SizedBox(height: 8),
      const Text('Lưu ý: bản sao Drive chưa được mã hóa đầu cuối. Không sao lưu dữ liệu nhạy cảm.', style: TextStyle(fontSize: 12, color: Colors.deepOrange)),
    ])),
  );
}
