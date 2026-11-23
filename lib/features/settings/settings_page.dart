import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/charts.dart';
import '../../domain/posture_models.dart';
import '../../state/app_controller.dart';
import '../calibration/calibration_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.settings;
        return SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Row(
                      children: [
                        const BrandMark(compact: true),
                        const Spacer(),
                        AppPill(
                          label: 'v0.1.0',
                          background: AppColors.surface,
                          foreground: AppColors.muted,
                          border: const BorderSide(color: AppColors.line),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    Text(
                      '设置',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '所有偏好都保存在本机，随时可以关掉。',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    const SizedBox(height: 20),
                    _PrivacyCard(),
                    const SizedBox(height: 26),
                    const SectionHeader(
                      title: '提醒',
                      subtitle: '不是监督，是给身体一个温和的提示。',
                    ),
                    SoftCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          ToggleRow(
                            icon: Icons.accessibility_new_rounded,
                            title: '坐姿提醒',
                            subtitle: '头前伸、驼背、歪头等姿态持续时提醒',
                            value: s.postureAlerts,
                            onChanged: (v) => controller.updateSettings(
                              s.copyWith(postureAlerts: v),
                            ),
                          ),
                          ToggleRow(
                            icon: Icons.timer_outlined,
                            title: '久坐提醒',
                            subtitle: '连续坐着达到设定时长后，提示起身',
                            value: s.sedentaryAlerts,
                            onChanged: (v) => controller.updateSettings(
                              s.copyWith(sedentaryAlerts: v),
                            ),
                          ),
                          ToggleRow(
                            icon: Icons.volume_up_outlined,
                            title: '提示音',
                            subtitle: '使用系统提示音，不上传声音',
                            value: s.sound,
                            onChanged: (v) =>
                                controller.updateSettings(s.copyWith(sound: v)),
                          ),
                          ToggleRow(
                            icon: Icons.vibration_rounded,
                            title: '触感反馈',
                            subtitle: '提醒时轻轻震动一下',
                            value: s.haptics,
                            onChanged: (v) => controller.updateSettings(
                              s.copyWith(haptics: v),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    const SectionHeader(
                      title: '检测',
                      subtitle: '根据你的桌面和使用习惯调整。',
                    ),
                    SoftCard(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '视角',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '自动会根据肩宽和耳朵可见性判断。',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: 156,
                                child: SegmentedControl<PostureView>(
                                  values: const [
                                    PostureView.auto,
                                    PostureView.front,
                                    PostureView.side,
                                  ],
                                  selected: s.viewPreference,
                                  labelFor: (v) => v.label,
                                  onChanged: (v) => controller.updateSettings(
                                    s.copyWith(viewPreference: v),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _SliderRow(
                            title: '提醒灵敏度',
                            value: s.sensitivity,
                            label: s.sensitivity <= 0.9
                                ? '宽松'
                                : (s.sensitivity >= 1.15 ? '敏感' : '标准'),
                            onChanged: (v) => controller.updateSettings(
                              s.copyWith(sensitivity: v),
                            ),
                          ),
                          const SizedBox(height: 4),
                          _SliderRow(
                            title: '久坐时长',
                            value: s.sitReminderMinutes.toDouble(),
                            min: 20,
                            max: 90,
                            divisions: 14,
                            label: '${s.sitReminderMinutes} 分钟',
                            onChanged: (v) => controller.updateSettings(
                              s.copyWith(sitReminderMinutes: v.round()),
                            ),
                          ),
                          const SizedBox(height: 6),
                          SettingValueRow(
                            icon: Icons.center_focus_strong_rounded,
                            title: '校准坐姿',
                            subtitle: '用 5 秒记录你的自然坐姿基线',
                            value: '开始',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CalibrationPage(
                                  onCompleted: () {
                                    Navigator.of(context).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('校准完成，已记录你的自然坐姿'),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    const SectionHeader(title: '数据'),
                    SoftCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          SettingValueRow(
                            icon: Icons.storage_outlined,
                            title: '记录存储',
                            subtitle: '只在本机保存分数和姿态片段，不保存视频',
                            value: '${controller.sessions.length} 次',
                            onTap: () {},
                          ),
                          SettingValueRow(
                            icon: Icons.delete_outline_rounded,
                            title: '清空记录',
                            subtitle: '删除本机的所有监测记录',
                            value: '',
                            onTap: () => _confirmClear(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    const SectionHeader(title: '关于'),
                    SoftCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 4,
                      ),
                      child: const Column(
                        children: [
                          SettingValueRow(
                            icon: Icons.privacy_tip_outlined,
                            title: '隐私说明',
                            subtitle: '无账号、无云端、无广告；断网也能用',
                            value: '查看',
                            onTap: _noop,
                          ),
                          SettingValueRow(
                            icon: Icons.info_outline_rounded,
                            title: '脊线',
                            subtitle: '纯本地视觉坐姿提醒 · MiSans 字体',
                            value: '0.1.0',
                            onTap: _noop,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Center(
                      child: Text(
                        '坐得久，也要坐得好。',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.2,
                          color: AppColors.muted.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static void _noop() {}

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.lineStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text('清空所有记录？', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              '这不会影响你的设置，但本机保存的历史会消失。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('取消'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.bad,
                    ),
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('清空'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (ok == true) await controller.clearSessionData();
  }
}

class _PrivacyCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.primarySoft.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.10)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: AppColors.primaryDeep,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '本地模式',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(width: 7),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '模型随 App 一起安装，画面不出手机。没有账号，也没有云端上传。',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(height: 1.55),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.title,
    required this.value,
    required this.label,
    required this.onChanged,
    this.min = 0.7,
    this.max = 1.3,
    this.divisions = 6,
  });

  final String title;
  final double value;
  final String label;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final int divisions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.inkSoft,
              ),
            ),
            const Spacer(),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDeep,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
