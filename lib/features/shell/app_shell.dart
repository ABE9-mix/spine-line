import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../state/app_controller.dart';
import '../home/home_page.dart';
import '../monitor/monitor_page.dart';
import '../settings/settings_page.dart';
import '../trends/trends_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    this.initialIndex = 0,
    this.openMonitorOnStart = false,
  });

  final AppController controller;
  final int initialIndex;
  final bool openMonitorOnStart;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _index = widget.initialIndex;

  @override
  void initState() {
    super.initState();
    if (widget.openMonitorOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openMonitor();
      });
    }
  }

  void _openMonitor() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MonitorPage(appController: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(controller: widget.controller, onStartMonitor: _openMonitor),
      TrendsPage(controller: widget.controller),
      SettingsPage(controller: widget.controller),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: _BottomDock(
        index: _index,
        onChanged: (value) => setState(() => _index = value),
      ),
    );
  }
}

class _BottomDock extends StatelessWidget {
  const _BottomDock({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = const [
      _DockData('今日', Icons.wb_sunny_outlined, Icons.wb_sunny_rounded),
      _DockData('趋势', Icons.insights_outlined, Icons.insights_rounded),
      _DockData('设置', Icons.tune_outlined, Icons.tune_rounded),
    ];
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(18, 0, 18, 10),
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.line),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A1E3A29),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: items.asMap().entries.map((entry) {
            final active = index == entry.key;
            final item = entry.value;
            return Expanded(
              child: InkWell(
                onTap: () => onChanged(entry.key),
                borderRadius: BorderRadius.circular(18),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                      width: 42,
                      height: 30,
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.primarySoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        active ? item.activeIcon : item.icon,
                        size: 19,
                        color: active
                            ? AppColors.primaryDeep
                            : AppColors.mutedLight,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                        color: active
                            ? AppColors.primaryDeep
                            : AppColors.mutedLight,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _DockData {
  const _DockData(this.label, this.icon, this.activeIcon);
  final String label;
  final IconData icon;
  final IconData activeIcon;
}
