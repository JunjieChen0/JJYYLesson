package com.njustschedule.njust_schedule.qr

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.net.Uri
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import com.njustschedule.njust_schedule.R
import com.njustschedule.njust_schedule.widget.AppLocale
import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.MultiFormatReader
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.RGBLuminanceSource
import com.google.zxing.common.HybridBinarizer
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Lightweight native CameraX + ZXing QR scanner supporting both live camera
 * preview and background-decoded gallery QR image selection.
 */
class QrScannerActivity : ComponentActivity() {
    override fun attachBaseContext(newBase: Context) {
        super.attachBaseContext(AppLocale.localized(newBase))
    }

    private lateinit var previewView: PreviewView
    private lateinit var statusLabel: TextView
    private val decodeExecutor = Executors.newSingleThreadExecutor()
    private val delivered = AtomicBoolean(false)

    private val qrHints = mapOf(
        DecodeHintType.POSSIBLE_FORMATS to listOf(BarcodeFormat.QR_CODE),
        DecodeHintType.TRY_HARDER to true,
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

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val root = FrameLayout(this).apply {
            setBackgroundColor(Color.BLACK)
        }

        previewView = PreviewView(this).apply {
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            )
            scaleType = PreviewView.ScaleType.FILL_CENTER
        }
        root.addView(previewView)
        root.addView(ScanReticleOverlay(this))

        val topBar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setBackgroundColor(0x99000000.toInt())
            setPadding(24, 72, 24, 24)
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.TOP,
            )
        }
        val backBtn = Button(this).apply {
            text = getString(R.string.qr_close)
            setTextColor(Color.WHITE)
            setBackgroundColor(0x33FFFFFF)
            setOnClickListener {
                setResult(Activity.RESULT_CANCELED)
                finish()
            }
        }
        val titleView = TextView(this).apply {
            text = getString(R.string.qr_title)
            setTextColor(Color.WHITE)
            textSize = 17f
            setPadding(28, 0, 0, 0)
        }
        topBar.addView(backBtn)
        topBar.addView(titleView)
        root.addView(topBar)

        val bottomBar = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setBackgroundColor(0xAA000000.toInt())
            setPadding(32, 24, 32, 56)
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
            setPadding(0, 0, 0, 18)
        }
        val galleryBtn = Button(this).apply {
            text = getString(R.string.qr_pick)
            setOnClickListener {
                galleryLauncher.launch("image/*")
            }
        }
        bottomBar.addView(statusLabel)
        bottomBar.addView(galleryBtn)
        root.addView(bottomBar)

        setContentView(root)

        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            startCamera()
        } else {
            permissionLauncher.launch(Manifest.permission.CAMERA)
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
                        setHints(qrHints)
                    }
                    val analysis = ImageAnalysis.Builder()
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
                            val bytes = ByteArray(buffer.remaining())
                            buffer.get(bytes)
                            val source = PlanarYUVLuminanceSource(
                                bytes,
                                plane.rowStride,
                                image.height,
                                0,
                                0,
                                image.width.coerceAtMost(plane.rowStride),
                                image.height,
                                false,
                            )
                            val bitmap = BinaryBitmap(HybridBinarizer(source))
                            val res = cameraReader.decodeWithState(bitmap)
                            val text = res?.text?.trim().orEmpty()
                            if (text.isNotEmpty()) {
                                deliverResult(text)
                            }
                        } catch (_: Throwable) {
                            // Frame had no readable QR.
                        } finally {
                            cameraReader.reset()
                            image.close()
                        }
                    }

                    provider.unbindAll()
                    provider.bindToLifecycle(
                        this,
                        CameraSelector.DEFAULT_BACK_CAMERA,
                        preview,
                        analysis,
                    )
                } catch (_: Throwable) {
                    runOnUiThread {
                        statusLabel.text = getString(R.string.qr_camera_failed)
                    }
                }
            },
            ContextCompat.getMainExecutor(this),
        )
    }

    private fun computeSampleSize(width: Int, height: Int, maxDim: Int = 1600): Int {
        var sample = 1
        var w = width
        var h = height
        while (w > maxDim || h > maxDim) {
            w /= 2
            h /= 2
            sample *= 2
        }
        return sample.coerceAtLeast(1)
    }

    private fun decodeFromGalleryUri(uri: Uri) {
        var bitmap: Bitmap? = null
        val galleryReader = MultiFormatReader().apply { setHints(qrHints) }
        try {
            val boundsOpts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, boundsOpts)
            }
            if (boundsOpts.outWidth <= 0 || boundsOpts.outHeight <= 0) {
                updateStatusOnUi(getString(R.string.qr_read_failed))
                return
            }

            val sampleOpts = BitmapFactory.Options().apply {
                inSampleSize = computeSampleSize(boundsOpts.outWidth, boundsOpts.outHeight)
                inPreferredConfig = Bitmap.Config.ARGB_8888
            }
            bitmap = contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, sampleOpts)
            }
            val loaded = bitmap
            if (loaded == null) {
                updateStatusOnUi(getString(R.string.qr_read_failed))
                return
            }

            val w = loaded.width
            val h = loaded.height
            val pixels = IntArray(w * h)
            loaded.getPixels(pixels, 0, w, 0, 0, w, h)
            val source = RGBLuminanceSource(w, h, pixels)
            val binary = BinaryBitmap(HybridBinarizer(source))
            val res = galleryReader.decodeWithState(binary)
            val text = res?.text?.trim().orEmpty()
            if (text.isNotEmpty()) {
                deliverResult(text)
            } else {
                updateStatusOnUi(getString(R.string.qr_no_valid))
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

    private class ScanReticleOverlay(context: android.content.Context) : View(context) {
        private val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFF38BDF8.toInt()
            style = Paint.Style.STROKE
            strokeWidth = 6f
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
            canvas.drawRoundRect(left, top, right, bottom, 28f, 28f, borderPaint)
        }
    }

    companion object {
        const val EXTRA_QR_TEXT = "qr_text"
    }
}
