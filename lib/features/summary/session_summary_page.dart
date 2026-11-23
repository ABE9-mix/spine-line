import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/visuals.dart';
import '../../domain/posture_models.dart';
import '../../state/app_controller.dart';
import '../monitor/monitor_page.dart';

class SessionSummaryPage extends StatelessWidget {
  const SessionSummaryPage({
    super.key,
    required this.record,
    required this.appController,
  });

  final SessionRecord record;
  final AppController appController;

  @override
  Widget build(BuildContext context) {
    final primary =
        record.issueSeconds.entries.where((e) => e.value > 0).toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    final topIssue = primary.isEmpty ? null : primary.first;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            children: [
              Row(
                children: [
                  RoundIconButton(
                    icon: Icons.close_rounded,
                    onTap: () =>
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst),
                    size: 42,
                  ),
                  const Spacer(),
                  Text('本次小结', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  const SizedBox(width: 42),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                record.score >= 86
                    ? '这一坐，\n背线很漂亮。'
                    : record.score >= 76
                    ? '这一坐，\n有松有紧。'
                    : '这一坐，\n身体有点累了。',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineLarge
                    ?.copyWith(fontSize: 32, height: 1.22),
              ),
              const SizedBox(height: 8),
              Text(
                _summaryMessage(record.score),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(height: 1.7),
              ),
              const SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    ScoreRing(
                      score: record.score,
                      size: 138,
                      stroke: 9,
                      color: record.score >= 82
                          ? AppColors.primary
                          : AppColors.warn,
                      trackColor: AppColors.bgDeep,
                      textColor: AppColors.ink,
                      label: '本次',
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryStat(
                            value: _duration(record.duration),
                            label: '专注时长',
                          ),
                        ),
                        _statDivider(),
                        Expanded(
                          child: _SummaryStat(
                            value: '${record.breaks}',
                            label: '起身次数',
                          ),
                        ),
                        _statDivider(),
                        Expanded(
                          child: _SummaryStat(
                            value: record.view.fullLabel,
                            label: '使用视角',
                            small: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SoftCard(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '坐姿分布',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Spacer(),
                        Text(
                          '共 ${record.duration.inMinutes} 分钟',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    IssueBars(
                      data: record.issueSeconds,
                      maxSeconds: record.duration.inSeconds,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (topIssue != null)
                SoftCard(
                  color: AppColors.primarySoft.withValues(alpha: 0.55),
                  border: false,
                  shadow: false,
                  padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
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
                          Icons.lightbulb_outline_rounded,
                          size: 18,
                          color: AppColors.primaryDeep,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '今天最常出现：${topIssue.key.label}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              topIssue.key.advice,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 1.6,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 22),
              PrimaryActionButton(
                label: '回到今日',
                icon: Icons.arrow_forward_rounded,
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) =>
                            MonitorPage(appController: appController),
                      ),
                    );
                  },
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('再测一次'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statDivider() => Container(
    width: 1,
    height: 34,
    color: AppColors.line,
    margin: const EdgeInsets.symmetric(horizontal: 12),
  );

  String _duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h == 0) return '${m}m';
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  String _summaryMessage(int score) {
    if (score >= 86) return '整体很稳。你不需要每一秒都完美，能觉察并回到自然的位置，就已经很好。';
    if (score >= 76) return '大部分时间都在不错的范围内。注意下午的疲劳段，给自己安排一次真正的起身。';
    return '今天身体前倾的时间偏长。下一次试着把屏幕抬高一点，让肩膀先松下来。';
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.value,
    required this.label,
    this.small = false,
  });
  final String value;
  final String label;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: small ? 13 : 19,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.muted),
        ),
      ],
    );
  }
}
