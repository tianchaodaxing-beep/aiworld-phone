package io.github.ccch1mneyyy.dsh_app.phone.a11y

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Starts an activity while a one-pixel window of the accessibility service is on screen.
 *
 * Android lets an app start activities from the background when it has a visible window of its
 * own that is not an activity (BackgroundActivityStartController, BAL_ALLOW_NON_APP_VISIBLE_WINDOW).
 * Being an accessibility service no longer does on its own: the system binds the service with
 * BIND_ALLOW_BACKGROUND_ACTIVITY_STARTS, but that only counts while the binding side has a visible
 * window (BackgroundLaunchProcessController.isBoundByForegroundUid). On the owner's Honor phone a
 * plain start was dropped without an error while another app was in front (2026-12-06, 打开计算器
 * while 京东 was in front), so starts made while AIWorld Phone is not on screen come through here.
 *
 * The window is one pixel, not touchable, not focusable and all but transparent; it goes away
 * [KEEP_MS] after the start. The start itself is sent once, as before.
 */
internal object VisibleWindowStart {
    private const val SHOW_WAIT_MS = 1_500L
    private const val SETTLE_MS = 120L
    private const val KEEP_MS = 1_500L

    /**
     * Sends [intent] with the window shown and returns true. Returns false without sending it
     * when the window could not be shown (the caller then starts plainly). Throws what
     * startActivity throws. Not on the main thread: it waits for the window.
     */
    fun start(service: AccessibilityService, intent: Intent): Boolean {
        if (Looper.myLooper() == Looper.getMainLooper()) return false
        val wm = service.getSystemService(WindowManager::class.java) ?: return false
        val main = Handler(Looper.getMainLooper())
        val view = View(service).apply { setBackgroundColor(0x01000000) }
        val params = WindowManager.LayoutParams(
            1,
            1,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply { gravity = Gravity.TOP or Gravity.START }
        val added = AtomicBoolean(false)
        val shown = CountDownLatch(1)
        main.post {
            try {
                wm.addView(view, params)
                added.set(true)
                // Laid out and drawn on the next frame; a short wait lets the surface count as shown.
                view.postDelayed({ shown.countDown() }, SETTLE_MS)
            } catch (_: RuntimeException) {
                shown.countDown()
            }
        }
        var ready = false
        try {
            ready = shown.await(SHOW_WAIT_MS, TimeUnit.MILLISECONDS) && added.get()
        } catch (_: InterruptedException) {
            // The start is already committed: keep the stop for the caller and start anyway.
            Thread.currentThread().interrupt()
        }
        try {
            if (ready) service.startActivity(intent)
            return ready
        } finally {
            // Runs after the add above (same queue), so a late add is still removed.
            main.postDelayed({
                if (added.get()) {
                    try { wm.removeView(view) } catch (_: RuntimeException) {}
                }
            }, if (ready) KEEP_MS else 0L)
        }
    }
}
