package com.memoryatlas.diary_atlas

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.widget.RemoteViews
import android.app.PendingIntent
import android.content.Intent
import android.view.View
import java.io.File

/**
 * Widget provider for the Memory Atlas home screen widget.
 * Displays a random memory from the diary that changes every hour.
 */
class MemoryWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onEnabled(context: Context) {
        // Called when the first widget is created
    }

    override fun onDisabled(context: Context) {
        // Called when the last widget is removed
    }

    companion object {
        private const val PREFS_NAME = "HomeWidgetPreferences"
        private const val MAX_BITMAP_SIZE = 800

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val views = RemoteViews(context.packageName, R.layout.memory_widget)

            // Get widget data
            val title = prefs.getString("memoryTitle", "No memories yet") ?: "No memories yet"
            val date = prefs.getString("memoryDate", "") ?: ""
            val body = prefs.getString("memoryBody", "") ?: ""
            val moodColor = prefs.getString("memoryMoodColor", "#81B29A") ?: "#81B29A"
            val entryCount = prefs.getInt("entryCount", 0)
            val photoPath = prefs.getString("memoryPhotoPath", "") ?: ""

            // Update text views
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_date, date)
            views.setTextViewText(R.id.widget_body, body)

            if (entryCount > 0) {
                views.setTextViewText(R.id.entry_count, "$entryCount memories")
            } else {
                views.setTextViewText(R.id.entry_count, "Tap to add memories")
            }

            // Set mood color on the indicator
            try {
                val color = Color.parseColor(moodColor)
                views.setInt(R.id.mood_indicator, "setColorFilter", color)
            } catch (e: Exception) {
                // Use default color if parsing fails
            }

            // Handle photo background
            if (photoPath.isNotEmpty()) {
                val photoFile = File(photoPath)
                if (photoFile.exists()) {
                    try {
                        val bitmap = loadScaledBitmap(photoPath, MAX_BITMAP_SIZE)
                        if (bitmap != null) {
                            views.setImageViewBitmap(R.id.widget_photo, bitmap)
                            views.setViewVisibility(R.id.widget_photo, View.VISIBLE)
                            views.setViewVisibility(R.id.photo_overlay, View.VISIBLE)
                        } else {
                            hidePhoto(views)
                        }
                    } catch (e: Exception) {
                        hidePhoto(views)
                    }
                } else {
                    hidePhoto(views)
                }
            } else {
                hidePhoto(views)
            }

            // Create intent to launch app when widget is clicked
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_container, pendingIntent)

            // Update the widget
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun hidePhoto(views: RemoteViews) {
            views.setViewVisibility(R.id.widget_photo, View.GONE)
            views.setViewVisibility(R.id.photo_overlay, View.GONE)
        }

        private fun loadScaledBitmap(path: String, maxSize: Int): Bitmap? {
            return try {
                // First, get image dimensions without loading the full bitmap
                val options = BitmapFactory.Options().apply {
                    inJustDecodeBounds = true
                }
                BitmapFactory.decodeFile(path, options)

                // Calculate sample size for efficient loading
                val width = options.outWidth
                val height = options.outHeight
                var sampleSize = 1

                if (width > maxSize || height > maxSize) {
                    val halfWidth = width / 2
                    val halfHeight = height / 2

                    while ((halfWidth / sampleSize) >= maxSize && (halfHeight / sampleSize) >= maxSize) {
                        sampleSize *= 2
                    }
                }

                // Load the scaled bitmap
                val loadOptions = BitmapFactory.Options().apply {
                    inSampleSize = sampleSize
                }
                BitmapFactory.decodeFile(path, loadOptions)
            } catch (e: Exception) {
                null
            }
        }
    }
}
