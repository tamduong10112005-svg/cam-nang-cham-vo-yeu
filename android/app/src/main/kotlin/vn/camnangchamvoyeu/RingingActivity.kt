package vn.camnangchamvoyeu

import android.app.Activity
import android.app.NotificationManager
import android.app.PendingIntent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextClock
import android.widget.TextView

// Only this activity may cover the keyguard. Reuse the notification actions
// so dismissing a ringing instance never cancels tomorrow's scheduled alarm.
class RingingActivity : Activity() {
    private val manager by lazy { getSystemService(NotificationManager::class.java) }
    private val alarmId by lazy { intent.getIntExtra("id", 0) }
    private fun active() = manager.activeNotifications.firstOrNull { it.id == alarmId }
    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()
    private val monitor = object : Runnable {
        override fun run() {
            if (active() == null) finish()
            else window.decorView.postDelayed(this, 500)
        }
    }

    @Suppress("DEPRECATION")
    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        val actions = active()?.notification?.actions ?: return finish()
        if (actions.size != 2) return finish()
        if (Build.VERSION.SDK_INT < 27) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON)
        }
        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(24), dp(56), dp(24), dp(56))
        }
        panel.addView(TextView(this).apply {
            text = "Báo thức"
            textSize = 24f
            setTextColor(Color.parseColor("#FFC6D7"))
        })
        panel.addView(TextClock(this).apply {
            textSize = 56f
            setTextColor(Color.WHITE)
            setPadding(0, dp(12), 0, dp(48))
        })
        for (action in actions.reversed()) {
            val primary = action === actions.last()
            panel.addView(Button(this).apply {
                text = action.title
                isAllCaps = false
                textSize = if (primary) 24f else 18f
                minHeight = dp(if (primary) 88 else 64)
                setPadding(dp(12), dp(12), dp(12), dp(12))
                setTextColor(if (primary) Color.BLACK else Color.WHITE)
                background = GradientDrawable().apply {
                    cornerRadius = dp(32).toFloat()
                    setColor(Color.parseColor(if (primary) "#FFB6CC" else "#483540"))
                }
                setOnClickListener {
                    try {
                        if (active() != null) action.actionIntent.send()
                    } catch (_: PendingIntent.CanceledException) {
                        if (primary) manager.cancel(alarmId)
                    }
                    finish()
                }
            }, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(16) })
        }
        setContentView(ScrollView(this).apply {
            isFillViewport = true
            setBackgroundColor(Color.parseColor("#21161D"))
            addView(panel)
        })
    }

    override fun onResume() {
        super.onResume()
        monitor.run()
    }

    override fun onPause() {
        window.decorView.removeCallbacks(monitor)
        super.onPause()
    }
}
