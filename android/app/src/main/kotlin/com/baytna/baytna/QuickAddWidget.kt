package com.baytna.baytna

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin

/** Responsive quick-add widget for Samsung/Android launchers. */
class QuickAddWidget : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId, null)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        updateWidget(context, appWidgetManager, appWidgetId, newOptions)
    }

    private fun updateWidget(
        context: Context,
        manager: AppWidgetManager,
        appWidgetId: Int,
        options: Bundle?
    ) {
        val actualOptions = options ?: manager.getAppWidgetOptions(appWidgetId)
        val minWidth = actualOptions.getInt(
            AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH,
            110
        )
        val minHeight = actualOptions.getInt(
            AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT,
            110
        )
        val layout = chooseLayout(minWidth, minHeight)
        val views = RemoteViews(context.packageName, layout)

        if (layout != R.layout.widget_quick_add_compact) {
            val data = HomeWidgetPlugin.getData(context)
            val pendingCount = data.getInt("pending_tx_count", 0)
            val label = if (pendingCount > 0) {
                "إضافة معاملة ($pendingCount معلقة)"
            } else {
                context.getString(R.string.widget_add_tx)
            }
            views.setTextViewText(R.id.widget_label, label)
        }

        val pendingIntent = pendingIntentForAddTx(context)
        views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
        views.setOnClickPendingIntent(R.id.widget_add_button, pendingIntent)
        manager.updateAppWidget(appWidgetId, views)
    }

    private fun chooseLayout(minWidth: Int, minHeight: Int): Int {
        // Android reports widget dimensions in dp. Keep the compact layout
        // free of text so it remains usable at 1x1 on Samsung launchers.
        if (minWidth < 100 || minHeight < 75) {
            return R.layout.widget_quick_add_compact
        }
        if (minWidth >= minHeight * 1.4) {
            return R.layout.widget_quick_add_horizontal
        }
        return R.layout.widget_quick_add
    }

    companion object {
        fun pendingIntentForAddTx(context: Context): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                action = Intent.ACTION_VIEW
                data = Uri.parse("io.baytna.app://add-tx")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            return PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, QuickAddWidget::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isNotEmpty()) {
                val intent = Intent(context, QuickAddWidget::class.java).apply {
                    action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                }
                context.sendBroadcast(intent)
            }
        }
    }
}
