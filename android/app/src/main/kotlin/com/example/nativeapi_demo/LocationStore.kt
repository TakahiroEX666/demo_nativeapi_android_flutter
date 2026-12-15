package com.example.nativeapi_demo

import android.location.Location

/**
 * Single source of truth for the current location and the state of the
 * background location foreground service.
 */
object LocationStore {

    @Volatile
    var isRunning: Boolean = false

    @Volatile
    var lastErrorMessage: String? = null

    @Volatile
    var lastFix: Map<String, Any?>? = null

    fun update(location: Location) {
        val payload: Map<String, Any?> = mapOf(
            "latitude" to location.latitude,
            "longitude" to location.longitude,
            "accuracy" to location.accuracy.toDouble(),
            "altitude" to location.altitude,
            "speed" to location.speed.toDouble(),
            "provider" to (location.provider ?: "unknown"),
            "time" to location.time,
        )
        lastFix = payload
        DemoBridge.emitLocation(mapOf("type" to "location", "location" to payload))
    }

    fun setServiceRunning(running: Boolean, error: String?) {
        isRunning = running
        lastErrorMessage = error
        DemoBridge.emitLocation(
            mapOf("type" to "service", "running" to running, "error" to error)
        )
    }
}
