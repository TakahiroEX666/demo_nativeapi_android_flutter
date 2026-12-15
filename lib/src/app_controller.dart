import 'dart:async';

import 'package:flutter/foundation.dart';

import 'models.dart';
import 'native_bridge.dart';

/// Holds all app state, subscribes to the native event streams and forwards
/// user actions to [NativeBridge].
class AppController extends ChangeNotifier {
  AppStatus _status = AppStatus.empty;
  LocationFix? _lastFix;
  String? _bridgeError;
  String? _infoMessage;
  final List<CapturedNotification> _notifications = <CapturedNotification>[];

  StreamSubscription<Map<String, dynamic>>? _locationSub;
  StreamSubscription<Map<String, dynamic>>? _notificationSub;
  Timer? _pollTimer;
  bool _disposed = false;

  AppStatus get status => _status;
  LocationFix? get lastFix => _lastFix;
  String? get bridgeError => _bridgeError;
  String? get infoMessage => _infoMessage;
  List<CapturedNotification> get notifications =>
      List<CapturedNotification>.unmodifiable(_notifications);

  Future<void> init() async {
    _locationSub = NativeBridge.locationEvents().listen(
      _onLocationEvent,
      onError: (Object error) => _setError('location stream: $error'),
    );
    _notificationSub = NativeBridge.notificationEvents().listen(
      _onNotificationEvent,
      onError: (Object error) => _setError('notification stream: $error'),
    );

    await refreshStatus();

    // Polls lightweight state (permissions, service enabled flags) that does
    // not produce stream events, e.g. after the user comes back from Settings.
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      unawaited(refreshStatus(silent: true));
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _pollTimer?.cancel();
    unawaited(_locationSub?.cancel() ?? Future<void>.value());
    unawaited(_notificationSub?.cancel() ?? Future<void>.value());
    super.dispose();
  }

  // ------------------------------------------------------------------ state

  Future<void> refreshStatus({bool silent = false}) async {
    try {
      final map = await NativeBridge.getStatus();
      if (_disposed) return;
      _status = AppStatus.fromMap(map);
      final lastRaw = map['lastLocation'];
      if (lastRaw is Map) {
        _lastFix = LocationFix.fromMap(toStrMap(lastRaw));
      }
      if (!silent) _bridgeError = null;
      notifyListeners();
    } catch (error) {
      _setError('getStatus: $error');
    }
  }

  void _onLocationEvent(Map<String, dynamic> event) {
    if (_disposed) return;
    final type = event['type'] as String?;
    if (type == 'location') {
      final raw = event['location'];
      if (raw is Map) {
        _lastFix = LocationFix.fromMap(toStrMap(raw));
      }
    } else if (type == 'service') {
      final running = toBoolValue(event['running']);
      final error = event['error'] as String?;
      _status = _status.copyWith(
        locationServiceRunning: running,
        locationServiceError: error,
        clearServiceError: error == null,
      );
    }
    notifyListeners();
  }

  void _onNotificationEvent(Map<String, dynamic> event) {
    if (_disposed) return;
    final type = event['type'] as String?;
    switch (type) {
      case 'snapshot':
        final items = toStrMapList(event['notifications'])
            .map(CapturedNotification.fromMap)
            .toList()
            .reversed
            .toList();
        _notifications
          ..clear()
          ..addAll(items);
      case 'posted':
        final raw = event['notification'];
        if (raw is Map) {
          final item = CapturedNotification.fromMap(toStrMap(raw));
          _notifications.removeWhere((n) => n.key == item.key);
          _notifications.insert(0, item);
          if (_notifications.length > 200) {
            _notifications.removeLast();
          }
        }
      case 'removed':
        final key = event['key'] as String?;
        if (key != null) {
          _notifications.removeWhere((n) => n.key == key);
        }
      case 'connected':
      case 'disconnected':
        unawaited(refreshStatus(silent: true));
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- actions

  Future<void> requestForegroundPermissions() async {
    try {
      final map = await NativeBridge.requestForegroundLocationPermissions();
      if (_disposed) return;
      _status = AppStatus.fromMap(map);
      _bridgeError = null;
      notifyListeners();
    } catch (error) {
      _setError('requestPermissions: $error');
    }
  }

  /// Returns an instruction message for the UI when the user has to act in
  /// system settings, otherwise null.
  Future<String?> requestBackgroundPermission() async {
    try {
      final map = await NativeBridge.requestBackgroundLocationPermission();
      final granted = toBoolValue(map['granted']);
      final openedSettings = toBoolValue(map['openedSettings']);
      final reason = map['reason'] as String?;
      if (granted) {
        await refreshStatus();
        return null;
      }
      if (openedSettings) {
        return 'เปิดหน้าตั้งค่าของแอปแล้ว: เลือก Permissions > Location > '
            '"Allow all the time" แล้วกลับมาที่แอป';
      }
      if (reason == 'foreground-location-required') {
        return 'ต้องอนุญาต Location (While using the app) ก่อน';
      }
      return null;
    } catch (error) {
      _setError('requestBackgroundLocationPermission: $error');
      return null;
    }
  }

  Future<void> openAppSettings() async {
    try {
      await NativeBridge.openAppSettings();
    } catch (error) {
      _setError('openAppSettings: $error');
    }
  }

  Future<void> startLocationService() async {
    try {
      final result = await NativeBridge.startLocationService();
      if (_disposed) return;
      if (!toBoolValue(result['started'])) {
        _setError(result['error'] as String? ?? 'ไม่สามารถเริ่ม service ได้');
      } else {
        _bridgeError = null;
      }
      notifyListeners();
    } catch (error) {
      _setError('startLocationService: $error');
    }
  }

  Future<void> stopLocationService() async {
    try {
      await NativeBridge.stopLocationService();
      await refreshStatus(silent: true);
    } catch (error) {
      _setError('stopLocationService: $error');
    }
  }

  Future<void> openNotificationListenerSettings() async {
    try {
      await NativeBridge.openNotificationListenerSettings();
    } catch (error) {
      _setError('openNotificationListenerSettings: $error');
    }
  }

  Future<void> openAccessibilitySettings() async {
    try {
      await NativeBridge.openAccessibilitySettings();
    } catch (error) {
      _setError('openAccessibilitySettings: $error');
    }
  }

  Future<void> clearNotifications() async {
    try {
      await NativeBridge.clearNotifications();
      if (_disposed) return;
      _notifications.clear();
      notifyListeners();
    } catch (error) {
      _setError('clearNotifications: $error');
    }
  }

  // ---------------------------------------------------------------- helpers

  void clearMessage() {
    if (_infoMessage == null) return;
    _infoMessage = null;
    notifyListeners();
  }

  void _setError(String message) {
    if (_disposed) return;
    _bridgeError = message;
    notifyListeners();
  }
}
