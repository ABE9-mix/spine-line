import 'package:flutter/material.dart';

class CalibrationPage extends StatelessWidget {
  const CalibrationPage({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('校准坐姿')),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              '先让身体回到\n自然的位置。',
              style: textTheme.displaySmall?.copyWith(height: 1.15),
            ),
            const SizedBox(height: 12),
            Text(
              '校准会用你平常工作时的坐姿作为参照，而不是一个标准模板。',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Card(
              color: scheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      Icons.accessibility_new_rounded,
                      size: 64,
                      color: scheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text('保持自然坐姿', style: textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      '不用刻意挺到最直，平常工作时的状态就好。',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const _CalibrationTip(
              icon: Icons.height_rounded,
              title: '镜头与肩同高',
              body: '手机放稳，画面里能看到肩膀、髋部和膝盖。',
            ),
            const _CalibrationTip(
              icon: Icons.social_distance_rounded,
              title: '距离 1–1.5 米',
              body: '太近会丢失下半身，太远关键点会变小。',
            ),
            const _CalibrationTip(
              icon: Icons.chair_outlined,
              title: '双脚自然落地',
              body: '让身体重量落在坐骨上，不要悬空或交叉腿。',
            ),
            const SizedBox(height: 16),
            Text(
              '校准 baseline 尚未接入当前版本，暂时使用默认阈值。',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            onPressed: null,
            icon: const Icon(Icons.hourglass_empty_rounded),
            label: const Text('校准接口准备中'),
          ),
        ),
      ),
    );
  }
}

class _CalibrationTip extends StatelessWidget {
  const _CalibrationTip({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, color: scheme.primary),
      title: Text(title),
      subtitle: Text(body),
      contentPadding: EdgeInsets.zero,
    );
  }
}
