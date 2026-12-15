# NativeAPI Demo (Android 16 / API 36)

แอป Flutter (เฉพาะ Android) สำหรับทดสอบ native API 3 ตัวบน **Android 16 (API 36)** โดยไม่ใช้ third-party plugin เลย
(ใช้ Kotlin Platform Channel + EventChannel ของตัวเองทั้งหมด ทำให้ build บน GitHub Actions เสถียร)

| ฟีเจอร์ | รายละเอียด |
|---|---|
| **Location Access** | แสดงพิกัด (lat/lng/accuracy/altitude/speed/provider/time) แบบ realtime ในหน้า UI และรองรับ **Background** ผ่าน Foreground Service (type = `location`) |
| **Accessibility Service** | ประกาศ service + config ไว้ให้เปิดใช้งานได้จริง แต่ยัง**ไม่ทำงานอะไร** (stub) |
| **Notification Listener** | ตรวจจับ notification ของ**ทุกแอป**แบบ realtime แล้วแสดงใน UI (posted / removed) |

---

## 1. โครงสร้างโปรเจกต์

```
.github/workflows/build-apk.yml        -> GitHub Actions สร้าง APK (release + debug)
pubspec.yaml
lib/
  main.dart                            -> MaterialApp + 3 แท็บ
  src/models.dart                      -> โมเดลข้อมูล + helper
  src/native_bridge.dart               -> MethodChannel / EventChannel (Dart side)
  src/app_controller.dart              -> state + stream subscription
  src/widgets.dart                     -> widget ที่ใช้ร่วมกัน
  src/pages/location_page.dart         -> แท็บ Location
  src/pages/accessibility_page.dart    -> แท็บ Accessibility
  src/pages/notifications_page.dart    -> แท็บ Notifications
android/
  settings.gradle.kts / build.gradle.kts / gradle.properties
  gradle/wrapper/gradle-wrapper.properties
  app/build.gradle.kts                 -> applicationId, minSdk 36, targetSdk 36
  app/src/main/AndroidManifest.xml     -> permissions + 3 services
  app/src/main/res/xml/accessibility_service_config.xml
  app/src/main/kotlin/com/example/nativeapi_demo/
    MainActivity.kt                    -> platform channels + ขอ permission + เปิดหน้า Settings
    LocationForegroundService.kt       -> background location (foreground service)
    LocationStore.kt                   -> เก็บพิกัดล่าสุด + สถานะ service
    DemoNotificationListenerService.kt -> NotificationListenerService
    NotificationStore.kt               -> เก็บรายการ notification ล่าสุด 200 รายการ
    DemoAccessibilityService.kt        -> AccessibilityService (stub)
    DemoBridge.kt                      -> ส่ง event ไป Flutter (main thread)
```

## 2. เวอร์ชันที่ใช้

| ของ | เวอร์ชัน | หมายเหตุ |
|---|---|---|
| Flutter | `3.50.3` (stable) | ตรึงเวอร์ชันไว้ใน workflow |
| Dart | 3.14.x | |
| Android Gradle Plugin | `9.3.1` | ตาม template ของ Flutter 3.50.3 |
| Kotlin Gradle Plugin | `2.4.20` | |
| Gradle | `9.5.0` | ไฟล์ wrapper (jar/gradlew) ให้ Flutter tool inject ให้เองตอน build |
| compileSdk / targetSdk / minSdk | `36` | Android 16 |

> หมายเหตุ: repo นี้ไม่เก็บ `gradlew`, `gradlew.bat` และ `gradle-wrapper.jar` (binary)
> เพราะ Flutter tool จะ copy จาก SDK cache ให้อัตโนมัติก่อน build

## 3. Build APK ผ่าน GitHub Actions

workflow นี้ตั้งเป็น **manual run เท่านั้น** (`on: workflow_dispatch`) ไม่ build อัตโนมัติตอน push

1. push โค้ดขึ้น GitHub
2. ไปที่แท็บ **Actions** → เลือก workflow **Build Android APK** → กด **Run workflow** (เลือก branch แล้วกด Run)
3. เมื่อเสร็จ ดาวน์โหลดไฟล์ APK ได้จาก **Artifacts** ของ run นั้น
   - `nativeapi-demo-release-apk` → `app-release.apk`
   - `nativeapi-demo-debug-apk` → `app-debug.apk`

APK ที่ได้จะ sign ด้วย debug key (ตาม template ของ Flutter) จึงติดตั้งบนเครื่องทดสอบได้ทันที

### Build บนเครื่องตัวเอง (ถ้ามี Flutter 3.50.3 + JDK 17 + Android SDK 36)

```bash
flutter pub get
flutter build apk --release
# ไฟล์อยู่ที่ build/app/outputs/flutter-apk/app-release.apk
```

## 4. วิธีทดสอบบนเครื่อง Android 16

### 4.1 Location (รวม Background)

1. เปิดแอป → แท็บ **Location** → กด **ขอสิทธิ์ Location** แล้วตอบ **While using the app**
2. กด **ขอสิทธิ์ Background** → ระบบจะเปิดหน้า *App settings* → **Permissions → Location → Allow all the time**
3. กลับมาเข้าแอป → กด **เริ่ม Service**
   - จะมี notification "Location tracking is on" ค้างอยู่ใน status bar (foreground service, type = location)
   - พิกัดจะอัปเดตทุก ~2 วินาที (GPS + Network provider)
4. กดปุ่ม Home หรือปิดหน้าจอ แล้วรอ 1-2 นาที กลับมาเข้าแอป → พิกัดยังเดินอยู่ (background working)
5. กด **หยุด Service** เพื่อหยุด

### 4.2 Accessibility Service (stub)

1. แท็บ **Accessibility** → กด **เปิดหน้า Accessibility Settings**
2. เลือก **Downloaded apps** → **NativeAPI Demo – Accessibility (stub)** → เปิดสวิตช์ → Allow
3. กลับมาเข้าแอป สถานะจะเปลี่ยนเป็น **ENABLED** (แอป poll สถานะทุก 2 วินาที)
4. service นี้ยังไม่ทำอะไร (onAccessibilityEvent ว่างเปล่า) ตามที่ต้องการ

### 4.3 Notification Listener

1. แท็บ **Notifications** → กด **เปิดหน้า Notification access**
2. เปิดสวิตช์ **NativeAPI Demo – Notification Listener** → Allow
3. กลับมาเข้าแอป สถานะจะเป็น **ENABLED**
4. ให้แอปอื่น (เช่น ตั้งค่า / นาฬิกา / แชท) ยิง notification → รายการจะขึ้นทันที
   และจะถูกลบออกจากรายการเมื่อ notification นั้นถูก dismiss

## 5. รายละเอียดทางเทคนิค (Android 16)

### Permissions ที่ประกาศใน `AndroidManifest.xml`

```xml
ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION, ACCESS_BACKGROUND_LOCATION
FOREGROUND_SERVICE, FOREGROUND_SERVICE_LOCATION
POST_NOTIFICATIONS
```

### Foreground Service

```xml
<service
    android:name=".LocationForegroundService"
    android:exported="false"
    android:foregroundServiceType="location" />
```

- เรียก `startForeground(id, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)` (บังคับตั้งแต่ Android 14)
- ใช้ `LocationManager` (GPS_PROVIDER + NETWORK_PROVIDER) ของ framework ล้วน ไม่ต้องใช้ Google Play Services
- ต้องเริ่ม service ขณะแอปอยู่ foreground (ข้อจำกัดของ Android 12+)

### NotificationListenerService

```xml
<service
    android:name=".DemoNotificationListenerService"
    android:permission="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE"
    android:exported="true">
    <intent-filter>
        <action android:name="android.service.notification.NotificationListenerService" />
    </intent-filter>
</service>
```

### AccessibilityService

```xml
<service
    android:name=".DemoAccessibilityService"
    android:permission="android.permission.BIND_ACCESSIBILITY_SERVICE"
    android:exported="true">
    <intent-filter>
        <action android:name="android.accessibilityservice.AccessibilityService" />
    </intent-filter>
    <meta-data
        android:name="android.accessibilityservice"
        android:resource="@xml/accessibility_service_config" />
</service>
```

### Platform Channels

| ช่อง | ชนิด | ใช้ทำอะไร |
|---|---|---|
| `com.example.nativeapi_demo/methods` | MethodChannel | getStatus, request*Permissions, start/stopLocationService, open*Settings, clearNotifications |
| `com.example.nativeapi_demo/location_events` | EventChannel | ส่งพิกัดใหม่ + สถานะ service |
| `com.example.nativeapi_demo/notification_events` | EventChannel | snapshot / posted / removed |

### Android 16 tips

- แอป target 36 ถูกบังคับ **edge-to-edge** (opt-out ไม่ได้แล้ว) → UI ใช้ `SafeArea` / `ListView` padding จึงไม่ชน status bar
- ถ้าไม่ต้องการให้ service ถูกฆ่า ควรปิด Battery optimization ของแอปในเครื่องทดสอบ
