package com.njustschedule.njust_schedule.files

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors
import kotlin.math.roundToInt
import kotlin.math.sqrt

/** Draws the pages of a local PDF file. */
class PdfPages(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "com.junjie.jjyylesson/pdf"
        private const val JPEG_QUALITY = 90

        /** These keep a very long page from filling the memory. */
        private const val MAX_PIXELS = 12_000_000.0
        private const val MAX_SIDE = 8192.0

        /** The system draws one page at a time. */
        private val executor = Executors.newSingleThreadExecutor()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")
        if (path.isNullOrBlank()) {
            result.error("INVALID_ARGS", "Missing path", null)
            return
        }
        when (call.method) {
            "open" -> answer(result) { read(path, ::sizesOf) }

            "render" -> {
                val page = call.argument<Int>("page")
                val width = call.argument<Int>("width")
                if (page == null || width == null || width <= 0) {
                    result.error("INVALID_ARGS", "Missing page or width", null)
                    return
                }
                answer(result) { read(path) { render(it, page, width) } }
            }

            else -> result.notImplemented()
        }
    }

    private fun answer(result: MethodChannel.Result, work: () -> Any) {
        executor.execute {
            val answer = runCatching(work)
            activity.runOnUiThread {
                answer.fold(
                    { result.success(it) },
                    { result.error("PDF_FAILED", it.javaClass.simpleName, null) },
                )
            }
        }
    }

    private fun <T> read(path: String, use: (PdfRenderer) -> T): T {
        val file = ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY)
        // The renderer only takes over the file once it has been made.
        val renderer = try {
            PdfRenderer(file)
        } catch (e: Throwable) {
            file.close()
            throw e
        }
        return renderer.use(use)
    }

    /** Width and height of each page, one after the other. */
    private fun sizesOf(renderer: PdfRenderer): List<Double> =
        (0 until renderer.pageCount).flatMap { index ->
            renderer.openPage(index).use { listOf(it.width.toDouble(), it.height.toDouble()) }
        }

    private fun render(renderer: PdfRenderer, index: Int, width: Int): ByteArray =
        renderer.openPage(index).use { page ->
            val pageWidth = page.width.toDouble()
            val pageHeight = page.height.toDouble()
            require(pageWidth > 0 && pageHeight > 0) { "Empty page" }
            val scale = minOf(
                width / pageWidth,
                sqrt(MAX_PIXELS / (pageWidth * pageHeight)),
                MAX_SIDE / maxOf(pageWidth, pageHeight),
            )
            val bitmap = Bitmap.createBitmap(
                (pageWidth * scale).roundToInt().coerceAtLeast(1),
                (pageHeight * scale).roundToInt().coerceAtLeast(1),
                Bitmap.Config.ARGB_8888,
            )
            try {
                // Pages are transparent where nothing is printed.
                bitmap.eraseColor(Color.WHITE)
                page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                ByteArrayOutputStream().use { output ->
                    check(bitmap.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, output))
                    output.toByteArray()
                }
            } finally {
                bitmap.recycle()
            }
        }
}
