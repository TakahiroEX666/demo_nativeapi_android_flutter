package com.example.nativeapi_demo

import android.Manifest
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
                handleMethodCall(call, result)
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, LOCATION_EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    DemoBridge.setLocationSink(events)
                    events?.success(
                        mapOf(
                            "type" to "service",
                            "running" to LocationStore.isRunning,
                            "error" to LocationStore.lastErrorMessage,
                        )
                    )
                    LocationStore.lastFix?.let { fix ->
                        events?.success(mapOf("type" to "location", "location" to fix))
                    }
                }

                override fun onCancel(arguments: Any?) {
                    DemoBridge.setLocationSink(null)
                }
            })

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIFICATION_EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    DemoBridge.setNotificationSink(events)
                    events?.success(
                        mapOf("type" to "snapshot", "notifications" to NotificationStore.snapshot())
                    )
                }

                override fun onCancel(arguments: Any?) {
                    DemoBridge.setNotificationSink(null)
                }
            })
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getStatus" -> result.success(collectStatus())

            "requestForegroundLocationPermissions" -> requestForegroundPermissions(result)

            "requestBackgroundLocationPermission" -> requestBackgroundPermission(result)

            "openAppSettings" -> {
                openAppSettings()
                result.success(null)
            }

            "startLocationService" -> result.success(startLocationService())

            "stopLocationService" -> result.success(stopLocationService())

            "getLastLocation" -> result.success(LocationStore.lastFix)

            "openNotificationListenerSettings" -> {
                startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                result.success(null)
            }

            "openAccessibilitySettings" -> {
                startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                result.success(null)
            }

            "getNotifications" -> result.success(NotificationStore.snapshot())

            "clearNotifications" -> {
                NotificationStore.clear()
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    // ---------------------------------------------------------------------------------------
    // Permissions
    // ---------------------------------------------------------------------------------------

    private fun requestForegroundPermissions(result: MethodChannel.Result) {
        pendingPermissionResult?.success(null)
        pendingPermissionResult = result
        requestPermissions(
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION,
                Manifest.permission.POST_NOTIFICATIONS,
            ),
            REQUEST_CODE_FOREGROUND_PERMISSIONS,
        )
    }

    /**
     * On Android 11+ ACCESS_BACKGROUND_LOCATION can only be granted from the app
     * settings screen ("Allow all the time"), so the system dialog is not shown.
     * We just open the app details page and report that to Dart.
     */
    private fun requestBackgroundPermission(result: MethodChannel.Result) {
        val hasForegroundLocation = isGranted(Manifest.permission.ACCESS_FINE_LOCATION) ||
            isGranted(Manifest.permission.ACCESS_COARSE_LOCATION)

        if (!hasForegroundLocation) {
            result.success(
                mapOf(
                    "granted" to false,
                    "openedSettings" to false,
                    "reason" to "foreground-location-required",
                )
            )
            return
        }

        if (isGranted(Manifest.permission.ACCESS_BACKGROUND_LOCATION)) {
            result.success(
                mapOf(
                    "granted" to true,
                    "openedSettings" to false,
                    "reason" to "already-granted",
                )
            )
            return
        }

        openAppSettings()
        result.success(
            mapOf(
                "granted" to false,
                "openedSettings" to true,
                "reason" to "select-allow-all-the-time-in-app-settings",
            )
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_CODE_FOREGROUND_PERMISSIONS) {
            val callback = pendingPermissionResult
            pendingPermissionResult = null
            callback?.success(collectStatus())
        }
    }

    // ---------------------------------------------------------------------------------------
    // Location foreground service
    // ---------------------------------------------------------------------------------------

    private fun startLocationService(): Map<String, Any?> {
        val hasLocationPermission = isGranted(Manifest.permission.ACCESS_FINE_LOCATION) ||
            isGranted(Manifest.permission.ACCESS_COARSE_LOCATION)
        if (!hasLocationPermission) {
            return mapOf(
                "started" to false,
                "error" to "Location permission is required before starting the service",
            )
        }
        return try {
            LocationStore.lastErrorMessage = null
            LocationForegroundService.start(this)
            mapOf("started" to true, "error" to null)
        } catch (e: Exception) {
            mapOf("started" to false, "error" to (e.message ?: e.javaClass.simpleName))
        }
    }

    private fun stopLocationService(): Map<String, Any?> {
        return try {
            LocationStore.lastErrorMessage = null
            LocationForegroundService.stop(this)
            mapOf("stopped" to true, "error" to null)
        } catch (e: Exception) {
            mapOf("stopped" to false, "error" to (e.message ?: e.javaClass.simpleName))
        }
    }

    // ---------------------------------------------------------------------------------------
    // Status helpers
    // ---------------------------------------------------------------------------------------

    private fun collectStatus(): Map<String, Any?> = mapOf(
        "fineLocation" to isGranted(Manifest.permission.ACCESS_FINE_LOCATION),
        "coarseLocation" to isGranted(Manifest.permission.ACCESS_COARSE_LOCATION),
        "backgroundLocation" to isGranted(Manifest.permission.ACCESS_BACKGROUND_LOCATION),
        "postNotifications" to isGranted(Manifest.permission.POST_NOTIFICATIONS),
        "locationServiceRunning" to LocationStore.isRunning,
        "locationServiceError" to LocationStore.lastErrorMessage,
        "lastLocation" to LocationStore.lastFix,
        "notificationListenerEnabled" to isNotificationListenerEnabled(),
        "notificationCount" to NotificationStore.count(),
        "accessibilityServiceEnabled" to isAccessibilityServiceEnabled(),
        "sdkInt" to Build.VERSION.SDK_INT,
    )

    private fun isGranted(permission: String): Boolean =
        checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    private fun isNotificationListenerEnabled(): Boolean {
        val enabled = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners",
        ) ?: return false
        val component = ComponentName(this, DemoNotificationListenerService::class.java)
        return matchesComponent(enabled, component)
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val enabled = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false
        val component = ComponentName(this, DemoAccessibilityService::class.java)
        return matchesComponent(enabled, component)
    }

    private fun matchesComponent(enabledSetting: String, component: ComponentName): Boolean {
        val flat = component.flattenToString()
        val short = component.flattenToShortString()
        return enabledSetting.split(":").any { entry ->
            entry.equals(flat, ignoreCase = true) || entry.equals(short, ignoreCase = true)
        }
    }

    private fun openAppSettings() {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null),
        )
        startActivity(intent)
    }

    companion object {
        private const val METHOD_CHANNEL = "com.example.nativeapi_demo/methods"
        private const val LOCATION_EVENT_CHANNEL = "com.example.nativeapi_demo/location_events"
        private const val NOTIFICATION_EVENT_CHANNEL =
            "com.example.nativeapi_demo/notification_events"
        private const val REQUEST_CODE_FOREGROUND_PERMISSIONS = 1001
    }
}
