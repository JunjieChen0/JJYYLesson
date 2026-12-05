package com.njustschedule.njust_schedule.widget

import android.content.Context
import android.content.res.Configuration
import java.util.Locale

/**
 * In-app language chosen in Flutter settings ("system" / "zh" / "en"),
 * mirrored to native so widgets, notifications and the QR page match the app
 * instead of only the OS language.
 *
 * "system" keeps the OS resources: `values` (Chinese) is the default and
 * `values-en` covers English systems, the same rule Flutter applies.
 */
object AppLocale {
    private const val PREFS_NAME = "jjyy_system_integration"
    private const val KEY_LANGUAGE = "app_language"

    fun save(context: Context, languageId: String?) {
        val id = when (languageId) {
            "zh", "en" -> languageId
            else -> "system"
        }
        context.applicationContext
            .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_LANGUAGE, id)
            .apply()
    }

    fun localized(context: Context): Context {
        val id = context.applicationContext
            .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_LANGUAGE, "system")
        val locale = when (id) {
            "en" -> Locale.ENGLISH
            "zh" -> Locale.SIMPLIFIED_CHINESE
            else -> return context
        }
        val config = Configuration(context.resources.configuration)
        config.setLocale(locale)
        return context.createConfigurationContext(config)
    }
}
