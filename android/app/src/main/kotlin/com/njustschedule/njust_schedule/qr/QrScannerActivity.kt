package com.njustschedule.njust_schedule.qr

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.net.Uri
import android.os.Bundle
import android.os.SystemClock
import android.util.Size
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.Camera
import androidx.camera.core.CameraSelector
import androidx.camera.core.FocusMeteringAction
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.Preview
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.LuminanceSource
import com.google.zxing.MultiFormatReader
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.RGBLuminanceSource
import com.google.zxing.common.GlobalHistogramBinarizer
import com.google.zxing.common.HybridBinarizer
import com.njustschedule.njust_schedule.R
import com.njustschedule.njust_schedule.widget.AppLocale
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.roundToInt

/**
 * Lightweight native CameraX + ZXing QR scanner supporting high-resolution
 * live camera preview, tap-to-focus, and multi-pass gallery QR decoding.
 */
class QrScannerActivity : ComponentActivity() {
    override fun attachBaseContext(newBase: Context) {
        super.attachBaseContext(AppLocale.localized(newBase))
    }

    private lateinit var previewView: PreviewView
    private lateinit var statusLabel: TextView
    private var boundCamera: Camera? = null
    private val decodeExecutor = Executors.newSingleThreadExecutor()
    private val delivered = AtomicBoolean(false)
    @Volatile
    private var lastNonPeerHintAt = 0L

    private val qrCameraHints = mapOf(
        DecodeHintType.POSSIBLE_FORMATS to listOf(BarcodeFormat.QR_CODE),
        DecodeHintType.TRY_HARDER to true,
        DecodeHintType.CHARACTER_SET to "UTF-8",
    )

    private val qrGalleryHints = mapOf(
        DecodeHintType.POSSIBLE_FORMATS to listOf(BarcodeFormat.QR_CODE),
        DecodeHintType.TRY_HARDER to true,
        DecodeHintType.CHARACTER_SET to "UTF-8",
        DecodeHintType.ALSO_INVERTED to true,
    )

    private val permissionLauncher =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
            if (granted) {
                startCamera()
            } else {
                statusLabel.text = getString(R.string.qr_no_camera_perm)
            }
        }

    private val galleryLauncher =
        registerForActivityResult(ActivityResultContracts.GetContent()) { uri: Uri? ->
            if (uri != null) {
                statusLabel.text = getString(R.string.qr_parsing)
                decodeExecutor.execute {
                    decodeFromGalleryUri(uri)
                }
            }
        }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).roundToInt()

    private fun dpF(value: Float): Float = value * resources.displayMetrics.density

    private fun pillBackground(
        fillColor: Int,
        cornerRadiusDp: Float,
        strokeColor: Int? = null,
    ): RippleDrawable {
        val shape = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = dpF(cornerRadiusDp)
            setColor(fillColor)
            if (strokeColor != null) {
                setStroke(dp(1), strokeColor)
            }
        }
        return RippleDrawable(ColorStateList.valueOf(0x33FFFFFF), shape, shape)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        WindowCompat.setDecorFitsSystemWindows(window, false)
        WindowInsetsControllerCompat(window, window.decorView).apply {
            isAppearanceLightStatusBars = false
            isAppearanceLightNavigationBars = false
        }

        val root = FrameLayout(this).apply {
            setBackgroundColor(Color.BLACK)
        }

        previewView = PreviewView(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            )
            scaleType = PreviewView.ScaleType.FILL_CENTER
            setOnTouchListener { view, event ->
                when (event.actionMasked) {
                    MotionEvent.ACTION_DOWN -> true
                    MotionEvent.ACTION_UP -> {
                        view.performClick()
                        focusAt(event.x, event.y)
                        true
                    }
                    else -> false
                }
            }
        }
        root.addView(previewView)
        root.addView(ScanReticleOverlay(this, dpF(3f), dpF(16f)))

        val topBar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setBackgroundColor(0x99000000.toInt())
            setPadding(dp(16), dp(12), dp(16), dp(12))
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.TOP,
            )
        }
        val backBtn = Button(this).apply {
            text = getString(R.string.qr_close)
            isAllCaps = false
            stateListAnimator = null
            textSize = 14f
            setTextColor(Color.WHITE)
            background = pillBackground(
                fillColor = 0x33FFFFFF,
                cornerRadiusDp = 20f,
                strokeColor = 0x40FFFFFF,
            )
            setPadding(dp(16), dp(8), dp(16), dp(8))
            minHeight = 0
            minimumHeight = 0
            setOnClickListener {
                setResult(Activity.RESULT_CANCELED)
                finish()
            }
        }
        val titleView = TextView(this).apply {
            text = getString(R.string.qr_title)
            setTextColor(Color.WHITE)
            textSize = 17f
            setPadding(dp(14), 0, 0, 0)
        }
        topBar.addView(backBtn)
        topBar.addView(titleView)
        root.addView(topBar)

        val bottomBar = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setBackgroundColor(0xAA000000.toInt())
            setPadding(dp(20), dp(16), dp(20), dp(20))
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.BOTTOM,
            )
        }
        statusLabel = TextView(this).apply {
            text = getString(R.string.qr_hint)
            setTextColor(0xFFE5E7EB.toInt())
            textSize = 13f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(12))
        }
        val galleryBtn = Button(this).apply {
            text = getString(R.string.qr_pick)
            isAllCaps = false
            stateListAnimator = null
            textSize = 14f
            setTextColor(Color.WHITE)
            background = pillBackground(
                fillColor = 0xFF0284C7.toInt(),
                cornerRadiusDp = 24f,
            )
            setPadding(dp(24), dp(12), dp(24), dp(12))
            minHeight = 0
            minimumHeight = 0
            setOnClickListener {
                galleryLauncher.launch("image/*")
            }
        }
        bottomBar.addView(statusLabel)
        bottomBar.addView(galleryBtn)
        root.addView(bottomBar)

        ViewCompat.setOnApplyWindowInsetsListener(root) { _, windowInsets ->
            val insets = windowInsets.getInsets(
                WindowInsetsCompat.Type.systemBars() or
                    WindowInsetsCompat.Type.displayCutout(),
            )
            topBar.setPadding(
                dp(16) + insets.left,
                dp(12) + insets.top,
                dp(16) + insets.right,
                dp(12),
            )
            bottomBar.setPadding(
                dp(20) + insets.left,
                dp(16),
                dp(20) + insets.right,
                dp(20) + insets.bottom,
            )
            windowInsets
        }

        setContentView(root)
        ViewCompat.requestApplyInsets(root)

        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            startCamera()
        } else {
            permissionLauncher.launch(Manifest.permission.CAMERA)
        }
    }

    private fun focusAt(x: Float, y: Float) {
        val camera = boundCamera ?: return
        if (previewView.width <= 0 || previewView.height <= 0) return
        val point = previewView.meteringPointFactory.createPoint(x, y)
        val action = FocusMeteringAction.Builder(
            point,
            FocusMeteringAction.FLAG_AF or FocusMeteringAction.FLAG_AE,
        )
            .setAutoCancelDuration(3, TimeUnit.SECONDS)
            .build()
        try {
            camera.cameraControl.startFocusAndMetering(action)
        } catch (_: Throwable) {
        }
    }

    private fun startCamera() {
        val future = ProcessCameraProvider.getInstance(this)
        future.addListener(
            {
                try {
                    val provider = future.get()
                    val preview = Preview.Builder().build().apply {
                        setSurfaceProvider(previewView.surfaceProvider)
                    }
                    val cameraReader = MultiFormatReader().apply {
                        setHints(qrCameraHints)
                    }
                    val resolutionSelector = ResolutionSelector.Builder()
                        .setResolutionStrategy(
                            ResolutionStrategy(
                                Size(1920, 1080),
                                ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER,
                            ),
                        )
                        .build()
                    val analysis = ImageAnalysis.Builder()
                        .setResolutionSelector(resolutionSelector)
                        .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                        .build()
                    analysis.setAnalyzer(decodeExecutor) { image ->
                        if (delivered.get()) {
                            image.close()
                            return@setAnalyzer
                        }
                        try {
                            val plane = image.planes.firstOrNull() ?: return@setAnalyzer
                            val buffer = plane.buffer
                            val imgW = image.width
                            val imgH = image.height
                            val yBytes: ByteArray
                            val dataWidth: Int
                            if (plane.pixelStride == 1) {
                                yBytes = ByteArray(buffer.remaining())
                                buffer.get(yBytes)
                                dataWidth = plane.rowStride
                            } else {
                                yBytes = ByteArray(imgW * imgH)
                                val rowStride = plane.rowStride
                                val pixelStride = plane.pixelStride
                                val rowBuf = ByteArray(rowStride)
                                for (row in 0 until imgH) {
                                    val toRead = minOf(rowStride, buffer.remaining())
                                    if (toRead <= 0) break
                                    buffer.get(rowBuf, 0, toRead)
                                    val dstOffset = row * imgW
                                    for (col in 0 until imgW) {
                                        val srcIdx = col * pixelStride
                                        if (srcIdx < toRead) {
                                            yBytes[dstOffset + col] = rowBuf[srcIdx]
                                        }
                                    }
                                }
                                dataWidth = imgW
                            }

                            val validW = imgW.coerceAtMost(dataWidth)
                            val text = decodeCameraFrame(
                                yBytes = yBytes,
                                rowStride = dataWidth,
                                validW = validW,
                                imgH = imgH,
                                reader = cameraReader,
                            )
                            if (text != null) {
                                if (PEER_TOKEN_REGEX.containsMatchIn(text)) {
                                    deliverResult(text)
                                } else {
                                    val now = SystemClock.elapsedRealtime()
                                    if (now - lastNonPeerHintAt >= 1500L) {
                                        lastNonPeerHintAt = now
                                        updateStatusOnUi(getString(R.string.qr_not_peer_code))
                                    }
                                }
                            }
                        } catch (_: Throwable) {
                            // Frame had no readable QR.
                        } finally {
                            cameraReader.reset()
                            image.close()
                        }
                    }

                    provider.unbindAll()
                    boundCamera = provider.bindToLifecycle(
                        this,
                        CameraSelector.DEFAULT_BACK_CAMERA,
                        preview,
                        analysis,
                    )
                    previewView.post {
                        if (previewView.width > 0 && previewView.height > 0) {
                            focusAt(previewView.width / 2f, previewView.height / 2f)
                        }
                    }
                } catch (_: Throwable) {
                    runOnUiThread {
                        statusLabel.text = getString(R.string.qr_camera_failed)
                    }
                }
            },
            ContextCompat.getMainExecutor(this),
        )
    }

    private fun decodeCameraFrame(
        yBytes: ByteArray,
        rowStride: Int,
        validW: Int,
        imgH: Int,
        reader: MultiFormatReader,
    ): String? {
        if (validW <= 0 || imgH <= 0) return null
        val minDim = minOf(validW, imgH)
        val cropSize = (minDim * 0.78f).toInt().coerceAtLeast(1).coerceAtMost(minDim)
        val cropLeft = (validW - cropSize) / 2
        val cropTop = (imgH - cropSize) / 2

        val centerSource = PlanarYUVLuminanceSource(
            yBytes,
            rowStride,
            imgH,
            cropLeft,
            cropTop,
            cropSize,
            cropSize,
            false,
        )
        tryDecodeWithReader(centerSource, useHybrid = true, reader = reader)?.let { return it }

        val fullSource = PlanarYUVLuminanceSource(
            yBytes,
            rowStride,
            imgH,
            0,
            0,
            validW,
            imgH,
            false,
        )
        tryDecodeWithReader(fullSource, useHybrid = true, reader = reader)?.let { return it }

        return tryDecodeWithReader(centerSource, useHybrid = false, reader = reader)
    }

    private fun tryDecodeWithReader(
        source: LuminanceSource,
        useHybrid: Boolean,
        reader: MultiFormatReader,
    ): String? {
        return try {
            val binarizer = if (useHybrid) {
                HybridBinarizer(source)
            } else {
                GlobalHistogramBinarizer(source)
            }
            val text = reader.decodeWithState(BinaryBitmap(binarizer))?.text?.trim().orEmpty()
            text.ifEmpty { null }
        } catch (_: Throwable) {
            null
        } finally {
            reader.reset()
        }
    }

    private fun computeSampleSize(
        width: Int,
        height: Int,
        maxDim: Int = 3600,
        maxPixels: Long = 6_000_000L,
    ): Int {
        var sample = 1
        var w = width
        var h = height
        while (w > maxDim || h > maxDim || w.toLong() * h.toLong() > maxPixels) {
            w /= 2
            h /= 2
            sample *= 2
        }
        return sample.coerceAtLeast(1)
    }

    private fun decodeGalleryBitmap(
        bitmap: Bitmap,
        reader: MultiFormatReader,
    ): String? {
        tryDecodeBitmapRegions(bitmap, reader)?.let { return it }

        val w = bitmap.width
        val h = bitmap.height
        if (maxOf(w, h) > 1600) {
            var halfBitmap: Bitmap? = null
            try {
                halfBitmap = Bitmap.createScaledBitmap(
                    bitmap,
                    (w / 2).coerceAtLeast(1),
                    (h / 2).coerceAtLeast(1),
                    true,
                )
                tryDecodeBitmapRegions(halfBitmap, reader)?.let { return it }
            } catch (_: Throwable) {
            } finally {
                if (halfBitmap != null && halfBitmap !== bitmap) {
                    try {
                        halfBitmap.recycle()
                    } catch (_: Throwable) {
                    }
                }
            }
        }
        return null
    }

    private fun tryDecodeBitmapRegions(
        bitmap: Bitmap,
        reader: MultiFormatReader,
    ): String? {
        val w = bitmap.width
        val h = bitmap.height
        if (w <= 0 || h <= 0) return null
        val pixels = IntArray(w * h)
        bitmap.getPixels(pixels, 0, w, 0, 0, w, h)
        val fullSource = RGBLuminanceSource(w, h, pixels)

        val regions = buildList {
            add(intArrayOf(0, 0, w, h))
            if (w >= 96 && h >= 96) {
                add(intArrayOf(w / 8, h / 8, w * 3 / 4, h * 3 / 4))
                add(intArrayOf(0, h / 4, w, h * 3 / 4))
                add(intArrayOf(0, 0, w, h * 3 / 4))
            }
        }

        for ((index, rect) in regions.withIndex()) {
            val left = rect[0]
            val top = rect[1]
            val rw = rect[2]
            val rh = rect[3]
            if (rw < 64 || rh < 64) {
                if (index > 0) continue
            }
            val src: LuminanceSource = if (index == 0) {
                fullSource
            } else {
                fullSource.crop(left, top, rw, rh)
            }
            tryDecodeWithReader(src, useHybrid = true, reader = reader)?.let { return it }
            tryDecodeWithReader(src, useHybrid = false, reader = reader)?.let { return it }
        }
        return null
    }

    private fun decodeFromGalleryUri(uri: Uri) {
        var bitmap: Bitmap? = null
        val galleryReader = MultiFormatReader().apply { setHints(qrGalleryHints) }
        try {
            val boundsOpts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, boundsOpts)
            }
            if (boundsOpts.outWidth <= 0 || boundsOpts.outHeight <= 0) {
                updateStatusOnUi(getString(R.string.qr_read_failed))
                return
            }

            var sampleSize = computeSampleSize(boundsOpts.outWidth, boundsOpts.outHeight)
            while (sampleSize <= 16) {
                val sampleOpts = BitmapFactory.Options().apply {
                    inSampleSize = sampleSize
                    inPreferredConfig = Bitmap.Config.ARGB_8888
                }
                try {
                    bitmap = contentResolver.openInputStream(uri)?.use { stream ->
                        BitmapFactory.decodeStream(stream, null, sampleOpts)
                    }
                    break
                } catch (_: OutOfMemoryError) {
                    bitmap = null
                    sampleSize *= 2
                }
            }

            val loaded = bitmap
            if (loaded == null) {
                updateStatusOnUi(getString(R.string.qr_read_failed))
                return
            }

            val decoded = decodeGalleryBitmap(loaded, galleryReader)
            if (decoded == null || decoded.isEmpty()) {
                updateStatusOnUi(getString(R.string.qr_not_found))
            } else if (PEER_TOKEN_REGEX.containsMatchIn(decoded)) {
                deliverResult(decoded)
            } else {
                updateStatusOnUi(getString(R.string.qr_not_peer_code))
            }
        } catch (_: Throwable) {
            updateStatusOnUi(getString(R.string.qr_not_found))
        } finally {
            galleryReader.reset()
            try {
                bitmap?.recycle()
            } catch (_: Throwable) {
            }
        }
    }

    private fun updateStatusOnUi(msg: String) {
        runOnUiThread {
            if (!isFinishing && !isDestroyed) {
                statusLabel.text = msg
            }
        }
    }

    private fun deliverResult(qrText: String) {
        if (!delivered.compareAndSet(false, true)) return
        runOnUiThread {
            setResult(Activity.RESULT_OK, Intent().putExtra(EXTRA_QR_TEXT, qrText))
            finish()
        }
    }

    override fun onDestroy() {
        decodeExecutor.shutdownNow()
        super.onDestroy()
    }

    private class ScanReticleOverlay(
        context: Context,
        strokeWidthPx: Float,
        private val cornerRadiusPx: Float,
    ) : View(context) {
        private val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFF38BDF8.toInt()
            style = Paint.Style.STROKE
            strokeWidth = strokeWidthPx
        }
        private val dimPaint = Paint().apply {
            color = 0x55000000
        }

        override fun onDraw(canvas: Canvas) {
            super.onDraw(canvas)
            val size = (width.coerceAtMost(height) * 0.65f)
            val left = (width - size) / 2f
            val top = (height - size) / 2f
            val right = left + size
            val bottom = top + size
            canvas.drawRect(0f, 0f, width.toFloat(), top, dimPaint)
            canvas.drawRect(0f, bottom, width.toFloat(), height.toFloat(), dimPaint)
            canvas.drawRect(0f, top, left, bottom, dimPaint)
            canvas.drawRect(right, top, width.toFloat(), bottom, dimPaint)
            canvas.drawRoundRect(left, top, right, bottom, cornerRadiusPx, cornerRadiusPx, borderPaint)
        }
    }

    companion object {
        const val EXTRA_QR_TEXT = "qr_text"
        private val PEER_TOKEN_REGEX = Regex("""JJYY-PEER-v\d+:[A-Za-z0-9_\-=]+""")
    }
}
