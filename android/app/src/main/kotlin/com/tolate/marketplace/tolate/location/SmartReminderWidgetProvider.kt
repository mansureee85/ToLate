package com.tolate.marketplace.tolate.location

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import com.tolate.marketplace.tolate.MainActivity
import com.tolate.marketplace.tolate.R

class SmartReminderWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (widgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, widgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_QUICK_COMPLETE) {
            val taskId = intent.getStringExtra(EXTRA_TASK_ID) ?: return
            LocationZoneStore.completeSingleTask(context, taskId)
            refreshAll(context)
        }
    }

    companion object {
        const val ACTION_QUICK_COMPLETE = "com.tolate.marketplace.tolate.WIDGET_QUICK_COMPLETE"
        const val EXTRA_TASK_ID = "task_id"

        fun refreshAll(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, SmartReminderWidgetProvider::class.java))
            for (id in ids) updateWidget(context, mgr, id)
        }

        private fun updateWidget(context: Context, mgr: AppWidgetManager, widgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.smart_reminder_widget)
            val pending = LocationZoneStore.loadAllTasks(context).filter { !it.isCompleted && !it.isHandedOver }

            views.setTextViewText(R.id.widget_count, "${pending.size}টি বাকি")

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPi = PendingIntent.getActivity(
                context, 8801, openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_add_btn, openPi)
            views.setOnClickPendingIntent(R.id.widget_header, openPi)

            val rowIds = listOf(
                Triple(R.id.widget_row_1, R.id.widget_task_1, R.id.widget_done_1),
                Triple(R.id.widget_row_2, R.id.widget_task_2, R.id.widget_done_2),
                Triple(R.id.widget_row_3, R.id.widget_task_3, R.id.widget_done_3)
            )

            if (pending.isEmpty()) {
                views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
                for ((rowId, _, _) in rowIds) views.setViewVisibility(rowId, View.GONE)
            } else {
                views.setViewVisibility(R.id.widget_empty, View.GONE)
                for (i in rowIds.indices) {
                    val (rowId, textId, doneId) = rowIds[i]
                    if (i < pending.size) {
                        val task = pending[i]
                        views.setViewVisibility(rowId, View.VISIBLE)
                        val prefix = if (task.priority == "urgent" || task.isEscalated) "🔴 " else "• "
                        views.setTextViewText(textId, "$prefix${task.title}")
                        val doneIntent = Intent(context, SmartReminderWidgetProvider::class.java).apply {
                            action = ACTION_QUICK_COMPLETE
                            putExtra(EXTRA_TASK_ID, task.id)
                        }
                        val donePi = PendingIntent.getBroadcast(
                            context, 8810 + i, doneIntent,
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                        )
                        views.setOnClickPendingIntent(doneId, donePi)
                    } else {
                        views.setViewVisibility(rowId, View.GONE)
                    }
                }
            }
            mgr.updateAppWidget(widgetId, views)
        }
    }
}
