package com.pindang2.kyodae_alarm

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import com.pindang2.kyodae_alarm.kyodae_alarm.R

class AlarmWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_layout).apply {
                val isAlarmSet = widgetData.getBoolean("isAlarmSet", false)
                val nextAlarmTime = widgetData.getString("nextAlarmTime", "")
                
                if (isAlarmSet && !nextAlarmTime.isNullOrEmpty()) {
                    setTextViewText(R.id.widget_status, "다음 알람: $nextAlarmTime")
                } else {
                    setTextViewText(R.id.widget_status, "상태: 꺼짐")
                }
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
