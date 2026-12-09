package com.njustschedule.njust_schedule.widget

import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import com.njustschedule.njust_schedule.R

class TodayListWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return TodayListRemoteViewsFactory(applicationContext)
    }
}

private class TodayListRemoteViewsFactory(
    private val appContext: Context,
) : RemoteViewsService.RemoteViewsFactory {

    @Volatile
    private var items: List<TodayAgendaItem> = emptyList()

    @Volatile
    private var isDark: Boolean = false

    @Volatile
    private var nowMs: Long = 0L

    @Volatile
    private var primaryText: Int = 0xFF0F172A.toInt()

    @Volatile
    private var secondaryText: Int = 0xFF475569.toInt()

    @Volatile
    private var examAccent: Int = 0xFFDC2626.toInt()

    @Volatile
    private var accentColor: Int = 0xFF1D4ED8.toInt()

    override fun onCreate() {
        onDataSetChanged()
    }

    override fun onDataSetChanged() {
        val context = AppLocale.localized(appContext)
        val payload = WidgetSnapshotStore.loadPayload(context)
        val dark = WidgetSnapshotStore.isDarkTheme(context, payload)
        isDark = dark
        primaryText = if (dark) 0xFFF1F5F9.toInt() else 0xFF0F172A.toInt()
        secondaryText = if (dark) 0xFF94A3B8.toInt() else 0xFF475569.toInt()
        examAccent = if (dark) 0xFFFCA5A5.toInt() else 0xFFDC2626.toInt()
        accentColor = if (payload?.followTheme == true) {
            TodayListWidgetProvider.blendAccentForTheme(payload.seedColorArgb, dark)
        } else {
            if (dark) 0xFF93C5FD.toInt() else 0xFF1D4ED8.toInt()
        }

        if (payload == null) {
            items = emptyList()
            nowMs = 0L
            return
        }

        val nowCal = WidgetSnapshotStore.beijingCalendarNow()
        nowMs = nowCal.timeInMillis
        val agenda = TodayListWidgetProvider.computeTodayAgenda(context, payload, nowCal)
        items = agenda.displayList
    }

    override fun onDestroy() {
        items = emptyList()
    }

    override fun getCount(): Int = items.size

    override fun getViewAt(position: Int): RemoteViews? {
        val list = items
        if (position < 0 || position >= list.size) return null
        val item = list[position]
        val context = AppLocale.localized(appContext)
        val row = RemoteViews(context.packageName, R.layout.widget_today_list_item)

        val rowBg = if (item.isExam) {
            if (isDark) R.drawable.widget_exam_item_dark else R.drawable.widget_exam_item_light
        } else {
            if (isDark) R.drawable.widget_item_dark else R.drawable.widget_item_light
        }
        row.setInt(R.id.ll_item_root, "setBackgroundResource", rowBg)

        val currentNowMs = nowMs
        val isEnded = item.endEpochMs <= currentNowMs
        val isOngoing = item.startEpochMs <= currentNowMs && item.endEpochMs > currentNowMs
        val timeStr = if (isOngoing) {
            if (item.isExam) context.getString(R.string.w_in_exam) else context.getString(R.string.w_in_class)
        } else {
            item.startTimeText
        }

        row.setTextViewText(R.id.tv_item_time, timeStr)
        row.setTextColor(
            R.id.tv_item_time,
            when {
                isEnded -> secondaryText
                item.isExam -> examAccent
                else -> accentColor
            },
        )
        row.setTextViewText(R.id.tv_item_name, item.title)
        row.setTextColor(
            R.id.tv_item_name,
            if (isEnded) secondaryText else primaryText,
        )
        row.setTextViewText(R.id.tv_item_room, item.location)
        row.setTextColor(R.id.tv_item_room, secondaryText)

        row.setOnClickFillInIntent(
            R.id.ll_item_root,
            Intent().putExtra(WidgetUpdater.EXTRA_LAUNCH_ROUTE, item.launchRoute),
        )
        return row
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount(): Int = 1

    override fun getItemId(position: Int): Long {
        val list = items
        if (position < 0 || position >= list.size) return position.toLong()
        val item = list[position]
        return ((position.toLong() shl 32) xor (item.title.hashCode().toLong() and 0xFFFFFFFFL))
    }

    override fun hasStableIds(): Boolean = true
}
