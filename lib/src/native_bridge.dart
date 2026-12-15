import 'dart:async';

import 'package:flutter/services.dart';

import 'models.dart';

/// Dart side of the platform channels implemented in
/// `android/app/src/main/kotlin/com/example/nativeapi_demo/MainActivity.kt`.
///
/// No third-party plugins are used, so the Android build stays dependency free.
class NativeBridge {
  NativeBridge._();

  static const MethodChannel _methods =
      MethodChannel('com.example.nativeapi_demo/methods');
  static const EventChannel _locationEvents =
      EventChannel('com.example.nativeapi_demo/location_events');
  static const EventChannel _notificationEvents =
      EventChannel('com.example.nativeapi_demo/notification_events');

  // ---------------------------------------------------------------- status

  static Future<Map<String, dynamic>> getStatus() async {
    final raw = await _methods.invokeMethod<Object?>('getStatus');
    return toStrMap(raw);
  }

  // ------------------------------------------------------------- location

  static Future<Map<String, dynamic>> requestForegroundLocationPermissions() async {
    final raw = await _methods
        .invokeMethod<Object?>('requestForegroundLocationPermissions');
    return toStrMap(raw);
  }

  static Future<Map<String, dynamic>> requestBackgroundLocationPermission() async {
    final raw = await _methods
        .invokeMethod<Object?>('requestBackgroundLocationPermission');
    return toStrMap(raw);
  }

  static Future<void> openAppSettings() async {
    await _methods.invokeMethod<void>('openAppSettings');
  }

  static Future<Map<String, dynamic>> startLocationService() async {
    final raw = await _methods.invokeMethod<Object?>('startLocationService');
    return toStrMap(raw);
  }

  static Future<Map<String, dynamic>> stopLocationService() async {
    final raw = await _methods.invokeMethod<Object?>('stopLocationService');
    return toStrMap(raw);
  }

  static Future<Map<String, dynamic>?> getLastLocation() async {
    final raw = await _methods.invokeMethod<Object?>('getLastLocation');
    if (raw == null) return null;
    return toStrMap(raw);
  }

  static Stream<Map<String, dynamic>> locationEvents() {
    return _locationEvents
        .receiveBroadcastStream()
        .map<Map<String, dynamic>>(toStrMap);
  }

  // ---------------------------------------------------- system settings pages

  static Future<void> openNotificationListenerSettings() async {
    await _methods.invokeMethod<void>('openNotificationListenerSettings');
  }

  static Future<void> openAccessibilitySettings() async {
    await _methods.invokeMethod<void>('openAccessibilitySettings');
  }

  // -------------------------------------------------------- notifications

  static Stream<Map<String, dynamic>> notificationEvents() {
    return _notificationEvents
        .receiveBroadcastStream()
        .map<Map<String, dynamic>>(toStrMap);
  }

  static Future<List<Map<String, dynamic>>> getNotifications() async {
    final raw = await _methods.invokeMethod<Object?>('getNotifications');
    return toStrMapList(raw);
  }

  static Future<void> clearNotifications() async {
    await _methods.invokeMethod<void>('clearNotifications');
  }
}
