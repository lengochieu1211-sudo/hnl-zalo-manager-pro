package vn.hnl.hnl_zalo_manager

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.io.InputStream
import java.util.UUID
import java.util.concurrent.Executors

// Shared data is untrusted. Only copy granted content URIs or explicitly
// shared text to app-private staging; never read Zalo's private directories.
class MainActivity : FlutterActivity() {
    companion object {
        private val worker = Executors.newSingleThreadExecutor()
        private const val MAX_FILE = 256L * 1024 * 1024
        private const val MAX_TOTAL = 512L * 1024 * 1024
        private const val MAX_ITEMS = 20
        private const val MAX_TEXT = 100000
        private var notice = "Chưa nhận dữ liệu chia sẻ."
    }

    private var channel: MethodChannel? = null
    private val inbox: File get() = File(filesDir, "hnl_share_inbox")
    private val uuidPattern = Regex("[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hnl.zalo/share_inbox")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "list" -> worker.execute {
                    try {
                        val snapshot = mapOf("items" to listItems(), "notice" to notice)
                        runOnUiThread { result.success(snapshot) }
                    } catch (_: Exception) {
                        runOnUiThread { result.error("INBOX_READ", "Không đọc được hộp tiếp nhận.", null) }
                    }
                }
                "discard" -> {
                    val ids = call.arguments as? List<*>
                    if (ids == null || ids.any { it !is String || !uuidPattern.matches(it) }) {
                        result.error("INVALID_ID", "Danh sách dữ liệu không hợp lệ.", null)
                    } else {
                        worker.execute {
                            try {
                                var removed = 0
                                for (id in ids) {
                                    val dir = File(inbox, id as String)
                                    if (dir.isDirectory && dir.deleteRecursively()) removed++
                                }
                                notice = "Đã bỏ $removed bản tiếp nhận cục bộ; không xóa dữ liệu Zalo/Drive."
                                runOnUiThread { result.success(removed) }
                            } catch (_: Exception) {
                                runOnUiThread { result.error("INBOX_DELETE", "Không xóa hết bản tiếp nhận.", null) }
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        channel?.setMethodCallHandler(null)
        channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) receive(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        receive(intent)
    }

    private fun receive(incoming: Intent?) {
        if (incoming == null ||
            (incoming.action != Intent.ACTION_SEND && incoming.action != Intent.ACTION_SEND_MULTIPLE)) return
        // Copy while the activity's temporary URI grants are valid. The app
        // does not request all-files access or attempt to persist URI grants.
        val snapshot = Intent(incoming)
        worker.execute {
            try {
                ingest(snapshot)
            } catch (_: Exception) {
                notice = "Không nhận được dữ liệu. Hãy chia sẻ lại từ Zalo."
            }
            runOnUiThread { channel?.invokeMethod("changed", null) }
        }
    }

    @Suppress("DEPRECATION")
    private fun ingest(intent: Intent) {
        inbox.mkdirs()
        // After a process death, incomplete staging is never a valid item.
        inbox.listFiles()?.filter { it.name.startsWith(".part-") &&
            uuidPattern.matches(it.name.removePrefix(".part-")) }?.forEach { it.deleteRecursively() }
        val uris = linkedSetOf<Uri>()
        if (intent.action == Intent.ACTION_SEND_MULTIPLE) {
            intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)?.let { uris.addAll(it) }
        } else {
            intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)?.let { uris.add(it) }
        }
        intent.clipData?.let { clip ->
            for (i in 0 until minOf(clip.itemCount, MAX_ITEMS + 1)) {
                clip.getItemAt(i).uri?.let { uris.add(it) }
            }
        }
        var received = 0
        var rejected = 0
        if (uris.isNotEmpty()) {
            rejected += (uris.size - MAX_ITEMS).coerceAtLeast(0)
            for (uri in uris.take(MAX_ITEMS)) {
                if (uri.scheme != "content" ||
                    (intent.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION) == 0 ||
                    checkUriPermission(uri, android.os.Process.myPid(), android.os.Process.myUid(),
                        Intent.FLAG_GRANT_READ_URI_PERMISSION) != PackageManager.PERMISSION_GRANTED) {
                    rejected++
                    continue
                }
                try {
                    val name = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME),
                        null, null, null)?.use { cursor ->
                        if (cursor.moveToFirst()) cursor.getString(0) else null
                    } ?: "tep_chia_se"
                    val input = contentResolver.openInputStream(uri) ?: throw IllegalStateException()
                    input.use { stage(name, it) }
                    received++
                } catch (_: Exception) {
                    rejected++
                }
            }
        } else {
            val sharedText = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
            if (!sharedText.isNullOrBlank() && sharedText.length <= MAX_TEXT) {
                try {
                    sharedText.byteInputStream(Charsets.UTF_8).use { stage("van_ban_chia_se.txt", it) }
                    received++
                } catch (_: Exception) { rejected++ }
            } else { rejected++ }
        }
        notice = "Đã nhận $received mục, $rejected mục chưa nhận. Chưa sao lưu Drive."
    }

    private fun stage(rawName: String, input: InputStream) {
        val dirs = inbox.listFiles() ?: emptyArray()
        if (dirs.size >= MAX_ITEMS) throw IllegalStateException("Inbox full")
        val used = dirs.sumOf { File(it, "payload").length() }
        val limit = minOf(MAX_FILE, MAX_TOTAL - used)
        if (limit <= 0) throw IllegalStateException("Inbox full")
        val id = UUID.randomUUID().toString()
        val pending = File(inbox, ".part-$id")
        check(pending.mkdir())
        try {
            val payload = File(pending, "payload")
            payload.outputStream().use { out ->
                val buffer = ByteArray(64 * 1024)
                var total = 0L
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    total += count
                    if (total > limit) throw IllegalStateException("Share too large")
                    out.write(buffer, 0, count)
                }
            }
            val name = rawName.take(160).ifBlank { "tep_chia_se" }
            File(pending, "meta.json").writeText(JSONObject().put("name", name).toString())
            check(pending.renameTo(File(inbox, id)))
        } finally {
            if (pending.exists()) pending.deleteRecursively()
        }
    }

    private fun listItems(): List<Map<String, Any>> =
        (inbox.listFiles() ?: emptyArray()).filter { it.isDirectory && uuidPattern.matches(it.name) }
            .sortedBy { it.lastModified() }.mapNotNull { dir ->
                try {
                    val payload = File(dir, "payload")
                    if (!payload.isFile) null else mapOf(
                        "id" to dir.name,
                        "name" to JSONObject(File(dir, "meta.json").readText()).getString("name"),
                        "path" to payload.absolutePath,
                        "size" to payload.length()
                    )
                } catch (_: Exception) { null }
            }
}
