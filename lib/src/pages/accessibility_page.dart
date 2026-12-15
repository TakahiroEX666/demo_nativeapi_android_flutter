import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models.dart';
import '../widgets.dart';

class AccessibilityPage extends StatelessWidget {
  const AccessibilityPage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, Widget? _) {
        final AppStatus status = controller.status;
        final bool enabled = status.accessibilityServiceEnabled;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            SectionCard(
              title: 'Accessibility Service (Stub)',
              trailing: StatusPill(
                label: enabled ? 'ENABLED' : 'DISABLED',
                ok: enabled,
              ),
              children: <Widget>[
                Text(
                  'service นี้ถูกประกาศใน AndroidManifest.xml พร้อม '
                  'permission BIND_ACCESSIBILITY_SERVICE และไฟล์ config '
                  'res/xml/accessibility_service_config.xml แล้ว '
                  'แต่ยังไม่มีการทำงานใด ๆ (onAccessibilityEvent ว่างเปล่า)',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                InfoRow(
                  label: 'Component',
                  value: 'com.example.nativeapi_demo/\n.DemoAccessibilityService',
                ),
                InfoRow(
                  label: 'SDK',
                  value: 'Android API ${status.sdkInt}',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: controller.openAccessibilitySettings,
                  icon: const Icon(Icons.accessibility_new),
                  label: const Text('เปิดหน้า Accessibility Settings'),
                ),
                const SizedBox(height: 12),
                Text(
                  'วิธีเปิดใช้งาน:\n'
                  '1. กดปุ่มด้านบน\n'
                  '2. เลือก "Downloaded apps" (หรือ Installed apps)\n'
                  '3. เลือก "NativeAPI Demo – Accessibility (stub)"\n'
                  '4. เปิดสวิตช์ แล้วกด Allow',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
