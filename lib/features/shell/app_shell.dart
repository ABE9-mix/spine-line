import 'package:flutter/material.dart';

import '../../state/app_controller.dart';
import '../monitor/monitor_page.dart';
import '../settings/settings_page.dart';
import '../trends/trends_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller, this.initialIndex = 0});

  final AppController controller;
  final int initialIndex;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _index = widget.initialIndex.clamp(0, 2);

  @override
  Widget build(BuildContext context) {
    // 监测是第一个一级 destination；IndexedStack 让切到趋势/设置时
    // MonitorView 的 State、CameraController 和计时器继续存活。
    final pages = <Widget>[
      MonitorView(appController: widget.controller),
      TrendsPage(controller: widget.controller),
      SettingsPage(controller: widget.controller),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.visibility_outlined),
            selectedIcon: Icon(Icons.visibility_rounded),
            label: '监测',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: '趋势',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune_rounded),
            label: '设置',
          ),
        ],
      ),
    );
  }
}
