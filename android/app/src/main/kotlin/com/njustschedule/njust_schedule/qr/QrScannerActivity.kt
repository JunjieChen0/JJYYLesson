package com.njustschedule.njust_schedule.qr

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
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
 * preview and gallery QR image selection without external Flutter plugins.
 */
class QrScannerActivity : ComponentActivity() {
    private lateinit var previewView: PreviewView
    private lateinit var statusLabel: TextView
    private val cameraExecutor = Executors.newSingleThreadExecutor()
    private val delivered = AtomicBoolean(false)

    private val reader = MultiFormatReader().apply {
        setHints(
            mapOf(
                DecodeHintType.POSSIBLE_FORMATS to listOf(BarcodeFormat.QR_CODE),
                DecodeHintType.TRY_HARDER to true,
            ),
        )
    }

    private val permissionLauncher =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
            if (granted) {
                startCamera()
            } else {
                statusLabel.text = "未授予相机权限，可使用下方“从相册选图”扫码"
            }
        }

    private val galleryLauncher =
        registerForActivityResult(ActivityResultContracts.GetContent()) { uri: Uri? ->
            if (uri != null) {
                decodeFromGalleryUri(uri)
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
            text = "关闭"
            setTextColor(Color.WHITE)
            setBackgroundColor(0x33FFFFFF)
            setOnClickListener {
                setResult(Activity.RESULT_CANCELED)
                finish()
            }
        }
        val titleView = TextView(this).apply {
            text = "扫描好友课表二维码"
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
            text = "将 JJYY-PEER 课表二维码放入框内自动识别"
            setTextColor(0xFFE5E7EB.toInt())
            textSize = 13f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 18)
        }
        val galleryBtn = Button(this).apply {
            text = "从相册选择二维码图片"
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
                    val analysis = ImageAnalysis.Builder()
                        .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                        .build()
                    analysis.setAnalyzer(cameraExecutor) { image ->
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
                            val res = reader.decodeWithState(bitmap)
                            val text = res?.text?.trim().orEmpty()
                            if (text.isNotEmpty()) {
                                deliverResult(text)
                            }
                        } catch (_: Throwable) {
                            // Frame had no readable QR.
                        } finally {
                            reader.reset()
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
                    statusLabel.text = "无法打开相机，请使用下方“从相册选择二维码图片”"
                }
            },
            ContextCompat.getMainExecutor(this),
        )
    }

    private fun decodeFromGalleryUri(uri: Uri) {
        try {
            val bitmap = contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream)
            }
            if (bitmap == null) {
                statusLabel.text = "未能读取所选图片"
                return
            }
            val w = bitmap.width
            val h = bitmap.height
            val pixels = IntArray(w * h)
            bitmap.getPixels(pixels, 0, w, 0, 0, w, h)
            val source = RGBLuminanceSource(w, h, pixels)
            val binary = BinaryBitmap(HybridBinarizer(source))
            val res = reader.decode(binary)
            val text = res?.text?.trim().orEmpty()
            if (text.isNotEmpty()) {
                deliverResult(text)
            } else {
                statusLabel.text = "图片中未识别到有效二维码"
            }
        } catch (_: Throwable) {
            statusLabel.text = "未能从图片识别到二维码，请确保二维码清晰完整"
        } finally {
            reader.reset()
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
        cameraExecutor.shutdown()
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
