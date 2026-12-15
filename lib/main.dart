import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'src/app_controller.dart';
import 'src/pages/accessibility_page.dart';
import 'src/pages/location_page.dart';
import 'src/pages/notifications_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const NativeApiDemoApp());
}

class NativeApiDemoApp extends StatefulWidget {
  const NativeApiDemoApp({super.key});

  @override
  State<NativeApiDemoApp> createState() => _NativeApiDemoAppState();
}

class _NativeApiDemoAppState extends State<NativeApiDemoApp> {
  final AppController _controller = AppController();

  @override
  void initState() {
    super.initState();
    unawaited(_controller.init());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color seed = Color(0xFF0B57D0);
    return MaterialApp(
      title: 'NativeAPI Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: seed),
      darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark),
      home: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('NativeAPI Demo'),
            bottom: const TabBar(
              tabs: <Widget>[
                Tab(icon: Icon(Icons.location_on), text: 'Location'),
                Tab(icon: Icon(Icons.accessibility_new), text: 'Accessibility'),
                Tab(icon: Icon(Icons.notifications_active), text: 'Notifications'),
              ],
            ),
          ),
          body: TabBarView(
            children: <Widget>[
              LocationPage(controller: _controller),
              AccessibilityPage(controller: _controller),
              NotificationsPage(controller: _controller),
            ],
          ),
        ),
      ),
    );
  }
}
