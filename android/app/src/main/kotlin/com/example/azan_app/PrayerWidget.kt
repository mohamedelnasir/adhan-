package com.example.azan_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.SystemClock
import android.text.format.DateFormat
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Date

class PrayerWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
        val now = System.currentTimeMillis()
        val next = data.getString("schedule", "")!!.split(";")
            .map { it.split("|") }
            .firstOrNull { it.size == 2 && it[1].toLong() > now }
        val views = RemoteViews(context.packageName, R.layout.prayer_widget)
        if (next == null) {
            views.setTextViewText(R.id.title, "Open the app to update")
            views.setChronometer(R.id.left, SystemClock.elapsedRealtime(), null, false)
        } else {
            val at = next[1].toLong()
            val time = DateFormat.getTimeFormat(context).format(Date(at))
            views.setTextViewText(R.id.title, "${next[0]}  $time")
            views.setChronometerCountDown(R.id.left, true)
            views.setChronometer(R.id.left, SystemClock.elapsedRealtime() + at - now, null, true)
            refreshAt(context, ids, at + 1000)
        }
        ids.forEach { manager.updateAppWidget(it, views) }
    }

    private fun refreshAt(context: Context, ids: IntArray, at: Long) {
        val intent = Intent(context, PrayerWidget::class.java)
            .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        val pending = PendingIntent.getBroadcast(context, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        if (Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()) {
            alarms.setExact(AlarmManager.RTC, at, pending)
        } else {
            alarms.set(AlarmManager.RTC, at, pending)
        }
    }
}
