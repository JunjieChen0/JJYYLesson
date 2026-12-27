package com.njustschedule.njust_schedule

import android.app.Activity
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import com.njustschedule.njust_schedule.widget.AppLocale

/** The icon and name shown over [activity] until Flutter has drawn. */
class LaunchOverlay(activity: Activity) {
    private companion object {
        const val FADE_MS = 200L

        /** Never keeps the app covered, even if Flutter stays silent. */
        const val TIMEOUT_MS = 8_000L
    }

    private var view: View? = LayoutInflater.from(AppLocale.localized(activity))
        .inflate(R.layout.launch_overlay, null)
    private val giveUp = Runnable { fadeOut() }

    init {
        activity.addContentView(
            view,
            ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )
        view?.postDelayed(giveUp, TIMEOUT_MS)
    }

    fun fadeOut() {
        val overlay = view ?: return
        view = null
        overlay.removeCallbacks(giveUp)
        overlay.animate().alpha(0f).setDuration(FADE_MS).withEndAction { remove(overlay) }
    }

    /** Without a fade, when the activity goes away. */
    fun dismiss() {
        val overlay = view ?: return
        view = null
        overlay.removeCallbacks(giveUp)
        remove(overlay)
    }

    private fun remove(overlay: View) {
        (overlay.parent as? ViewGroup)?.removeView(overlay)
    }
}
