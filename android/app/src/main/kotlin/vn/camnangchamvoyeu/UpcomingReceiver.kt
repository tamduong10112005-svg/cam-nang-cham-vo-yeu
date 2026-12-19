package vn.camnangchamvoyeu

import android.app.*
import android.content.*
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.time.*
import java.time.format.DateTimeFormatter

class UpcomingReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val scheduler = ReminderScheduler(context)
        val key = intent.getStringExtra("key")
        if (key == null) {
            scheduler.restore()
            return
        }
        scheduler.receive(key, intent)
    }
}

// Use independent system alarms for each stage. The final ring is already
// scheduled even if Android delays a silent notification while idle.
class ReminderScheduler(private val context: Context) {
    private val prefs = context.getSharedPreferences("upcoming_v1", Context.MODE_PRIVATE)
    private val alarms = context.getSystemService(AlarmManager::class.java)
    private val notices = context.getSystemService(NotificationManager::class.java)
    private val zone = ZoneId.systemDefault()
    private val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    private val entries get() = prefs.all.keys.filter { it.startsWith("a:") || it.startsWith("p:") }
    private val cipher by lazy { ScheduleCipher() }
    private val cache = mutableMapOf<String,JSONObject>()
    private fun read(key: String): JSONObject? {
        cache[key]?.let { return it }
        val encoded = prefs.getString(key,null) ?: return null
        return JSONObject(cipher.decrypt(key,encoded)).also { cache[key] = it }
    }
    private fun save(key: String, row: JSONObject) {
        cache[key] = row
        prefs.edit().putString(key,cipher.encrypt(key,row.toString())).apply()
    }
    private fun id(key: String, stage: String) = ("$key/$stage".hashCode() and 0x3fffffff) + 100000000
    private fun leads(row: JSONObject): List<Int> {
        val list = row.getJSONArray("leads")
        return List(list.length()) { list.getInt(it) }
    }

    private fun pending(key: String, action: String, due: Long = 0, revision: Long = 0): PendingIntent {
        val intent = Intent(context, UpcomingReceiver::class.java).apply {
            this.action = action
            data = Uri.Builder().scheme("cncv").authority("schedule").appendPath(key).appendPath(action).build()
            putExtra("key",key)
            putExtra("due",due)
            putExtra("revision",revision)
        }
        return PendingIntent.getBroadcast(context,0,intent,flags)
    }

    fun skipped() = entries.mapNotNull { key ->
        val due = read(key)?.optLong("skip") ?: 0L
        if (due > System.currentTimeMillis()) key to due else null
    }.toMap()

    fun sync(group: String, items: List<Map<String, Any>>) {
        val keep = items.map { it["key"] as String }.toSet()
        for (key in entries.filter { it.startsWith(group) && it !in keep }) {
            cancel(key,read(key)!!)
            prefs.edit().remove(key).apply()
        }
        for (item in items) {
            val key = item["key"] as String
            val old = read(key)
            if (item["retain"] == true) {
                // Opening the app after a one-shot ring must not cancel its snooze.
                if (old != null && old.optLong("again") <= System.currentTimeMillis() &&
                    notices.activeNotifications.none { it.id == id(key,"ring") }) {
                    cancel(key,old)
                    prefs.edit().remove(key).apply()
                }
                continue
            }
            val row = JSONObject(item)
            if (old != null && old.optString("signature") == row.getString("signature")) {
                plan(key,old)
                continue
            }
            if (old != null) {
                cancel(key,old)
                if (row.getString("start") == old.getString("start")) row.put("skip",old.optLong("skip"))
            }
            row.put("revision",System.currentTimeMillis())
            save(key,row)
            plan(key,row)
        }
    }

    private fun cancel(key: String,row: JSONObject) {
        for (action in leads(row).map { "early$it" } + listOf("due","again")) {
            alarms.cancel(pending(key,action))
        }
        notices.cancel(id(key,"early"))
        notices.cancel(id(key,"ring"))
    }

    fun restore() {
        for (key in entries) {
            val row = read(key) ?: continue
            plan(key,row)
            if (row.optLong("again") > System.currentTimeMillis()) {
                schedule(key,row,"again",row.getLong("again"),0)
            }
        }
    }

    fun skip(key: String, due: Long) {
        val row = read(key) ?: return
        if (due <= System.currentTimeMillis()) return
        row.put("skip",due)
        save(key,row)
        notices.cancel(id(key,"early"))
        plan(key,row)
    }

    private fun next(row: JSONObject, after: Long) = ReminderTime.next(row,after,zone)

    private fun plan(key: String,row: JSONObject) {
        val now = System.currentTimeMillis()
        val due = next(row,now)
        if (due == null) alarms.cancel(pending(key,"due"))
        else schedule(key,row,"due",due,0)
        for (lead in leads(row)) {
            val target = next(row,now + lead * 60000L)
            if (target == null) alarms.cancel(pending(key,"early$lead"))
            else schedule(key,row,"early$lead",target,lead)
        }
    }

    private fun schedule(key: String,row: JSONObject,action: String,due: Long,lead: Int) {
        val time = due - lead * 60000L
        val op = pending(key,action,due,row.getLong("revision"))
        if (Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()) {
            try {
                if (lead == 0 && row.getBoolean("alarm")) {
                    alarms.setAlarmClock(AlarmManager.AlarmClockInfo(time,openApp()),op)
                } else alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,time,op)
                return
            } catch (_: SecurityException) {
                // Permission may have changed since the check.
            }
        }
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,time,op)
    }

    private fun openApp() = PendingIntent.getActivity(context,0,Intent(context,MainActivity::class.java),flags)

    fun receive(key: String,intent: Intent) {
        val row = read(key) ?: return
        val due = intent.getLongExtra("due",0)
        val rev = row.getLong("revision")
        if (rev != intent.getLongExtra("revision",0)) return
        val now = System.currentTimeMillis()
        when(val action = intent.action ?: return) {
            "skip" -> skip(key,due)
            "stop", "delay" -> {
                notices.cancel(id(key,"ring"))
                if (action == "delay") {
                    val again = now + row.getInt("delay") * 60000L
                    row.put("again",again)
                    save(key,row)
                    schedule(key,row,"again",again,0)
                }
            }
            "again" -> {
                if (row.optLong("again") != due) return
                row.remove("again")
                save(key,row)
                display(key,row,due,false)
            }
            else -> {
                val early = action.startsWith("early")
                val lead = action.removePrefix("early").toIntOrNull() ?: 0
                val following = next(row,maxOf(now + lead * 60000L,due))
                if (following != null) schedule(key,row,action,following,lead)
                if (row.optLong("skip") == due || (early && now >= due)) return
                if (!early) notices.cancel(id(key,"early"))
                display(key,row,due,early)
            }
        }
    }

    private fun display(key: String,row: JSONObject,due: Long,early: Boolean) {
        val alarm = row.getBoolean("alarm")
        val ring = alarm && !early
        val channel = if (early) "advance_v1" else if (ring) row.getString("channel") else "planned_due_v1"
        if (Build.VERSION.SDK_INT >= 26 && !ring) {
            val name = if (early) "Thông báo trước giờ" else "Lịch đến giờ"
            val config = NotificationChannel(channel,name,NotificationManager.IMPORTANCE_HIGH)
            if (early) config.setSound(null,null)
            config.enableVibration(!early)
            notices.createNotificationChannel(config)
        }
        val time = Instant.ofEpochMilli(due).atZone(zone).format(DateTimeFormatter.ofPattern("HH:mm · dd/MM/yyyy"))
        val title = row.getString("title")
        val body = listOf(if (early) time else "",if (early && alarm && row.optString("body") == "Đã đến giờ báo thức") "" else row.optString("body")).filter { it.isNotBlank() }.joinToString(" — ")
        val revision = row.getLong("revision")
        val nid = id(key,if (early) "early" else "ring")
        val builder = NotificationCompat.Builder(context,channel)
            .setSmallIcon(R.drawable.ic_alarm_notification)
            .setContentTitle(if (early) "Sắp tới · $title" else title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(!ring)
            .setContentIntent(openApp())
        if (early) {
            builder.setSilent(true).setTimeoutAfter(maxOf(1L,due-System.currentTimeMillis()))
                .addAction(0,"Tắt lần này",pending(key,"skip",due,revision))
        } else if (ring) {
            val screen = PendingIntent.getActivity(context,nid,Intent(context,RingingActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK).putExtra("id",nid),flags)
            val delay = row.getInt("delay")
            builder.setCategory(NotificationCompat.CATEGORY_ALARM)
                .setFullScreenIntent(screen,true).setContentIntent(screen)
                .setTimeoutAfter(row.getInt("seconds")*1000L)
                .addAction(0,"Reo lại sau $delay phút",pending(key,"delay",due,revision))
                .addAction(0,"Tắt báo thức",pending(key,"stop",due,revision))
            if (Build.VERSION.SDK_INT < 26) {
                builder.setSound(Uri.parse(row.getString("sound")),android.media.AudioManager.STREAM_ALARM)
                if (row.getBoolean("vibrate")) builder.setVibrate(longArrayOf(0,500,500))
            }
        } else builder.setDefaults(Notification.DEFAULT_ALL)
        val notification = builder.build()
        if (ring && Build.VERSION.SDK_INT >= 26) notification.flags = notification.flags or Notification.FLAG_INSISTENT
        try { notices.notify(nid,notification) } catch (_: SecurityException) { /* Notifications disabled */ }
    }
}
