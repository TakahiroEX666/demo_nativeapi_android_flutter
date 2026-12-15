import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../models.dart';
import '../widgets.dart';

class LocationPage extends StatelessWidget {
  const LocationPage({super.key, required this.controller});

  final AppController controller;

  Future<void> _copyCoordinates(BuildContext context) async {
    final fix = controller.lastFix;
    if (fix == null) return;
    await Clipboard.setData(ClipboardData(text: fix.coordinateText));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('คัดลอกพิกัดแล้ว')),
    );
  }

  Future<void> _requestBackground(BuildContext context) async {
    final message = await controller.requestBackgroundPermission();
    if (message == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 6)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, Widget? _) {
        final AppStatus status = controller.status;
        final LocationFix? fix = controller.lastFix;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            SectionCard(
              title: 'สิทธิ์การเข้าถึงตำแหน่ง (Permissions)',
              children: <Widget>[
                Wrap(
                  children: <Widget>[
                    StatusPill(
                      label: 'Fine location',
                      ok: status.fineLocation,
                    ),
                    StatusPill(
                      label: 'Coarse location',
                      ok: status.coarseLocation,
                    ),
                    StatusPill(
                      label: 'Background (Allow all the time)',
                      ok: status.backgroundLocation,
                    ),
                    StatusPill(
                      label: 'Notifications',
                      ok: status.postNotifications,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    FilledButton.icon(
                      onPressed: controller.requestForegroundPermissions,
                      icon: const Icon(Icons.my_location),
                      label: const Text('ขอสิทธิ์ Location'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _requestBackground(context),
                      icon: const Icon(Icons.location_searching),
                      label: const Text('ขอสิทธิ์ Background'),
                    ),
                    TextButton.icon(
                      onPressed: controller.openAppSettings,
                      icon: const Icon(Icons.settings),
                      label: const Text('App settings'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'หมายเหตุ: Android 11 ขึ้นไป ต้องเปิด "Allow all the time" '
                  'ในหน้า App settings > Permissions > Location',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            SectionCard(
              title: 'Background Location Service',
              trailing: StatusPill(
                label: status.locationServiceRunning ? 'RUNNING' : 'STOPPED',
                ok: status.locationServiceRunning,
              ),
              children: <Widget>[
                Text(
                  'Foreground service (type = location) จะทำงานต่อเนื่องแม้แอปอยู่ใน background '
                  'หรือปิดหน้าจอ และจะแสดง notification ค้างไว้',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    FilledButton.icon(
                      onPressed: status.locationServiceRunning
                          ? null
                          : controller.startLocationService,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('เริ่ม Service'),
                    ),
                    OutlinedButton.icon(
                      onPressed: status.locationServiceRunning
                          ? controller.stopLocationService
                          : null,
                      icon: const Icon(Icons.stop),
                      label: const Text('หยุด Service'),
                    ),
                  ],
                ),
                if (status.locationServiceError != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    'Error: ${status.locationServiceError}',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
              ],
            ),
            SectionCard(
              title: 'พิกัดปัจจุบัน (Realtime)',
              trailing: IconButton(
                tooltip: 'คัดลอกพิกัด',
                onPressed: fix == null ? null : () => _copyCoordinates(context),
                icon: const Icon(Icons.copy),
              ),
              children: <Widget>[
                if (fix == null)
                  const Text('ยังไม่มีข้อมูลพิกัด — กด "เริ่ม Service" เพื่อเริ่มอ่านตำแหน่ง')
                else ...<Widget>[
                  InfoRow(
                    label: 'Latitude',
                    value: fix.latitude.toStringAsFixed(6),
                  ),
                  InfoRow(
                    label: 'Longitude',
                    value: fix.longitude.toStringAsFixed(6),
                  ),
                  InfoRow(
                    label: 'Accuracy',
                    value: '${fix.accuracy.toStringAsFixed(1)} m',
                  ),
                  InfoRow(
                    label: 'Altitude',
                    value: '${fix.altitude.toStringAsFixed(1)} m',
                  ),
                  InfoRow(
                    label: 'Speed',
                    value: '${fix.speed.toStringAsFixed(2)} m/s',
                  ),
                  InfoRow(label: 'Provider', value: fix.provider),
                  InfoRow(label: 'Time', value: formatDateTime(fix.time)),
                ],
              ],
            ),
            if (controller.bridgeError != null)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    controller.bridgeError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
