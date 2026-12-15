import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models.dart';
import '../widgets.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, Widget? _) {
        final AppStatus status = controller.status;
        final List<CapturedNotification> items = controller.notifications;

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: items.length + 1,
          itemBuilder: (BuildContext context, int index) {
            if (index == 0) {
              return _header(context, status, items.length);
            }
            return _NotificationTile(item: items[index - 1]);
          },
        );
      },
    );
  }

  Widget _header(BuildContext context, AppStatus status, int count) {
    final bool enabled = status.notificationListenerEnabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionCard(
          title: 'Notification Listener',
          trailing: StatusPill(
            label: enabled ? 'ENABLED' : 'DISABLED',
            ok: enabled,
          ),
          children: <Widget>[
            Text(
              'NotificationListenerService จะรับ notification ของทุกแอปแบบ realtime '
              'แล้วส่งเข้า Flutter ผ่าน EventChannel (ข้าม notification ของแอปตัวเอง)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            InfoRow(
              label: 'Component',
              value: 'com.example.nativeapi_demo/
.DemoNotificationListenerService',
            ),
            InfoRow(label: 'รายการที่จับได้', value: '$count รายการ'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: controller.openNotificationListenerSettings,
                  icon: const Icon(Icons.notifications_active),
                  label: const Text('เปิดหน้า Notification access'),
                ),
                OutlinedButton.icon(
                  onPressed: count == 0 ? null : controller.clearNotifications,
                  icon: const Icon(Icons.delete_sweep),
                  label: const Text('ล้างรายการ'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'วิธีเปิดใช้งาน: กดปุ่มด้านบน แล้วเปิดสวิตช์ "NativeAPI Demo – '
              'Notification Listener" จากนั้นกด "Allow"',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                enabled
                    ? 'ยังไม่มี notification — ลองให้แอปอื่นส่ง notification ดู'
                    : 'ยังไม่ได้เปิดสิทธิ์ Notification access',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final CapturedNotification item;

  @override
  Widget build(BuildContext context) {
    final String body = item.displayText;
    final String initial = item.appLabel.isEmpty
        ? '?'
        : item.appLabel.characters.first.toUpperCase();

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            CircleAvatar(
              radius: 18,
              child: Text(initial),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          item.appLabel,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        formatDateTime(item.postTime),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.packageName,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (item.title.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(item.title),
                  ],
                  if (body.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      body,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (item.isOngoing || !item.isClearable) ...<Widget>[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: <Widget>[
                        if (item.isOngoing)
                          const Chip(
                            label: Text('ongoing', style: TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                          ),
                        if (!item.isClearable)
                          const Chip(
                            label: Text('not clearable', style: TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
