package io.github.ccch1mneyyy.dsh_app.phone

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.SystemClock

/**
 * Makes an open's start from in front, for a moment, while another app is in front.
 *
 * Started only from this app's small window that is on screen ([LaunchVia.WINDOW]); that window is
 * what lets Android start it from the background. Running in front, it starts the target, so a
 * phone that holds back starts made by a background process (Honor's launch control) treats it as
 * a start from the app in front. Theme.NoDisplay: the activity is never added to the window manager
 * (R.attr.windowNoDisplay), so it puts no window of its own on screen, and it finishes before it
 * resumes. Not exported, and it starts only the one ticket it was given ([OpenRelayDesk]).
 */
class OpenRelayActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val fresh = savedInstanceState == null && (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) == 0
        val id = intent.getLongExtra(EXTRA_TICKET, 0L)
        val start = if (fresh) desk.take(id) else null
        if (start != null) {
            val started = try {
                startActivity(start)
                true
            } catch (_: RuntimeException) {
                false
            }
            desk.report(id, started)
        }
        finish()
    }

    internal companion object {
        private const val EXTRA_TICKET = "io.github.ccch1mneyyy.dsh_app.phone.OPEN_RELAY_TICKET"

        /** A ticket older than this starts nothing, whatever brings the relay up later. */
        private const val TICKET_TTL_MS = 5_000L

        val desk = OpenRelayDesk<Intent>(SystemClock::uptimeMillis, TICKET_TTL_MS)

        /** The relay's own Intent for [ticket], started from [window]'s Context. */
        fun intent(window: Context, ticket: Long): Intent = Intent(window, OpenRelayActivity::class.java)
            .putExtra(EXTRA_TICKET, ticket)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_NO_ANIMATION)
    }
}
