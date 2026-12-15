package com.example.nativeapi_demo

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.view.accessibility.AccessibilityEvent

/**
 * Stub accessibility service.
 *
 * It is declared in AndroidManifest.xml with
 * android.permission.BIND_ACCESSIBILITY_SERVICE and can be enabled by the user in
 * Settings > Accessibility, so the whole "enable the service" flow can be tested.
 * It intentionally handles no events and performs no action yet.
 */
class DemoAccessibilityService : AccessibilityService() {

    override fun onServiceConnected() {
        super.onServiceConnected()
        isConnected = true
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // Intentionally empty: no behaviour is implemented yet.
    }

    override fun onInterrupt() {
        // Intentionally empty: no behaviour is implemented yet.
    }

    override fun onUnbind(intent: Intent?): Boolean {
        isConnected = false
        return super.onUnbind(intent)
    }

    companion object {
        @Volatile
        var isConnected: Boolean = false
    }
}
