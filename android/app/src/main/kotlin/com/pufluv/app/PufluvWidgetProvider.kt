package com.pufluv.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import java.io.File

class PufluvWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            val widgetData = HomeWidgetPlugin.getData(context)
            val views = RemoteViews(context.packageName, R.layout.pufluv_widget_layout)

            // 1. Ambil data dari shared preferences
            val caption = widgetData.getString("partner_caption", null)
            val timeAgo = widgetData.getString("partner_time_ago", null)
            val moodEmoji = widgetData.getString("partner_mood_emoji", null)
            val reactionTag = widgetData.getString("partner_reaction_tag", null)
            val eventTitle = widgetData.getString("nearest_event_title", null)
            val countdownNum = widgetData.getString("nearest_countdown_number", null)
            val countdownLabel = widgetData.getString("nearest_countdown_label", null)
            val imagePath = widgetData.getString("partner_image_path", null)

            // Mood Emoji Badge di kiri atas
            if (!moodEmoji.isNullOrBlank()) {
                views.setTextViewText(R.id.widget_mood_badge, moodEmoji)
                views.setViewVisibility(R.id.widget_mood_badge, View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.widget_mood_badge, View.GONE)
            }

            // Reaksi terakhir pasangan, pill di samping mood
            if (!reactionTag.isNullOrBlank()) {
                views.setTextViewText(R.id.widget_reaction_badge, reactionTag)
                views.setViewVisibility(R.id.widget_reaction_badge, View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.widget_reaction_badge, View.GONE)
            }

            // Update teks caption & waktu
            if (!caption.isNullOrBlank() || !timeAgo.isNullOrBlank()) {
                views.setViewVisibility(R.id.widget_caption_container, View.VISIBLE)
                if (!caption.isNullOrBlank()) {
                    views.setTextViewText(R.id.widget_caption, caption)
                    views.setViewVisibility(R.id.widget_caption, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_caption, View.GONE)
                }

                if (!timeAgo.isNullOrBlank()) {
                    views.setTextViewText(R.id.widget_time_ago, timeAgo)
                    views.setViewVisibility(R.id.widget_time_ago, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_time_ago, View.GONE)
                }
            } else {
                views.setViewVisibility(R.id.widget_caption_container, View.GONE)
            }

            // Update countdown
            if (!countdownNum.isNullOrBlank()) {
                views.setTextViewText(R.id.widget_event_title, eventTitle ?: "HARI PENTING")
                views.setTextViewText(R.id.widget_countdown_number, countdownNum)
                views.setTextViewText(R.id.widget_countdown_label, countdownLabel ?: "hari lagi")
                views.setViewVisibility(R.id.widget_countdown_container, View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.widget_countdown_container, View.GONE)
            }

            // Update foto dari local file path
            var imageLoaded = false
            if (!imagePath.isNullOrBlank()) {
                val imageFile = File(imagePath)
                if (imageFile.exists() && imageFile.canRead()) {
                    try {
                        val options = BitmapFactory.Options().apply {
                            inJustDecodeBounds = true
                        }
                        BitmapFactory.decodeFile(imageFile.absolutePath, options)

                        val maxDim = 400
                        var inSampleSize = 1
                        val (height: Int, width: Int) = options.outHeight to options.outWidth
                        if (height > maxDim || width > maxDim) {
                            val halfHeight: Int = height / 2
                            val halfWidth: Int = width / 2
                            while (halfHeight / inSampleSize >= maxDim || halfWidth / inSampleSize >= maxDim) {
                                inSampleSize *= 2
                            }
                        }

                        val decodeOpts = BitmapFactory.Options().apply {
                            this.inSampleSize = inSampleSize
                            inPreferredConfig = Bitmap.Config.ARGB_8888
                        }
                        val rawBitmap = BitmapFactory.decodeFile(imageFile.absolutePath, decodeOpts)
                        if (rawBitmap != null) {
                            val cornerRadiusPx = rawBitmap.width * (28f / 300f)
                            val roundedBitmap = createRoundedWidgetBitmap(rawBitmap, cornerRadiusPx)
                            rawBitmap.recycle()

                            views.setImageViewBitmap(R.id.widget_image, roundedBitmap)
                            views.setViewVisibility(R.id.widget_image, View.VISIBLE)
                            views.setViewVisibility(R.id.widget_placeholder, View.GONE)
                            views.setViewVisibility(R.id.widget_scrim_overlay, View.GONE)
                            imageLoaded = true
                        }
                    } catch (e: Throwable) {
                        e.printStackTrace()
                    }
                }
            }

            if (!imageLoaded) {
                views.setViewVisibility(R.id.widget_image, View.GONE)
                views.setViewVisibility(R.id.widget_placeholder, View.VISIBLE)
                views.setViewVisibility(R.id.widget_scrim_overlay, View.GONE)
            }

            // Klik widget untuk membuka aplikasi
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

            // Tombol "+ Moment": langsung ke layar ganti moment,
            // tanpa mampir Home dulu (deep link dibaca HomeScreen).
            val momentIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                data = Uri.parse("ourspace://moment-edit")
            }
            val momentPendingIntent = PendingIntent.getActivity(
                context,
                1,
                momentIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(
                R.id.widget_new_moment_button, momentPendingIntent)

            // Tombol reaksi cepat (maks 3 tag pertama pengguna):
            // broadcast latar ke callback Dart, aplikasi tidak dibuka.
            val quickIds = listOf(
                R.id.widget_quick_reaction_1,
                R.id.widget_quick_reaction_2,
                R.id.widget_quick_reaction_3
            )
            for ((index, viewId) in quickIds.withIndex()) {
                val tag = widgetData.getString("my_reaction_tag_${index + 1}", null)
                if (!tag.isNullOrBlank()) {
                    views.setTextViewText(viewId, tag)
                    views.setViewVisibility(viewId, View.VISIBLE)
                    val bgIntent = HomeWidgetBackgroundIntent.getBroadcast(
                        context,
                        Uri.parse(
                            "ourspace://reaction?tag=" + Uri.encode(tag)
                        )
                    )
                    views.setOnClickPendingIntent(viewId, bgIntent)
                } else {
                    views.setViewVisibility(viewId, View.GONE)
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun createRoundedWidgetBitmap(src: Bitmap, cornerRadiusPx: Float): Bitmap {
        val output = Bitmap.createBitmap(src.width, src.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(output)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val rect = Rect(0, 0, src.width, src.height)
        val rectF = RectF(rect)

        // 1. Mask sudut melengkung
        canvas.drawARGB(0, 0, 0, 0)
        paint.color = Color.BLACK
        canvas.drawRoundRect(rectF, cornerRadiusPx, cornerRadiusPx, paint)

        // 2. Gambar foto terpotong sudut
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        canvas.drawBitmap(src, rect, rect, paint)

        // 3. Gradient scrim gelap atas & bawah untuk teks terbaca jelas
        paint.xfermode = null
        val gradient = LinearGradient(
            0f, 0f, 0f, src.height.toFloat(),
            intArrayOf(
                Color.argb(120, 0, 0, 0),  // atas gelap untuk mood badge & countdown
                Color.argb(0, 0, 0, 0),    // tengah transparan
                Color.argb(220, 0, 0, 0)   // bawah gelap untuk caption & waktu
            ),
            floatArrayOf(0f, 0.40f, 1f),
            Shader.TileMode.CLAMP
        )
        paint.shader = gradient
        canvas.drawRoundRect(rectF, cornerRadiusPx, cornerRadiusPx, paint)

        return output
    }
}
