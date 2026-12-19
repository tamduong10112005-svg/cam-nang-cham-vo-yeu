package vn.camnangchamvoyeu

import org.json.JSONObject
import java.time.*

object ReminderTime {
    fun next(row: JSONObject, after: Long, zone: ZoneId): Long? {
        val start = LocalDateTime.parse(row.getString("start"))
        val mode = row.getString("mode")
        val threshold = Instant.ofEpochMilli(after).atZone(zone).toLocalDate()
        var date = maxOf(start.toLocalDate(),threshold)
        val weekdays = row.optJSONArray("weekdays")
        // A leap day may be eight years away across a non-leap century.
        repeat(3000) {
            val valid = when(mode) {
                "daily" -> true
                "weekly" -> date.dayOfWeek == start.dayOfWeek
                "weekdays" -> weekdays != null && (0 until weekdays.length()).any { weekdays.getInt(it) == date.dayOfWeek.value }
                "monthly", "yearly" -> {
                    val day = if (row.getBoolean("alarm")) minOf(row.getInt("day"),date.lengthOfMonth()) else start.dayOfMonth
                    date.dayOfMonth == day && (mode == "monthly" || date.monthValue == row.optInt("month",start.monthValue))
                }
                else -> date == start.toLocalDate()
            }
            if (valid) {
                val due = date.atTime(start.toLocalTime()).atZone(zone).toInstant().toEpochMilli()
                if (due > after && due != row.optLong("skip")) return due
            }
            if (mode == "once" || mode == "none") return null
            date = date.plusDays(1)
        }
        return null
    }
}
