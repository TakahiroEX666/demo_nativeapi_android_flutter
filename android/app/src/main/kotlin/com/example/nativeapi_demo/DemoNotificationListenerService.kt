package com.example.nativeapi_demo

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * Receives every notification posted by any app in real time and forwards it to
 * the Flutter UI through [DemoBridge].
 *
 * The user must grant "Notification access" in system settings; the service is
 * bound by the system, which is why the manifest entry needs
 * android.permission.BIND_NOTIFICATION_LISTENER_SERVICE and exported="true".
 */
class DemoNotificationListenerService : NotificationListenerService() {

    override fun onListenerConnected() {
        super.onListenerConnected()
        DemoBridge.emitNotification(mapOf("type" to "connected"))
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        DemoBridge.emitNotification(mapOf("type" to "disconnected"))
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        val notification = sbn?.notification ?: return
        val packageName = sbn.packageName ?: return

        // Ignore our own foreground service notification so the list stays readable.
        if (packageName == this.packageName) return

        val extras = notification.extras
        val title = extras?.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
        val text = extras?.getCharSequence(Notification.EXTRA_TEXT)?.toString().orEmpty()
        val bigText = extras?.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString().orEmpty()
        val subText = extras?.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString().orEmpty()

        val item = CapturedNotification(
            key = sbn.key ?: "$packageName#${sbn.id}#${sbn.postTime}",
            packageName = packageName,
            appLabel = NotificationStore.appLabel(applicationContext, packageName),
            title = title.ifEmpty { NotificationStore.appLabel(applicationContext, packageName) },
            text = text,
            bigText = bigText,
            subText = subText,
            postTime = sbn.postTime,
            isOngoing = sbn.isOngoing,
            isClearable = sbn.isClearable,
        )

        NotificationStore.add(item)
        DemoBridge.emitNotification(mapOf("type" to "posted", "notification" to item.toMap()))
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        val key = sbn?.key ?: return
        NotificationStore.remove(key)
        DemoBridge.emitNotification(mapOf("type" to "removed", "key" to key))
    }
}
