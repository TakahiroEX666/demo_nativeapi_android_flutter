package com.example.nativeapi_demo

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.os.IBinder
import android.os.Looper

/**
 * Foreground service (type = location) that keeps streaming GPS / network fixes
 * while the app is in the background or the screen is off.
 *
 * Android 14+ requirements that are handled here:
 *  - permission FOREGROUND_SERVICE_LOCATION + android:foregroundServiceType="location"
 *  - startForeground(id, notification, FOREGROUND_SERVICE_TYPE_LOCATION)
 *  - needs ACCESS_FINE/COARSE_LOCATION granted while the app is in the foreground
 */
class LocationForegroundService : Service() {

    private lateinit var locationManager: LocationManager
    private var listening: Boolean = false

    private val locationListener = object : LocationListener {
        override fun onLocationChanged(location: Location) {
            if (listening) {
                LocationStore.update(location)
            }
        }

        @Deprecated("Deprecated in Java")
        override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) = Unit

        override fun onProviderEnabled(provider: String) = Unit

        override fun onProviderDisabled(provider: String) = Unit
    }

    override fun onCreate() {
        super.onCreate()
        locationManager = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }

        startAsForeground()
        startLocationUpdates()
        return START_STICKY
    }

    private fun startAsForeground() {
        try {
            startForeground(
                NOTIFICATION_ID,
                buildNotification(),
                ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION,
            )
            LocationStore.setServiceRunning(true, null)
        } catch (e: Exception) {
            // SecurityException (permission revoked) or
            // ForegroundServiceStartNotAllowedException (started from background).
            LocationStore.setServiceRunning(false, e.message ?: e.javaClass.simpleName)
            stopSelf()
        }
    }

    private fun startLocationUpdates() {
        if (!hasLocationPermission()) {
            LocationStore.setServiceRunning(false, "location-permission-missing")
            stopSelf()
            return
        }
        if (listening) return

        var registered = false
        for (provider in PROVIDERS) {
            try {
                locationManager.requestLocationUpdates(
                    provider,
                    UPDATE_INTERVAL_MS,
                    0f,
                    locationListener,
                    Looper.getMainLooper(),
                )
                registered = true
            } catch (e: SecurityException) {
                // Already checked above.
            } catch (e: IllegalArgumentException) {
                // Provider does not exist on this device.
            }
        }
        listening = registered

        // Immediately report the last known fix so the UI is never empty.
        for (provider in PROVIDERS) {
            try {
                val last: Location? = locationManager.getLastKnownLocation(provider)
                if (last != null) {
                    LocationStore.update(last)
                }
            } catch (e: SecurityException) {
                // ignore
            } catch (e: IllegalArgumentException) {
                // ignore
            }
        }

        if (!registered) {
            LocationStore.setServiceRunning(false, "no-location-provider-available")
            stopSelf()
        }
    }

    private fun hasLocationPermission(): Boolean {
        val fine = checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        val coarse = checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    override fun onDestroy() {
        if (listening) {
            try {
                locationManager.removeUpdates(locationListener)
            } catch (e: Exception) {
                // ignore
            }
            listening = false
        }
        LocationStore.setServiceRunning(false, LocationStore.lastErrorMessage)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createNotificationChannel() {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channel = NotificationChannel(
            CHANNEL_ID,
            getString(R.string.location_service_channel_name),
            NotificationManager.IMPORTANCE_LOW,
        )
        channel.description = "Shown while background location tracking is running"
        channel.setShowBadge(false)
        manager.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val contentIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setContentTitle(getString(R.string.location_service_notification_title))
            .setContentText(getString(R.string.location_service_notification_text))
            .setContentIntent(contentIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_SERVICE)
            .build()
    }

    companion object {
        const val CHANNEL_ID = "nativeapi_demo_location"
        const val NOTIFICATION_ID = 1001
        const val ACTION_START = "com.example.nativeapi_demo.action.START_LOCATION"
        const val ACTION_STOP = "com.example.nativeapi_demo.action.STOP_LOCATION"

        private const val UPDATE_INTERVAL_MS = 2000L

        private val PROVIDERS = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
        )

        fun start(context: Context) {
            val intent = Intent(context, LocationForegroundService::class.java)
                .setAction(ACTION_START)
            context.startForegroundService(intent)
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, LocationForegroundService::class.java))
        }
    }
}
