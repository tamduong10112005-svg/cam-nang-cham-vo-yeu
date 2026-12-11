package vn.camnangchamvoyeu

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.MediaExtractor
import android.media.MediaFormat
import androidx.core.content.FileProvider
import java.io.File
import java.util.Locale
import java.util.UUID

internal class AlarmSoundFiles(private val context: Context) {
    private val directory = File(context.filesDir, "alarm_sounds")
    private val labels = context.getSharedPreferences("alarm_sound_files", Context.MODE_PRIVATE)
    private val keyPattern = Regex("^custom_[a-f0-9]{32}\\.(mp3|m4a|aac|wav|ogg|opus|flac|amr|3gp|webm)$")
    private val extensions = setOf("mp3", "m4a", "aac", "wav", "ogg", "opus", "flac", "amr", "3gp", "webm")

    @Synchronized
    fun importFile(path: String, name: String): String {
        val source = File(path)
        val extension = name.substringAfterLast('.', "").lowercase(Locale.ROOT)
        require(extension in extensions && source.isFile && source.length() in 1L..MAX_BYTES)
        check(directory.isDirectory || directory.mkdirs())
        val key = "custom_${UUID.randomUUID().toString().replace("-", "")}.$extension"
        val output = File(directory, key)
        try {
            source.inputStream().use { input ->
                output.outputStream().use { stream ->
                    val buffer = ByteArray(64 * 1024)
                    var size = 0L
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        size += count
                        require(size <= MAX_BYTES)
                        stream.write(buffer, 0, count)
                    }
                }
            }
            val extractor = MediaExtractor()
            try {
                extractor.setDataSource(output.absolutePath)
                require((0 until extractor.trackCount).any {
                    extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true
                })
            } finally {
                extractor.release()
            }
            grantSystemRead(output)
            check(labels.edit().putString(key, name.take(120)).commit())
            return key
        } catch (error: Exception) {
            output.delete()
            throw error
        }
    }

    fun list(): Map<String, String> = labels.all.mapNotNull { (key, name) ->
        if (name is String && resolve(key) != null) key to name else null
    }.toMap()

    fun prepare(key: String): String? {
        val file = resolve(key) ?: return null
        grantSystemRead(file)
        return file.absolutePath
    }

    fun restoreGrants() {
        list().keys.forEach { prepare(it) }
    }

    @Synchronized
    fun clear() {
        directory.listFiles()?.forEach { file ->
            if (keyPattern.matches(file.name)) {
                val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
                context.revokeUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                file.delete()
            }
        }
        labels.edit().clear().apply()
    }

    private fun resolve(key: String): File? =
        if (keyPattern.matches(key)) File(directory, key).takeIf { it.isFile } else null

    private fun grantSystemRead(file: File) {
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
        // Android's system ringtone player needs access to this one private file.
        try {
            context.grantUriPermission("com.android.systemui", uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        } catch (_: IllegalArgumentException) {
            // Some vendors use a different package and grant access through notifications.
        } catch (_: SecurityException) {
            // The notification service may grant URI access when posting the alert.
        }
    }

    private companion object {
        const val MAX_BYTES = 20L * 1024 * 1024
    }
}

class AlarmSoundAccessReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            AlarmSoundFiles(context).restoreGrants()
        }
    }
}
