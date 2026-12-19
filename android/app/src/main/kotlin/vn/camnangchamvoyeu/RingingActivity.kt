package vn.camnangchamvoyeu

import android.app.Activity
import android.app.NotificationManager
import android.app.PendingIntent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.MotionEvent
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import kotlin.math.abs
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextClock
import android.widget.TextView

// Only this activity may cover the keyguard. Dismiss the visible notification
// without touching the next occurrence scheduled with AlarmManager.
class RingingActivity : Activity() {
    private val manager by lazy { getSystemService(NotificationManager::class.java) }
    private val alarmId by lazy { intent.getIntExtra("id", 0) }
    private fun active() = manager.activeNotifications.firstOrNull { it.id == alarmId }
    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()
    private var startX = 0f
    private var startY = 0f
    private var tracking = false
    private var handled = false
    private lateinit var content: ScrollView
    private lateinit var stop: PendingIntent

    private fun performAction(action: PendingIntent) {
        if (handled) return
        handled = true
        if (action == stop) {
            manager.cancel(alarmId)
        } else if (active() != null) {
            try {
                action.send()
            } catch (_: PendingIntent.CanceledException) {
                handled = false
                return
            }
        }
        finish()
    }

    // Observe gestures over buttons too. Cancel their click before dismissing.
    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                startX = event.x
                startY = event.y
                tracking = ::content.isInitialized && !content.canScrollVertically(1)
            }
            MotionEvent.ACTION_CANCEL, MotionEvent.ACTION_POINTER_DOWN -> tracking = false
            MotionEvent.ACTION_UP -> {
                val rise = startY - event.y
                if (tracking && rise >= dp(80) && rise > abs(event.x - startX) * 1.4f) {
                    tracking = false
                    val cancel = MotionEvent.obtain(event)
                    cancel.action = MotionEvent.ACTION_CANCEL
                    super.dispatchTouchEvent(cancel)
                    cancel.recycle()
                    performAction(stop)
                    return true
                }
                tracking = false
            }
        }
        return super.dispatchTouchEvent(event)
    }

    private fun immersive() {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        WindowCompat.getInsetsController(window, window.decorView).apply {
            systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            hide(WindowInsetsCompat.Type.systemBars())
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) immersive()
    }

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
        stop = actions.last().actionIntent ?: return finish()
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        immersive()
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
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
            setTextColor(Color.BLACK)
        })
        panel.addView(TextClock(this).apply {
            textSize = 56f
            setTextColor(Color.BLACK)
            setPadding(0, dp(12), 0, dp(32))
        })
        panel.addView(TextView(this).apply {
            text = "↑  Vuốt lên để tắt báo thức"
            textSize = 18f
            gravity = Gravity.CENTER
            setTextColor(Color.BLACK)
            setPadding(0, dp(8), 0, dp(12))
        })
        for (action in actions.reversed()) {
            val primary = action === actions.last()
            panel.addView(Button(this).apply {
                text = action.title
                isAllCaps = false
                textSize = if (primary) 24f else 18f
                minHeight = dp(if (primary) 88 else 64)
                setPadding(dp(12), dp(12), dp(12), dp(12))
                setTextColor(Color.BLACK)
                background = GradientDrawable().apply {
                    cornerRadius = dp(32).toFloat()
                    setColor(Color.parseColor(if (primary) "#FFB6CC" else "#FFE3ED"))
                }
                setOnClickListener { performAction(action.actionIntent) }
            }, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(16) })
        }
        content = ScrollView(this).apply {
            isFillViewport = true
            setBackgroundColor(Color.parseColor("#FFF8FA"))
            addView(panel)
        }
        setContentView(content)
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
