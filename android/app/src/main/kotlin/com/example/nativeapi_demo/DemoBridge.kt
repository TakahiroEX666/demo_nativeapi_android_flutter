package com.example.nativeapi_demo

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

/**
 * Holds the EventChannel sinks so that background components (foreground service,
 * NotificationListenerService) can push data to the Flutter UI.
 *
 * Every sink call is dispatched on the main thread and wrapped in try/catch,
 * because the activity (and therefore the sink) can disappear at any time.
 */
object DemoBridge {

    private val mainHandler: Handler by lazy { Handler(Looper.getMainLooper()) }

    @Volatile
    private var locationSink: EventChannel.EventSink? = null

    @Volatile
    private var notificationSink: EventChannel.EventSink? = null

    @Volatile
    private var listenerConnected: Boolean = false

    fun setLocationSink(sink: EventChannel.EventSink?) {
        locationSink = sink
    }

    fun setNotificationSink(sink: EventChannel.EventSink?) {
        notificationSink = sink
    }

    fun emitLocation(payload: Map<String, Any?>) {
        mainHandler.post {
            try {
                locationSink?.success(payload)
            } catch (e: Exception) {
                // The Flutter engine is gone (activity destroyed) - ignore.
            }
        }
    }

    fun emitNotification(payload: Map<String, Any?>) {
        mainHandler.post {
            try {
                notificationSink?.success(payload)
            } catch (e: Exception) {
                // The Flutter engine is gone (activity destroyed) - ignore.
            }
        }
    }
}
