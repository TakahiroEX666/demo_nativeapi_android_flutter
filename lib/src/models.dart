/// Plain data models mirroring the maps sent from the Kotlin side.

Map<String, dynamic> toStrMap(Object? value) {
  final result = <String, dynamic>{};
  if (value is Map) {
    value.forEach((key, val) {
      result['$key'] = val;
    });
  }
  return result;
}

List<Map<String, dynamic>> toStrMapList(Object? value) {
  if (value is List) {
    return value.map(toStrMap).toList();
  }
  return <Map<String, dynamic>>[];
}

double toDoubleValue(Object? value) {
  if (value is num) return value.toDouble();
  return 0;
}

bool toBoolValue(Object? value) {
  if (value is bool) return value;
  return false;
}

String formatDateTime(DateTime time) {
  final local = time.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
}

/// A single location fix delivered by the Android LocationManager.
class LocationFix {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.altitude,
    required this.speed,
    required this.provider,
    required this.time,
  });

  factory LocationFix.fromMap(Map<String, dynamic> map) {
    final millis = (map['time'] as num?)?.toInt() ?? 0;
    return LocationFix(
      latitude: toDoubleValue(map['latitude']),
      longitude: toDoubleValue(map['longitude']),
      accuracy: toDoubleValue(map['accuracy']),
      altitude: toDoubleValue(map['altitude']),
      speed: toDoubleValue(map['speed']),
      provider: map['provider'] as String? ?? 'unknown',
      time: DateTime.fromMillisecondsSinceEpoch(millis),
    );
  }

  final double latitude;
  final double longitude;
  final double accuracy;
  final double altitude;
  final double speed;
  final String provider;
  final DateTime time;

  String get coordinateText =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
}

/// A notification captured by the NotificationListenerService.
class CapturedNotification {
  const CapturedNotification({
    required this.key,
    required this.packageName,
    required this.appLabel,
    required this.title,
    required this.text,
    required this.bigText,
    required this.subText,
    required this.postTime,
    required this.isOngoing,
    required this.isClearable,
  });

  factory CapturedNotification.fromMap(Map<String, dynamic> map) {
    return CapturedNotification(
      key: map['key'] as String? ?? '',
      packageName: map['packageName'] as String? ?? '',
      appLabel: map['appLabel'] as String? ?? '',
      title: map['title'] as String? ?? '',
      text: map['text'] as String? ?? '',
      bigText: map['bigText'] as String? ?? '',
      subText: map['subText'] as String? ?? '',
      postTime: DateTime.fromMillisecondsSinceEpoch(
        (map['postTime'] as num?)?.toInt() ?? 0,
      ),
      isOngoing: toBoolValue(map['isOngoing']),
      isClearable: toBoolValue(map['isClearable']),
    );
  }

  final String key;
  final String packageName;
  final String appLabel;
  final String title;
  final String text;
  final String bigText;
  final String subText;
  final DateTime postTime;
  final bool isOngoing;
  final bool isClearable;

  String get displayText {
    if (bigText.isNotEmpty) return bigText;
    if (text.isNotEmpty) return text;
    return subText;
  }
}

/// Snapshot of every permission / service state that the UI cares about.
class AppStatus {
  const AppStatus({
    required this.fineLocation,
    required this.coarseLocation,
    required this.backgroundLocation,
    required this.postNotifications,
    required this.locationServiceRunning,
    required this.locationServiceError,
    required this.notificationListenerEnabled,
    required this.notificationCount,
    required this.accessibilityServiceEnabled,
    required this.sdkInt,
  });

  factory AppStatus.fromMap(Map<String, dynamic> map) {
    return AppStatus(
      fineLocation: toBoolValue(map['fineLocation']),
      coarseLocation: toBoolValue(map['coarseLocation']),
      backgroundLocation: toBoolValue(map['backgroundLocation']),
      postNotifications: toBoolValue(map['postNotifications']),
      locationServiceRunning: toBoolValue(map['locationServiceRunning']),
      locationServiceError: map['locationServiceError'] as String?,
      notificationListenerEnabled: toBoolValue(map['notificationListenerEnabled']),
      notificationCount: (map['notificationCount'] as num?)?.toInt() ?? 0,
      accessibilityServiceEnabled: toBoolValue(map['accessibilityServiceEnabled']),
      sdkInt: (map['sdkInt'] as num?)?.toInt() ?? 0,
    );
  }

  static const AppStatus empty = AppStatus(
    fineLocation: false,
    coarseLocation: false,
    backgroundLocation: false,
    postNotifications: false,
    locationServiceRunning: false,
    locationServiceError: null,
    notificationListenerEnabled: false,
    notificationCount: 0,
    accessibilityServiceEnabled: false,
    sdkInt: 0,
  );

  final bool fineLocation;
  final bool coarseLocation;
  final bool backgroundLocation;
  final bool postNotifications;
  final bool locationServiceRunning;
  final String? locationServiceError;
  final bool notificationListenerEnabled;
  final int notificationCount;
  final bool accessibilityServiceEnabled;
  final int sdkInt;

  bool get hasLocationPermission => fineLocation || coarseLocation;

  AppStatus copyWith({
    bool? fineLocation,
    bool? coarseLocation,
    bool? backgroundLocation,
    bool? postNotifications,
    bool? locationServiceRunning,
    String? locationServiceError,
    bool clearServiceError = false,
    bool? notificationListenerEnabled,
    int? notificationCount,
    bool? accessibilityServiceEnabled,
    int? sdkInt,
  }) {
    return AppStatus(
      fineLocation: fineLocation ?? this.fineLocation,
      coarseLocation: coarseLocation ?? this.coarseLocation,
      backgroundLocation: backgroundLocation ?? this.backgroundLocation,
      postNotifications: postNotifications ?? this.postNotifications,
      locationServiceRunning: locationServiceRunning ?? this.locationServiceRunning,
      locationServiceError:
          clearServiceError ? null : (locationServiceError ?? this.locationServiceError),
      notificationListenerEnabled:
          notificationListenerEnabled ?? this.notificationListenerEnabled,
      notificationCount: notificationCount ?? this.notificationCount,
      accessibilityServiceEnabled:
          accessibilityServiceEnabled ?? this.accessibilityServiceEnabled,
      sdkInt: sdkInt ?? this.sdkInt,
    );
  }
}
