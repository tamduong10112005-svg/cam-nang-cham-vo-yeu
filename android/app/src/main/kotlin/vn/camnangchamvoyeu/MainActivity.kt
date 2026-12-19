package vn.camnangchamvoyeu

import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val updateChannel = "vn.camnangchamvoyeu/app_update"
    private val volumeChannel = "vn.camnangchamvoyeu/alarm_volume"
    private val alarmSoundFiles by lazy { AlarmSoundFiles(applicationContext) }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) openRingingAlarm(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        openRingingAlarm(intent)
    }

    private fun openRingingAlarm(source: Intent) {
        if (source.action != "SELECT_NOTIFICATION" ||
            source.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val id = source.getIntExtra("notificationId", 0)
        if (id in 2000000000 until 2020000000) {
            startActivity(Intent(this, RingingActivity::class.java).putExtra("id", id))
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        configureUpdateChannel(flutterEngine)
        configureVolumeChannel(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vn.camnangchamvoyeu/advance")
            .setMethodCallHandler { call, result ->
                val scheduler = ReminderScheduler(applicationContext)
                try {
                    when (call.method) {
                        "sync" -> {
                            scheduler.sync(call.argument<String>("group")!!, call.argument<List<Map<String, Any>>>("items")!!)
                            result.success(scheduler.skipped())
                        }
                        "skipped" -> result.success(scheduler.skipped())
                        "skip" -> {
                            scheduler.skip(call.argument<String>("key")!!, call.argument<Long>("due")!!)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("schedule", e.message, null)
                }
            }
    }

    private fun configureVolumeChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, volumeChannel)
            .setMethodCallHandler { call, result ->
                val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                when (call.method) {
                    "setAlarmVolume" -> {
                        val percent = (call.argument<Int>("volume") ?: 70).coerceIn(0, 100)
                        val max = audio.getStreamMaxVolume(AudioManager.STREAM_ALARM)
                        val index = Math.round(max * percent / 100f).coerceIn(0, max)
                        try {
                            // Gắn cờ 0 để không bật bảng âm lượng hệ thống.
                            audio.setStreamVolume(AudioManager.STREAM_ALARM, index, 0)
                            result.success(alarmVolumePercent(audio))
                        } catch (error: SecurityException) {
                            result.error("volume_denied", error.message, null)
                        }
                    }
                    "getAlarmVolume" -> result.success(alarmVolumePercent(audio))
                    "canUseFullScreen" -> result.success(
                        Build.VERSION.SDK_INT < 34 ||
                            getSystemService(android.app.NotificationManager::class.java).canUseFullScreenIntent()
                    )
                    "supportsAlarmTimeout" -> result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                    "setAlarmVolumeControls" -> {
                        volumeControlStream = if (call.argument<Boolean>("active") == true) {
                            AudioManager.STREAM_ALARM
                        } else {
                            AudioManager.USE_DEFAULT_STREAM_TYPE
                        }
                        result.success(null)
                    }
                    "listAlarmSounds" -> result.success(alarmSoundFiles.list())
                    "prepareAlarmSound" -> result.success(
                        call.argument<String>("key")?.let { alarmSoundFiles.prepare(it) }
                    )
                    "clearAlarmSounds" -> {
                        alarmSoundFiles.clear()
                        result.success(null)
                    }
                    "importAlarmSound" -> {
                        val path = call.argument<String>("path").orEmpty()
                        val name = call.argument<String>("name").orEmpty()
                        Thread {
                            try {
                                val key = alarmSoundFiles.importFile(path, name)
                                runOnUiThread { result.success(key) }
                            } catch (_: Exception) {
                                runOnUiThread {
                                    result.error("invalid_alarm_sound", "Không đọc được tệp âm thanh", null)
                                }
                            }
                        }.start()
                    }
                    "openNotificationSettings" -> {
                        val settingsIntent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        } else {
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                .setData(Uri.parse("package:$packageName"))
                        }
                        startActivity(settingsIntent)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun alarmVolumePercent(audio: AudioManager): Int {
        val max = audio.getStreamMaxVolume(AudioManager.STREAM_ALARM)
        val current = audio.getStreamVolume(AudioManager.STREAM_ALARM)
        return if (max == 0) 0 else Math.round(current * 100f / max)
    }

    private fun configureUpdateChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updateChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getVersionName" -> result.success(
                        packageManager.getPackageInfo(packageName, 0).versionName ?: "0.0.0"
                    )
                    "ensureInstallPermission" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                            packageManager.canRequestPackageInstalls()
                        ) {
                            result.success(true)
                        } else {
                            startActivity(
                                Intent(
                                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                    Uri.parse("package:$packageName")
                                )
                            )
                            result.success(false)
                        }
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("invalid_path", "APK path is missing", null)
                        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            !packageManager.canRequestPackageInstalls()
                        ) {
                            result.success(false)
                        } else {
                            try {
                                val apk = File(path)
                                if (!apk.isFile) {
                                    result.error("missing_apk", "Downloaded APK was not found", null)
                                } else {
                                    val uri = FileProvider.getUriForFile(
                                        this,
                                        "$packageName.fileprovider",
                                        apk
                                    )
                                    val installIntent = Intent(Intent.ACTION_VIEW).apply {
                                        setDataAndType(uri, "application/vnd.android.package-archive")
                                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    }
                                    startActivity(installIntent)
                                    result.success(true)
                                }
                            } catch (error: Exception) {
                                result.error("install_failed", error.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

