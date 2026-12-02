import 'package:flutter/material.dart';

import '../../domain/posture_models.dart';
import '../../state/app_controller.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final settings = controller.settings;
        final scheme = Theme.of(context).colorScheme;
        final textTheme = Theme.of(context).textTheme;

        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
            children: [
              Text('设置', style: textTheme.displaySmall),
              const SizedBox(height: 4),
              Text(
                '所有偏好保存在本机，随时可以关掉。',
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Card(
                color: scheme.primaryContainer.withValues(alpha: 0.5),
                child: ListTile(
                  minVerticalPadding: 16,
                  leading: Icon(
                    Icons.lock_outline_rounded,
                    color: scheme.primary,
                  ),
                  title: const Text('本地模式'),
                  subtitle: const Text('模型随 App 安装，画面不出手机；没有账号，也没有云端上传。'),
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle('提醒'),
              Card(
                color: scheme.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.accessibility_new_rounded),
                      title: const Text('坐姿提醒'),
                      subtitle: const Text('持续前倾、驼背或歪头时提醒'),
                      value: settings.postureAlerts,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(postureAlerts: value),
                      ),
                    ),
                    Divider(height: 1, color: scheme.outlineVariant),
                    SwitchListTile(
                      secondary: const Icon(Icons.timer_outlined),
                      title: const Text('久坐提醒'),
                      subtitle: Text(
                        '连续坐 ${settings.sitReminderMinutes} 分钟后提示起身',
                      ),
                      value: settings.sedentaryAlerts,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(sedentaryAlerts: value),
                      ),
                    ),
                    Divider(height: 1, color: scheme.outlineVariant),
                    SwitchListTile(
                      secondary: const Icon(Icons.volume_up_outlined),
                      title: const Text('提示音'),
                      subtitle: const Text('使用系统提示音，不上传声音'),
                      value: settings.sound,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(sound: value),
                      ),
                    ),
                    Divider(height: 1, color: scheme.outlineVariant),
                    SwitchListTile(
                      secondary: const Icon(Icons.vibration_rounded),
                      title: const Text('触感反馈'),
                      subtitle: const Text('提醒时轻轻震动一下'),
                      value: settings.haptics,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(haptics: value),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle('检测'),
              Card(
                color: scheme.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.center_focus_strong_rounded),
                      title: const Text('视角偏好'),
                      subtitle: const Text('自动会根据肩宽和耳朵可见性判断'),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: SegmentedButton<PostureView>(
                        segments: const [
                          ButtonSegment(
                            value: PostureView.auto,
                            label: Text('自动'),
                          ),
                          ButtonSegment(
                            value: PostureView.front,
                            label: Text('正面'),
                          ),
                          ButtonSegment(
                            value: PostureView.side,
                            label: Text('侧面'),
                          ),
                        ],
                        selected: {settings.viewPreference},
                        onSelectionChanged: (selection) =>
                            controller.updateSettings(
                              settings.copyWith(
                                viewPreference: selection.first,
                              ),
                            ),
                        showSelectedIcon: false,
                        expandedInsets: EdgeInsets.zero,
                        style: ButtonStyle(
                          minimumSize: const WidgetStatePropertyAll(
                            Size(0, 48),
                          ),
                        ),
                      ),
                    ),
                    Divider(height: 1, color: scheme.outlineVariant),
                    SwitchListTile(
                      secondary: const Icon(Icons.polyline_outlined),
                      title: const Text('显示骨架'),
                      subtitle: const Text('调试用，默认关闭；不同机型左右映射可能不同'),
                      value: settings.showSkeleton,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(showSkeleton: value),
                      ),
                    ),
                    Divider(height: 1, color: scheme.outlineVariant),
                    _SliderTile(
                      title: '提醒灵敏度',
                      subtitle: _sensitivityLabel(settings.sensitivity),
                      value: settings.sensitivity,
                      min: 0.7,
                      max: 1.3,
                      divisions: 6,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(sensitivity: value),
                      ),
                    ),
                    Divider(height: 1, color: scheme.outlineVariant),
                    _SliderTile(
                      title: '久坐间隔',
                      subtitle: '${settings.sitReminderMinutes} 分钟',
                      value: settings.sitReminderMinutes.toDouble(),
                      min: 20,
                      max: 90,
                      divisions: 14,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(sitReminderMinutes: value.round()),
                      ),
                    ),
                    Divider(height: 1, color: scheme.outlineVariant),
                    const ListTile(
                      enabled: false,
                      leading: Icon(Icons.tune_rounded),
                      title: Text('校准坐姿'),
                      subtitle: Text('校准接口准备中，当前使用默认阈值'),
                      trailing: Icon(Icons.hourglass_empty_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle('数据'),
              Card(
                color: scheme.surfaceContainerLow,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.storage_outlined),
                      title: const Text('记录存储'),
                      subtitle: Text('本机保存 ${controller.sessions.length} 次监测'),
                      trailing: const Icon(Icons.lock_outline_rounded),
                    ),
                    Divider(height: 1, color: scheme.outlineVariant),
                    ListTile(
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: scheme.error,
                      ),
                      title: Text(
                        '清空记录',
                        style: TextStyle(color: scheme.error),
                      ),
                      onTap: () => _confirmClear(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle('关于'),
              Card(
                color: scheme.surfaceContainerLow,
                child: const Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.privacy_tip_outlined),
                      title: Text('隐私说明'),
                      subtitle: Text('无账号、无云端、无广告；断网也能用'),
                    ),
                    ListTile(
                      leading: Icon(Icons.info_outline_rounded),
                      title: Text('脊线'),
                      subtitle: Text('纯本地视觉坐姿提醒 · MiSans 字体'),
                      trailing: Text('0.1.0'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  '坐得久，也要坐得好。',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _sensitivityLabel(double value) {
    if (value <= 0.9) return '宽松';
    if (value >= 1.15) return '敏感';
    return '标准';
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空所有记录？'),
        content: const Text('这不会影响你的设置，但本机保存的历史会消失。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (ok == true) await controller.clearSessionData();
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title)),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            label: subtitle,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
