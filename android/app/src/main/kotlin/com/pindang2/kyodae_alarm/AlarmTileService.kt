package com.pindang2.kyodae_alarm

import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import android.content.Intent
import android.content.Context
import android.os.Build
import androidx.annotation.RequiresApi

@RequiresApi(Build.VERSION_CODES.N)
class AlarmTileService : TileService() {

    override fun onStartListening() {
        super.onStartListening()
        updateTile()
    }

    override fun onClick() {
        super.onClick()
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val isAlarmSet = prefs.getBoolean("flutter.isAlarmSet", false)
        
        val newState = !isAlarmSet
        val editor = prefs.edit()
        editor.putBoolean("flutter.isAlarmSet", newState)
        
        if (newState) {
            // 다음 29분 계산 (Kotlin 로직)
            val now = java.util.Calendar.getInstance()
            val target = java.util.Calendar.getInstance().apply {
                set(java.util.Calendar.MINUTE, 29)
                set(java.util.Calendar.SECOND, 0)
                set(java.util.Calendar.MILLISECOND, 0)
            }
            if (target.before(now) || target.equals(now)) {
                target.add(java.util.Calendar.HOUR_OF_DAY, 1)
            }
            editor.putLong("flutter.nextAlarmTime", target.timeInMillis)
            
            // 실제 알람 스케줄링은 Flutter 앱이 켜질 때 처리되거나, 
            // 여기서 직접 AlarmManager를 호출해야 함. 
            // 일단 UI 동기화를 위해 값만 저장.
        }
        editor.apply()

        // 홈 화면 위젯 업데이트 트리거
        val widgetIntent = Intent(this, AlarmWidgetProvider::class.java)
        widgetIntent.action = android.appwidget.AppWidgetManager.ACTION_APPWIDGET_UPDATE
        val ids = android.appwidget.AppWidgetManager.getInstance(application).getAppWidgetIds(
            android.content.ComponentName(application, AlarmWidgetProvider::class.java)
        )
        widgetIntent.putExtra(android.appwidget.AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        sendBroadcast(widgetIntent)

        updateTile()
    }

    private fun updateTile() {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val isAlarmSet = prefs.getBoolean("flutter.isAlarmSet", false)
        val nextAlarmTime = prefs.getLong("flutter.nextAlarmTime", 0)
        
        val tile = qsTile
        if (isAlarmSet && nextAlarmTime > 0) {
            tile.state = Tile.STATE_ACTIVE
            val sdf = java.text.SimpleDateFormat("HH:mm", java.util.Locale.getDefault())
            tile.label = "다음 알람: ${sdf.format(java.util.Date(nextAlarmTime))}"
        } else {
            tile.state = Tile.STATE_INACTIVE
            tile.label = "교대 알람 Off"
        }
        tile.updateTile()
    }
}
