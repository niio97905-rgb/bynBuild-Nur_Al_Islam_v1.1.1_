package com.nurislam.nur_islam

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class PrayerWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val next = render(context, manager, ids)
        schedule(context, next)
    }

    companion object {
        private fun nextPrayer(context: Context): Triple<String, Long, String>? {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val raw = prefs.getString("flutter.widget_prayers", null) ?: return null
            val city = prefs.getString("flutter.widget_city", "") ?: ""
            val now = System.currentTimeMillis()
            for (entry in raw.split(";")) {
                val parts = entry.split("|")
                if (parts.size != 2) continue
                val at = parts[1].toLongOrNull() ?: continue
                if (at > now) return Triple(parts[0], at, city)
            }
            return null
        }

        fun render(context: Context, manager: AppWidgetManager, ids: IntArray): Long? {
            val next = nextPrayer(context)
            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val tap = if (launch != null) PendingIntent.getActivity(
                context, 0, launch, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            ) else null
            for (id in ids) {
                val views = RemoteViews(context.packageName, R.layout.widget_prayer)
                if (tap != null) views.setOnClickPendingIntent(R.id.widget_root, tap)
                if (next == null) {
                    views.setTextViewText(R.id.widget_name, "نور الإسلام")
                    views.setTextViewText(R.id.widget_time, "افتح التطبيق لتحديث المواقيت")
                    views.setViewVisibility(R.id.widget_left, View.GONE)
                    views.setTextViewText(R.id.widget_city, "")
                } else {
                    val (name, at, city) = next
                    views.setTextViewText(R.id.widget_name, name)
                    views.setTextViewText(R.id.widget_time, SimpleDateFormat("HH:mm", Locale.US).format(Date(at)))
                    views.setTextViewText(R.id.widget_city, city)
                    if (Build.VERSION.SDK_INT >= 24) {
                        views.setViewVisibility(R.id.widget_left, View.VISIBLE)
                        val base = SystemClock.elapsedRealtime() + (at - System.currentTimeMillis())
                        views.setChronometerCountDown(R.id.widget_left, true)
                        views.setChronometer(R.id.widget_left, base, null, true)
                    } else {
                        views.setViewVisibility(R.id.widget_left, View.GONE)
                    }
                }
                manager.updateAppWidget(id, views)
            }
            return next?.second
        }

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, PrayerWidget::class.java))
            if (ids.isEmpty()) return
            schedule(context, render(context, manager, ids))
        }

        private fun schedule(context: Context, at: Long?) {
            if (at == null) return
            val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, PrayerWidget::class.java))
            val intent = Intent(context, PrayerWidget::class.java).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            }
            val pending = PendingIntent.getBroadcast(
                context, 77, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            try {
                alarm.set(AlarmManager.RTC, at + 2000, pending)
            } catch (_: Exception) {
            }
        }
    }
}
