package com.njustschedule.njust_schedule

import android.app.Activity
import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.njustschedule.njust_schedule.files.BackupOpenActivity
import com.njustschedule.njust_schedule.files.DownloadSaver
import com.njustschedule.njust_schedule.files.PdfPages
import com.njustschedule.njust_schedule.qr.QrScannerActivity
import com.njustschedule.njust_schedule.security.CredentialVault
import com.njustschedule.njust_schedule.sync.BackgroundSyncWorker
import com.njustschedule.njust_schedule.widget.LiveCourseNotificationManager
import com.njustschedule.njust_schedule.widget.NextCourseWidgetProvider
import com.njustschedule.njust_schedule.widget.ScheduleReminderReceiver
import com.njustschedule.njust_schedule.widget.TodayListWidgetProvider
import com.njustschedule.njust_schedule.widget.WeekOverviewWidgetProvider
import com.njustschedule.njust_schedule.widget.WidgetSnapshotStore
import com.njustschedule.njust_schedule.widget.WidgetUpdater
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.RenderMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale

class MainActivity : FlutterActivity() {
    companion object {
        private const val UPDATER_CHANNEL = "com.junjie.jjyylesson/updater"
        private const val SYSTEM_INTEGRATION_CHANNEL = "com.junjie.jjyylesson/system_integration"
        private const val REQ_NOTIFICATION_PERMISSION = 3010
        private const val REQ_QR_SCAN = 3011
    }

    private var pendingLaunchRoute: String? = null
    private var pendingNotifResult: MethodChannel.Result? = null
    private var pendingQrResult: MethodChannel.Result? = null
    private var screenshotWatcher: ScreenshotWatcher? = null
    private var isActivityStarted = false
    private var launchOverlay: LaunchOverlay? = null
    private var isAskedToHoldFirstDraw = true

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        launchOverlay = LaunchOverlay(this)
        captureLaunchRoute(intent)
    }

    /**
     * FlutterActivity asks twice while it creates its view. The first answer only
     * decides whether the window may draw before Flutter does: it must, or the
     * overlay would stay invisible. The second one picks the real surface.
     */
    override fun getRenderMode(): RenderMode {
        if (!isAskedToHoldFirstDraw) return super.getRenderMode()
        isAskedToHoldFirstDraw = false
        return RenderMode.texture
    }

    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        launchOverlay?.fadeOut()
    }

    override fun onDestroy() {
        launchOverlay?.dismiss()
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureLaunchRoute(intent)
    }

    override fun onStart() {
        super.onStart()
        isActivityStarted = true
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            screenshotWatcher?.visible = true
        }
    }

    override fun onStop() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            screenshotWatcher?.visible = false
        }
        isActivityStarted = false
        super.onStop()
    }

    private fun captureLaunchRoute(intent: Intent?) {
        val route = intent?.getStringExtra(WidgetUpdater.EXTRA_LAUNCH_ROUTE)
        if (!route.isNullOrBlank()) {
            pendingLaunchRoute = route
            intent.removeExtra(WidgetUpdater.EXTRA_LAUNCH_ROUTE)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_NOTIFICATION_PERMISSION) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotifResult?.success(granted)
            pendingNotifResult = null
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_QR_SCAN) {
            val res = pendingQrResult
            pendingQrResult = null
            if (res != null) {
                val qrText = if (resultCode == Activity.RESULT_OK) {
                    data?.getStringExtra(QrScannerActivity.EXTRA_QR_TEXT)
                } else {
                    null
                }
                res.success(qrText)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DownloadSaver.CHANNEL)
            .setMethodCallHandler(DownloadSaver(this))
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PdfPages.CHANNEL)
            .setMethodCallHandler(PdfPages(this))
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppInfo" -> {
                        try {
                            val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                packageManager.getPackageInfo(
                                    packageName,
                                    PackageManager.PackageInfoFlags.of(0),
                                )
                            } else {
                                @Suppress("DEPRECATION")
                                packageManager.getPackageInfo(packageName, 0)
                            }
                            val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                pkgInfo.longVersionCode
                            } else {
                                @Suppress("DEPRECATION")
                                pkgInfo.versionCode.toLong()
                            }
                            result.success(
                                mapOf(
                                    "versionName" to (pkgInfo.versionName ?: ""),
                                    "versionCode" to versionCode.toInt(),
                                    "abis" to Build.SUPPORTED_ABIS.toList(),
                                    "firstInstallTime" to pkgInfo.firstInstallTime,
                                    "lastUpdateTime" to pkgInfo.lastUpdateTime,
                                ),
                            )
                        } catch (e: Exception) {
                            result.error("APP_INFO_ERROR", e.message, null)
                        }
                    }

                    "canRequestPackageInstalls" -> {
                        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            packageManager.canRequestPackageInstalls()
                        } else {
                            true
                        }
                        result.success(granted)
                    }

                    "openInstallPermissionSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName"),
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                        }
                        result.success(true)
                    }

                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "Missing APK path", null)
                            return@setMethodCallHandler
                        }
                        val file = File(path)
                        if (!file.exists()) {
                            result.error("FILE_NOT_FOUND", "APK file not found: $path", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val uri = FileProvider.getUriForFile(
                                this,
                                "$packageName.fileprovider",
                                file,
                            )
                            val intent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "application/vnd.android.package-archive")
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("INSTALL_ERROR", e.message, null)
                        }
                    }

                    "saveImageToGallery" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName = call.argument<String>("fileName")
                        val mimeType = call.argument<String>("mimeType") ?: "image/jpeg"
                        if (bytes == null || bytes.isEmpty() || fileName.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "Missing image bytes or fileName", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val location = saveImageToMediaStore(bytes, fileName, mimeType)
                            result.success(
                                mapOf(
                                    "saved" to true,
                                    "location" to location,
                                ),
                            )
                        } catch (e: Exception) {
                            result.error("SAVE_IMAGE_ERROR", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }

        val systemChannel =
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SYSTEM_INTEGRATION_CHANNEL)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            screenshotWatcher = ScreenshotWatcher(this) {
                systemChannel.invokeMethod("onScreenshot", null)
            }.also { it.visible = isActivityStarted }
        }
        systemChannel
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "syncSnapshot" -> {
                        val payloadJson = call.argument<String>("payloadJson") ?: ""
                        WidgetSnapshotStore.savePayloadJson(applicationContext, payloadJson)
                        refreshNotificationChannelNames()
                        WidgetUpdater.refreshAll(applicationContext)
                        ScheduleReminderReceiver.scheduleNextReminder(applicationContext)
                        result.success(true)
                    }

                    "setAppLanguage" -> {
                        val lang = call.argument<String>("language")
                        val changed = com.njustschedule.njust_schedule.widget.AppLocale.save(applicationContext, lang)
                        if (changed) {
                            refreshNotificationChannelNames()
                            WidgetUpdater.refreshAll(applicationContext)
                        }
                        result.success(true)
                    }

                    "shareTextToWechat" -> {
                        result.success(shareTextToWechat(call.argument<String>("text") ?: ""))
                    }

                    "refreshWidgets" -> {
                        WidgetUpdater.refreshAll(applicationContext)
                        result.success(true)
                    }

                    "requestPinWidget" -> {
                        val kind = call.argument<String>("kind") ?: "today_list"
                        result.success(requestPinWidget(kind))
                    }

                    "getWidgetStatus" -> {
                        val pinSupported = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            AppWidgetManager.getInstance(this).isRequestPinAppWidgetSupported
                        } else {
                            false
                        }
                        result.success(
                            mapOf(
                                "pinSupported" to pinSupported,
                                "manufacturer" to (Build.MANUFACTURER ?: "").lowercase(Locale.ROOT),
                                "brand" to (Build.BRAND ?: "").lowercase(Locale.ROOT),
                                "counts" to WidgetUpdater.getInstalledCounts(applicationContext),
                            ),
                        )
                    }

                    "openAppPermissionSettings" -> {
                        openAppPermissionSettings()
                        result.success(true)
                    }

                    "getPermissionStatus" -> {
                        result.success(
                            mapOf(
                                "notificationsGranted" to areNotificationsGranted(),
                                "exactAlarmGranted" to canScheduleExactAlarms(),
                            ),
                        )
                    }

                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS,
                            ) == PackageManager.PERMISSION_GRANTED
                            if (granted && areNotificationsGranted()) {
                                result.success(true)
                            } else if (!granted) {
                                pendingNotifResult?.error("CANCELLED", "Superseded", null)
                                pendingNotifResult = result
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    REQ_NOTIFICATION_PERMISSION,
                                )
                            } else {
                                openNotificationSettings()
                                result.success(false)
                            }
                        } else {
                            if (!areNotificationsGranted()) {
                                openNotificationSettings()
                            }
                            result.success(areNotificationsGranted())
                        }
                    }

                    "openExactAlarmSettings" -> {
                        openExactAlarmSettingsPage()
                        result.success(true)
                    }

                    "sendTestNotification" -> {
                        result.success(ScheduleReminderReceiver.sendTestNotification(applicationContext))
                    }

                    "consumeLaunchRoute" -> {
                        val route = pendingLaunchRoute
                        pendingLaunchRoute = null
                        result.success(route)
                    }

                    "takeIncomingBackup" -> {
                        result.success(BackupOpenActivity.take(applicationContext))
                    }

                    "watchScreenshots" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            screenshotWatcher?.wanted = call.argument<Boolean>("enabled") == true
                        }
                        result.success(null)
                    }

                    "vaultSave" -> {
                        val key = call.argument<String>("key") ?: ""
                        val value = call.argument<String>("value") ?: ""
                        result.success(CredentialVault.saveSecret(applicationContext, key, value))
                    }

                    "vaultRead" -> {
                        val key = call.argument<String>("key") ?: ""
                        result.success(CredentialVault.readSecret(applicationContext, key))
                    }

                    "vaultDelete" -> {
                        val key = call.argument<String>("key") ?: ""
                        CredentialVault.deleteSecret(applicationContext, key)
                        result.success(true)
                    }

                    "vaultHas" -> {
                        val key = call.argument<String>("key") ?: ""
                        result.success(CredentialVault.hasSecret(applicationContext, key))
                    }

                    "configureBackgroundSync" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val intervalHours = call.argument<Int>("intervalHours") ?: 6
                        BackgroundSyncWorker.configurePeriodic(
                            applicationContext,
                            enabled,
                            intervalHours,
                        )
                        result.success(true)
                    }

                    "triggerBackgroundSyncNow" -> {
                        BackgroundSyncWorker.runOnceNow(applicationContext)
                        result.success(true)
                    }

                    "getBackgroundSyncStatus" -> {
                        result.success(BackgroundSyncWorker.getStatusMap(applicationContext))
                    }

                    "openBatteryOptimizationSettings" -> {
                        openBatteryOptimizationSettingsPage()
                        result.success(true)
                    }

                    "scanQrCode" -> {
                        pendingQrResult?.success(null)
                        pendingQrResult = result
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(
                                Intent(this, QrScannerActivity::class.java),
                                REQ_QR_SCAN,
                            )
                        } catch (e: Throwable) {
                            pendingQrResult = null
                            result.error(
                                "SCAN_LAUNCH_FAILED",
                                e.message ?: "Failed to launch QR scanner",
                                null,
                            )
                        }
                    }

                    "previewLiveCourseNotification" -> {
                        result.success(LiveCourseNotificationManager.sendPreview(applicationContext))
                    }

                    "commitFlutterPrefsBatch" -> {
                        val rawEntries = call.argument<Map<*, *>>("entries")
                        if (rawEntries == null) {
                            result.success(false)
                        } else {
                            val prefs = applicationContext.getSharedPreferences(
                                "FlutterSharedPreferences",
                                Context.MODE_PRIVATE,
                            )
                            val editor = prefs.edit()
                            for ((k, v) in rawEntries) {
                                val keyStr = k?.toString()
                                val valStr = v?.toString()
                                if (!keyStr.isNullOrEmpty() && valStr != null) {
                                    editor.putString("flutter.$keyStr", valStr)
                                }
                            }
                            result.success(editor.commit())
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun requestPinWidget(kind: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val manager = AppWidgetManager.getInstance(this)
        if (!manager.isRequestPinAppWidgetSupported) return false
        WidgetUpdater.refreshAll(applicationContext)
        val (providerClass, reqCode) = when (kind) {
            "next_course" -> NextCourseWidgetProvider::class.java to 7102
            "week_overview" -> WeekOverviewWidgetProvider::class.java to 7103
            else -> TodayListWidgetProvider::class.java to 7101
        }
        val component = ComponentName(this, providerClass)
        val callbackIntent = Intent(this, providerClass).apply {
            action = WidgetUpdater.ACTION_WIDGET_PINNED
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0)
        val successCallback = PendingIntent.getBroadcast(this, reqCode, callbackIntent, flags)
        return try {
            manager.requestPinAppWidget(component, null, successCallback)
        } catch (_: Throwable) {
            try {
                manager.requestPinAppWidget(component, null, null)
            } catch (_: Throwable) {
                false
            }
        }
    }

    /** Tries WeChat's chat picker first, then any WeChat share target. */
    private fun shareTextToWechat(text: String): Boolean {
        fun newIntent() = Intent(Intent.ACTION_SEND)
            .setType("text/plain")
            .putExtra(Intent.EXTRA_TEXT, text)
        val candidates = listOf(
            newIntent().setComponent(
                ComponentName("com.tencent.mm", "com.tencent.mm.ui.tools.ShareImgUI"),
            ),
            newIntent().setPackage("com.tencent.mm"),
        )
        for (intent in candidates) {
            try {
                startActivity(intent)
                return true
            } catch (_: Exception) {
                // Not installed or renamed: try the next candidate.
            }
        }
        return false
    }

    private fun openAppPermissionSettings() {
        val mfr = (Build.MANUFACTURER ?: "").lowercase(Locale.ROOT)
        val brand = (Build.BRAND ?: "").lowercase(Locale.ROOT)
        val candidates = mutableListOf<Intent>()

        if (mfr.contains("xiaomi") || brand.contains("xiaomi") || brand.contains("redmi") || brand.contains("poco")) {
            candidates.add(
                Intent("miui.intent.action.APP_PERM_EDITOR").apply {
                    setClassName(
                        "com.miui.securitycenter",
                        "com.miui.permcenter.permissions.PermissionsEditorActivity",
                    )
                    putExtra("extra_pkgname", packageName)
                },
            )
            candidates.add(
                Intent("miui.intent.action.APP_PERM_EDITOR").apply {
                    putExtra("extra_pkgname", packageName)
                },
            )
        }
        if (mfr.contains("vivo") || brand.contains("vivo") || brand.contains("iqoo")) {
            candidates.add(
                Intent("permission.intent.action.softPermissionDetail").apply {
                    putExtra("packagename", packageName)
                },
            )
        }
        if (mfr.contains("oppo") || brand.contains("oppo") || brand.contains("oneplus") || brand.contains("realme")) {
            candidates.add(
                Intent().apply {
                    component = ComponentName(
                        "com.coloros.safecenter",
                        "com.coloros.safecenter.permission.PermissionManagerActivity",
                    )
                    putExtra("package_name", packageName)
                },
            )
        }
        if (mfr.contains("huawei") || mfr.contains("honor") || brand.contains("huawei") || brand.contains("honor")) {
            candidates.add(
                Intent().apply {
                    component = ComponentName(
                        "com.huawei.systemmanager",
                        "com.huawei.permissionmanager.ui.MainActivity",
                    )
                    putExtra("packageName", packageName)
                },
            )
        }

        candidates.add(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:$packageName"),
            ),
        )

        for (intent in candidates) {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            try {
                startActivity(intent)
                return
            } catch (_: Throwable) {
            }
        }
    }

    /** Renames notification channels after an in-app language change. */
    private fun refreshNotificationChannelNames() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        try {
            ScheduleReminderReceiver.ensureChannels(applicationContext, nm)
            LiveCourseNotificationManager.ensureChannel(applicationContext, nm)
        } catch (_: Throwable) {
        }
    }

    private fun areNotificationsGranted(): Boolean {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        val appEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            nm?.areNotificationsEnabled() ?: true
        } else {
            true
        }
        if (!appEnabled) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        }
        return true
    }

    private fun canScheduleExactAlarms(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val am = getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        return am.canScheduleExactAlarms()
    }

    private fun openNotificationSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            }
        } else {
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:$packageName"),
            )
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }

    private fun openExactAlarmSettingsPage() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            Intent(
                Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                Uri.parse("package:$packageName"),
            )
        } else {
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:$packageName"),
            )
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(intent)
        } catch (_: Exception) {
        }
    }

    private fun openBatteryOptimizationSettingsPage() {
        val candidates = listOf(
            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:$packageName"),
            ),
        )
        for (intent in candidates) {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            try {
                startActivity(intent)
                return
            } catch (_: Throwable) {
            }
        }
    }

    private fun saveImageToMediaStore(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
    ): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
                put(MediaStore.Images.Media.MIME_TYPE, mimeType)
                put(
                    MediaStore.Images.Media.RELATIVE_PATH,
                    "${Environment.DIRECTORY_PICTURES}/JJYY课表",
                )
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val resolver = applicationContext.contentResolver
            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("无法创建相册图片条目")
            try {
                resolver.openOutputStream(uri)?.use { stream ->
                    stream.write(bytes)
                } ?: throw IllegalStateException("无法写入相册输出流")
                val doneValues = ContentValues().apply {
                    put(MediaStore.Images.Media.IS_PENDING, 0)
                }
                resolver.update(uri, doneValues, null, null)
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
            return "Pictures/JJYY课表/$fileName"
        }

        val dir = getExternalFilesDir(Environment.DIRECTORY_PICTURES) ?: filesDir
        if (!dir.exists()) {
            dir.mkdirs()
        }
        val outFile = File(dir, fileName)
        outFile.writeBytes(bytes)
        return outFile.absolutePath
    }
}
