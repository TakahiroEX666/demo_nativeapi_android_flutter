package com.example.nativeapi_demo

import android.content.Context
import android.content.pm.PackageManager

/** A single captured notification, already flattened to plain values. */
data class CapturedNotification(
    val key: String,
    val packageName: String,
    val appLabel: String,
    val title: String,
    val text: String,
    val bigText: String,
    val subText: String,
    val postTime: Long,
    val isOngoing: Boolean,
    val isClearable: Boolean,
) {
    fun toMap(): Map<String, Any?> = mapOf(
        "key" to key,
        "packageName" to packageName,
        "appLabel" to appLabel,
        "title" to title,
        "text" to text,
        "bigText" to bigText,
        "subText" to subText,
        "postTime" to postTime,
        "isOngoing" to isOngoing,
        "isClearable" to isClearable,
    )
}

/** In-memory list (newest last) of the notifications seen since the app started. */
object NotificationStore {

    private const val MAX_ITEMS = 200

    private val lock = Any()
    private val items = ArrayList<CapturedNotification>()
    private val appLabelCache = HashMap<String, String>()

    fun snapshot(): List<Map<String, Any?>> = synchronized(lock) {
        items.map { it.toMap() }
    }

    fun count(): Int = synchronized(lock) { items.size }

    fun add(item: CapturedNotification) = synchronized(lock) {
        items.removeAll { it.key == item.key }
        items.add(item)
        if (items.size > MAX_ITEMS) {
            items.subList(0, items.size - MAX_ITEMS).clear()
        }
    }

    fun remove(key: String): Boolean = synchronized(lock) {
        items.removeAll { it.key == key }
    }

    fun clear() = synchronized(lock) {
        items.clear()
    }

    /** Resolves (and caches) the human readable application name for a package. */
    fun appLabel(context: Context, packageName: String): String {
        synchronized(lock) {
            appLabelCache[packageName]?.let { return it }
        }
        val label = try {
            val info = context.packageManager.getApplicationInfo(packageName, 0)
            context.packageManager.getApplicationLabel(info).toString()
        } catch (e: PackageManager.NameNotFoundException) {
            packageName
        }
        synchronized(lock) {
            appLabelCache[packageName] = label
        }
        return label
    }
}
