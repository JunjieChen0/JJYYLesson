package com.njustschedule.njust_schedule

import android.app.Activity
import android.os.Build
import androidx.annotation.RequiresApi

/**
 * Reports screenshots of [activity] while it is visible and [wanted] is set. Android
 * tells the user about apps that do this, so it is only on where there is a hint to give.
 */
@RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
class ScreenshotWatcher(private val activity: Activity, onScreenshot: () -> Unit) {
    private val callback = Activity.ScreenCaptureCallback { onScreenshot() }
    private var registered = false

    var wanted = false
        set(value) {
            field = value
            update()
        }
    var visible = false
        set(value) {
            field = value
            update()
        }

    private fun update() {
        val next = wanted && visible
        if (next == registered) return
        registered = next
        if (next) {
            activity.registerScreenCaptureCallback(activity.mainExecutor, callback)
        } else {
            activity.unregisterScreenCaptureCallback(callback)
        }
    }
}
