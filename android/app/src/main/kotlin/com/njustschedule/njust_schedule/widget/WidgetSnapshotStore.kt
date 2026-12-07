package com.njustschedule.njust_schedule.widget

import android.content.Context
import android.content.res.Configuration
import com.njustschedule.njust_schedule.R
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone
import kotlin.math.min

data class SnapshotCourse(
    val id: String,
    val name: String,
    val classroom: String,
    val teacher: String,
    val weekday: Int,
    val startSection: Int,
    val endSection: Int,
    val weeks: Set<Int>,
    val lightColorArgb: Int,
    val lightFgArgb: Int,
    val darkColorArgb: Int,
    val darkFgArgb: Int,
    val hasPendingTodo: Boolean,
)

data class SnapshotExam(
    val id: String,
    val courseName: String,
    val startIso: String,
    val endIso: String,
    val room: String,
    val seat: String,
    val timeText: String,
    val startEpochMs: Long?,
    val endEpochMs: Long?,
)

data class SnapshotReminder(
    val id: String,
    val kind: String,
    val triggerAtEpochMs: Long,
    val title: String,
    val body: String,
    val launchRoute: String,
)

data class ResolvedOccurrence(
    val course: SnapshotCourse,
    val startTimeText: String,
    val endTimeText: String,
    val startEpochMs: Long,
    val endEpochMs: Long,
)

data class ResolvedExamOccurrence(
    val exam: SnapshotExam,
    val startTimeText: String,
    val endTimeText: String,
    val startEpochMs: Long,
    val endEpochMs: Long,
)

data class SnapshotPayload(
    val semester: String,
    val semesterStartYear: Int,
    val semesterStartMonth: Int,
    val semesterStartDay: Int,
    val totalWeeks: Int,
    val themeMode: String,
    val seedColorArgb: Int,
    val followTheme: Boolean,
    val liveCourseNotificationEnabled: Boolean = false,
    val courses: List<SnapshotCourse>,
    val exams: List<SnapshotExam>,
    val reminders: List<SnapshotReminder>,
)

object WidgetSnapshotStore {
    private const val PREFS_NAME = "jjyy_system_integration"
    private const val KEY_PAYLOAD = "snapshot_json"
    private const val KEY_FIRED_IDS = "fired_reminder_ids"
    private val BEIJING_TZ: TimeZone = TimeZone.getTimeZone("GMT+08:00")

    private val SECTION_STARTS = mapOf(
        1 to "08:00", 2 to "08:50", 3 to "09:40", 4 to "10:40", 5 to "11:30",
        6 to "14:00", 7 to "14:50", 8 to "15:50", 9 to "16:40", 10 to "17:30",
        11 to "19:00", 12 to "19:50", 13 to "20:40", 14 to "12:15",
    )

    private val SECTION_ENDS = mapOf(
        1 to "08:45", 2 to "09:35", 3 to "10:25", 4 to "11:25", 5 to "12:15",
        6 to "14:45", 7 to "15:35", 8 to "16:35", 9 to "17:25", 10 to "18:15",
        11 to "19:45", 12 to "20:35", 13 to "21:25", 14 to "14:00",
    )

    fun savePayloadJson(context: Context, payloadJson: String) {
        try {
            AppLocale.save(context, JSONObject(payloadJson).optString("appLanguage", "system"))
        } catch (_: Exception) {
        }
        context.applicationContext
            .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_PAYLOAD, payloadJson)
            .apply()
    }

    fun loadPayload(context: Context): SnapshotPayload? {
        val raw = context.applicationContext
            .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_PAYLOAD, null)
            ?: return null
        if (raw.isBlank()) return null

        return try {
            val obj = JSONObject(raw)
            val fallbackStart = defaultSemesterStartTriple()
            val startIso = obj.optString("semesterStartIso", "").trim()
            val parts = if (startIso.isEmpty()) emptyList() else startIso.split("-")
            val y = parts.getOrNull(0)?.toIntOrNull() ?: fallbackStart.first
            val m = parts.getOrNull(1)?.toIntOrNull() ?: fallbackStart.second
            val d = parts.getOrNull(2)?.toIntOrNull() ?: fallbackStart.third

            val coursesArr = obj.optJSONArray("courses") ?: JSONArray()
            val courses = ArrayList<SnapshotCourse>(coursesArr.length())
            for (i in 0 until coursesArr.length()) {
                val c = coursesArr.optJSONObject(i) ?: continue
                val weeksArr = c.optJSONArray("weeks") ?: JSONArray()
                val weekSet = HashSet<Int>(weeksArr.length())
                for (j in 0 until weeksArr.length()) {
                    weekSet.add(weeksArr.optInt(j))
                }
                courses.add(
                    SnapshotCourse(
                        id = c.optString("id"),
                        name = c.optString("name"),
                        classroom = c.optString("classroom"),
                        teacher = c.optString("teacher"),
                        weekday = c.optInt("weekday", 1).coerceIn(1, 7),
                        startSection = c.optInt("startSection", 1).coerceIn(1, 14),
                        endSection = c.optInt("endSection", 2).coerceIn(1, 14),
                        weeks = weekSet,
                        lightColorArgb = c.optInt("lightColorArgb", 0xFFDBEAFE.toInt()),
                        lightFgArgb = c.optInt("lightFgArgb", 0xFF1A2228.toInt()),
                        darkColorArgb = c.optInt("darkColorArgb", 0xFF1E3A5F.toInt()),
                        darkFgArgb = c.optInt("darkFgArgb", 0xFFF3F6F9.toInt()),
                        hasPendingTodo = c.optBoolean("hasPendingTodo", false),
                    ),
                )
            }

            val examsArr = obj.optJSONArray("exams") ?: JSONArray()
            val exams = ArrayList<SnapshotExam>(examsArr.length())
            for (i in 0 until examsArr.length()) {
                val e = examsArr.optJSONObject(i) ?: continue
                val startIsoStr = e.optString("startIso")
                val endIsoStr = e.optString("endIso")
                val startEpochMs = if (e.has("startEpochMs") && !e.isNull("startEpochMs")) {
                    e.optLong("startEpochMs")
                } else {
                    parseBeijingIsoEpochMs(startIsoStr)
                }
                val endEpochMs = if (e.has("endEpochMs") && !e.isNull("endEpochMs")) {
                    e.optLong("endEpochMs")
                } else {
                    parseBeijingIsoEpochMs(endIsoStr)
                }
                exams.add(
                    SnapshotExam(
                        id = e.optString("id"),
                        courseName = e.optString("courseName"),
                        startIso = startIsoStr,
                        endIso = endIsoStr,
                        room = e.optString("room"),
                        seat = e.optString("seat"),
                        timeText = e.optString("timeText"),
                        startEpochMs = startEpochMs,
                        endEpochMs = endEpochMs,
                    ),
                )
            }

            val remindersArr = obj.optJSONArray("reminders") ?: JSONArray()
            val reminders = ArrayList<SnapshotReminder>(remindersArr.length())
            for (i in 0 until remindersArr.length()) {
                val r = remindersArr.optJSONObject(i) ?: continue
                reminders.add(
                    SnapshotReminder(
                        id = r.optString("id"),
                        kind = r.optString("kind", "course"),
                        triggerAtEpochMs = r.optLong("triggerAtEpochMs", 0L),
                        title = r.optString("title"),
                        body = r.optString("body"),
                        launchRoute = r.optString("launchRoute", "schedule_day"),
                    ),
                )
            }

            SnapshotPayload(
                semester = obj.optString("semester"),
                semesterStartYear = y,
                semesterStartMonth = m,
                semesterStartDay = d,
                totalWeeks = obj.optInt("totalWeeks", 20).coerceIn(1, 30),
                themeMode = obj.optString("themeMode", "system"),
                seedColorArgb = obj.optInt("seedColorArgb", 0xFF2563EB.toInt()),
                followTheme = obj.optBoolean("followTheme", true),
                liveCourseNotificationEnabled =
                    obj.optBoolean("liveCourseNotificationEnabled", false),
                courses = courses,
                exams = exams,
                reminders = reminders,
            )
        } catch (_: Exception) {
            null
        }
    }

    fun isDarkTheme(context: Context, payload: SnapshotPayload?): Boolean {
        val mode = payload?.themeMode ?: "system"
        return when (mode) {
            "dark" -> true
            "light" -> false
            else -> {
                val nightFlags =
                    context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
                nightFlags == Configuration.UI_MODE_NIGHT_YES
            }
        }
    }

    fun beijingCalendarNow(): Calendar = Calendar.getInstance(BEIJING_TZ, Locale.CHINA)

    fun weekdayChar(context: Context, weekday: Int): String = context.getString(
        when (weekday) {
            1 -> R.string.weekday_1
            2 -> R.string.weekday_2
            3 -> R.string.weekday_3
            4 -> R.string.weekday_4
            5 -> R.string.weekday_5
            6 -> R.string.weekday_6
            else -> R.string.weekday_7
        },
    )

    fun currentWeekAndDay(payload: SnapshotPayload, cal: Calendar = beijingCalendarNow()): Pair<Int, Int> {
        val startCal = Calendar.getInstance(BEIJING_TZ, Locale.CHINA).apply {
            clear()
            set(payload.semesterStartYear, payload.semesterStartMonth - 1, payload.semesterStartDay, 0, 0, 0)
        }
        // Snap start date to Monday.
        val dow = startCal.get(Calendar.DAY_OF_WEEK)
        val mondayShift = if (dow == Calendar.SUNDAY) -6 else (Calendar.MONDAY - dow)
        startCal.add(Calendar.DAY_OF_MONTH, mondayShift)

        val todayMidnight = (cal.clone() as Calendar).apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }

        val diffDays = ((todayMidnight.timeInMillis - startCal.timeInMillis) / 86_400_000L).toInt()
        val targetDow = cal.get(Calendar.DAY_OF_WEEK)
        val weekday = if (targetDow == Calendar.SUNDAY) 7 else targetDow - 1
        if (diffDays < 0) return Pair(1, weekday)
        val week = ((diffDays / 7) + 1).coerceIn(1, payload.totalWeeks)
        return Pair(week, weekday)
    }

    fun coursesForDate(
        payload: SnapshotPayload,
        targetMidnightCal: Calendar,
    ): List<ResolvedOccurrence> {
        val startCal = Calendar.getInstance(BEIJING_TZ, Locale.CHINA).apply {
            clear()
            set(payload.semesterStartYear, payload.semesterStartMonth - 1, payload.semesterStartDay, 0, 0, 0)
        }
        val dow = startCal.get(Calendar.DAY_OF_WEEK)
        val mondayShift = if (dow == Calendar.SUNDAY) -6 else (Calendar.MONDAY - dow)
        startCal.add(Calendar.DAY_OF_MONTH, mondayShift)

        val diffDays = ((targetMidnightCal.timeInMillis - startCal.timeInMillis) / 86_400_000L).toInt()
        if (diffDays < 0 || diffDays >= payload.totalWeeks * 7) return emptyList()
        val week = (diffDays / 7) + 1
        val weekday = (diffDays % 7) + 1

        val matched = payload.courses.filter {
            it.weekday == weekday && it.weeks.contains(week)
        }.sortedWith(
            compareBy<SnapshotCourse>(
                { if (it.startSection == 14) 5.5 else it.startSection.toDouble() },
                { it.endSection },
            ),
        )

        return matched.map { c ->
            val startText = SECTION_STARTS[c.startSection] ?: "08:00"
            val endText = SECTION_ENDS[c.endSection] ?: "09:35"
            val startEpoch = clockOnDateEpochMs(targetMidnightCal, startText)
            val endEpoch = clockOnDateEpochMs(targetMidnightCal, endText)
            ResolvedOccurrence(
                course = c,
                startTimeText = startText,
                endTimeText = endText,
                startEpochMs = startEpoch,
                endEpochMs = endEpoch,
            )
        }
    }

    fun effectiveExamEndEpochMs(exam: SnapshotExam): Long? =
        exam.endEpochMs ?: exam.startEpochMs?.let { it + 2 * 3_600_000L }

    fun examsForDate(
        payload: SnapshotPayload,
        targetMidnightCal: Calendar,
    ): List<ResolvedExamOccurrence> {
        val dayStartMs = targetMidnightCal.timeInMillis
        val dayEndMs = (targetMidnightCal.clone() as Calendar).apply {
            add(Calendar.DAY_OF_MONTH, 1)
        }.timeInMillis

        val matched = payload.exams.filter {
            val startMs = it.startEpochMs
            startMs != null && startMs in dayStartMs until dayEndMs
        }.sortedWith(
            compareBy<SnapshotExam>(
                { it.startEpochMs ?: Long.MAX_VALUE },
                { effectiveExamEndEpochMs(it) ?: Long.MAX_VALUE },
            ),
        )

        return matched.map { exam ->
            val startMs = exam.startEpochMs!!
            val endMs = effectiveExamEndEpochMs(exam)!!
            val endText = exam.endEpochMs?.let { formatClock(it) } ?: ""
            ResolvedExamOccurrence(
                exam = exam,
                startTimeText = formatClock(startMs),
                endTimeText = endText,
                startEpochMs = startMs,
                endEpochMs = endMs,
            )
        }
    }

    fun nextWidgetRefreshEpochMs(payload: SnapshotPayload?, nowMs: Long = System.currentTimeMillis()): Long {
        val cal = beijingCalendarNow().apply { timeInMillis = nowMs }
        val todayMidnight = (cal.clone() as Calendar).apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val tomorrowMidnight = (todayMidnight.clone() as Calendar).apply {
            add(Calendar.DAY_OF_MONTH, 1)
            add(Calendar.SECOND, 5)
        }
        var nextMs = tomorrowMidnight.timeInMillis
        if (payload != null) {
            for (occ in coursesForDate(payload, todayMidnight)) {
                if (payload.liveCourseNotificationEnabled &&
                    occ.startEpochMs <= nowMs &&
                    nowMs < occ.endEpochMs
                ) {
                    nextMs = min(nextMs, nowMs + 5 * 60_000L)
                }
                if (occ.startEpochMs > nowMs + 1000L) {
                    nextMs = min(nextMs, occ.startEpochMs + 1000L)
                }
                if (occ.endEpochMs > nowMs + 1000L) {
                    nextMs = min(nextMs, occ.endEpochMs + 1000L)
                }
            }
            for (exam in payload.exams) {
                val startMs = exam.startEpochMs
                if (startMs != null && startMs > nowMs + 1000L) {
                    nextMs = min(nextMs, startMs + 1000L)
                }
                val endMs = effectiveExamEndEpochMs(exam)
                if (endMs != null && endMs > nowMs + 1000L) {
                    nextMs = min(nextMs, endMs + 1000L)
                }
            }
        }
        return nextMs
    }

    fun wasReminderFired(context: Context, reminderId: String): Boolean {
        val set = context.applicationContext
            .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getStringSet(KEY_FIRED_IDS, emptySet())
            ?: emptySet()
        return set.contains(reminderId)
    }

    fun markReminderFired(context: Context, reminderId: String) {
        val prefs = context.applicationContext
            .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val existing = prefs.getStringSet(KEY_FIRED_IDS, emptySet())?.toMutableSet()
            ?: mutableSetOf()
        if (existing.size > 200) {
            existing.clear()
        }
        existing.add(reminderId)
        prefs.edit().putStringSet(KEY_FIRED_IDS, existing).apply()
    }

    fun formatExamLocation(context: Context, room: String, seat: String): String {
        val cleanRoom = room.trim()
        val rawSeat = seat.trim().removeSuffix("座").trim()
        val cleanSeat = if (rawSeat.isEmpty()) "" else context.getString(R.string.exam_seat, rawSeat)
        return when {
            cleanRoom.isNotEmpty() && cleanSeat.isNotEmpty() -> "$cleanRoom · $cleanSeat"
            cleanRoom.isNotEmpty() -> cleanRoom
            cleanSeat.isNotEmpty() -> cleanSeat
            else -> context.getString(R.string.exam_room_tbd)
        }
    }

    fun examDayDiff(startEpochMs: Long, todayMidnight: Calendar): Int {
        val startCal = (todayMidnight.clone() as Calendar).apply { timeInMillis = startEpochMs }
        val startMidnight = (startCal.clone() as Calendar).apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        return Math.round(
            (startMidnight.timeInMillis - todayMidnight.timeInMillis) / 86_400_000.0,
        ).toInt()
    }

    /**
     * Exam timing aligned to the exam's own Beijing date and clock time, e.g.
     * "明天 09:00" or "6月15日 14:00". Day labels compare calendar dates, not
     * 24-hour spans, so an exam at 09:00 tomorrow reads "明天" even at 20:00 today.
     */
    fun examWhenText(context: Context, exam: SnapshotExam, todayMidnight: Calendar, nowMs: Long): String {
        val startMs = exam.startEpochMs ?: return exam.timeText.ifBlank { context.getString(R.string.exam_time_tbd) }
        val endMs = exam.endEpochMs
        if (startMs <= nowMs && (endMs == null || endMs > nowMs)) return context.getString(R.string.exam_in_progress)

        val startCal = (todayMidnight.clone() as Calendar).apply { timeInMillis = startMs }
        val clock = formatClock(startMs)
        val day = when (examDayDiff(startMs, todayMidnight)) {
            0 -> context.getString(R.string.day_today)
            1 -> context.getString(R.string.day_tomorrow)
            2 -> context.getString(R.string.day_after_tomorrow)
            else -> context.getString(R.string.day_month_date, startCal.get(Calendar.MONTH) + 1, startCal.get(Calendar.DAY_OF_MONTH))
        }
        return "$day $clock"
    }

    private fun formatClock(epochMs: Long): String {
        val cal = Calendar.getInstance(BEIJING_TZ, Locale.CHINA).apply {
            timeInMillis = epochMs
        }
        return String.format(
            Locale.CHINA,
            "%02d:%02d",
            cal.get(Calendar.HOUR_OF_DAY),
            cal.get(Calendar.MINUTE),
        )
    }

    private fun clockOnDateEpochMs(dayMidnight: Calendar, hm: String): Long {
        val parts = hm.split(":")
        val h = parts.getOrNull(0)?.toIntOrNull() ?: 8
        val m = parts.getOrNull(1)?.toIntOrNull() ?: 0
        val cal = (dayMidnight.clone() as Calendar).apply {
            set(Calendar.HOUR_OF_DAY, h)
            set(Calendar.MINUTE, m)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        return cal.timeInMillis
    }

    private fun defaultSemesterStartTriple(): Triple<Int, Int, Int> {
        val now = beijingCalendarNow()
        val year = now.get(Calendar.YEAR)
        val month = now.get(Calendar.MONTH) + 1
        return when {
            month >= 8 -> Triple(year, 9, 1)
            month == 1 -> Triple(year - 1, 9, 1)
            else -> Triple(year, 2, 23)
        }
    }

    private fun parseBeijingIsoEpochMs(iso: String): Long? {
        val trimmed = iso.trim()
        if (trimmed.isBlank()) return null
        return try {
            var body = trimmed
            var offsetMinutes = 8 * 60
            val tzMatch = Regex("""([zZ]|[+-]\d{2}:?\d{2})$""").find(body)
            if (tzMatch != null) {
                val tz = tzMatch.value
                body = body.substring(0, tzMatch.range.first)
                if (tz.equals("Z", ignoreCase = true)) {
                    offsetMinutes = 0
                } else {
                    val sign = if (tz[0] == '-') -1 else 1
                    val digits = tz.substring(1).replace(":", "")
                    val oh = digits.substring(0, 2).toInt()
                    val om = digits.substring(2, 4).toInt()
                    offsetMinutes = sign * (oh * 60 + om)
                }
            }
            val clean = body.substringBefore('.')
            val datePart = clean.substringBefore('T')
            val timePart = clean.substringAfter('T', "00:00:00")
            val dParts = datePart.split('-')
            val tParts = timePart.split(':')
            if (dParts.size < 3) return null
            val cal = Calendar.getInstance(TimeZone.getTimeZone("UTC"), Locale.US).apply {
                clear()
                set(
                    dParts[0].toInt(),
                    dParts[1].toInt() - 1,
                    dParts[2].toInt(),
                    tParts.getOrNull(0)?.toIntOrNull() ?: 0,
                    tParts.getOrNull(1)?.toIntOrNull() ?: 0,
                    tParts.getOrNull(2)?.toIntOrNull() ?: 0,
                )
            }
            cal.timeInMillis - offsetMinutes * 60_000L
        } catch (_: Exception) {
            null
        }
    }
}
