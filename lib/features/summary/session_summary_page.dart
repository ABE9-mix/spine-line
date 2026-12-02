import 'package:flutter/material.dart';

import '../../domain/posture_models.dart';
import '../../state/app_controller.dart';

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
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final issues =
        record.issueSeconds.entries.where((entry) => entry.value > 0).toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    final topIssue = issues.isEmpty ? null : issues.first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('本次小结'),
        leading: IconButton(
          tooltip: '回到今日',
          onPressed: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
          icon: const Icon(Icons.close_rounded),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              record.score >= 86
                  ? '这一坐，\n背线很漂亮。'
                  : record.score >= 76
                  ? '这一坐，\n有松有紧。'
                  : '这一坐，\n身体有点累了。',
              style: textTheme.displaySmall?.copyWith(height: 1.15),
            ),
            const SizedBox(height: 10),
            Text(
              _summaryMessage(record.score),
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 22),
            Card(
              color: scheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    SizedBox(
                      width: 132,
                      height: 132,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 132,
                            height: 132,
                            child: CircularProgressIndicator(
                              value: record.score / 100,
                              strokeWidth: 10,
                              backgroundColor: scheme.surfaceContainerHighest,
                              color: record.score >= 82
                                  ? scheme.primary
                                  : scheme.tertiary,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${record.score}',
                                style: textTheme.displaySmall?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Text(
                                '本次',
                                style: textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryStat(
                            value: _duration(record.duration),
                            label: '专注时长',
                          ),
                        ),
                        _divider(scheme),
                        Expanded(
                          child: _SummaryStat(
                            value: '${record.breaks}',
                            label: '起身次数',
                          ),
                        ),
                        _divider(scheme),
                        Expanded(
                          child: _SummaryStat(
                            value: record.view.label,
                            label: '使用视角',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('坐姿分布', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            Card(
              color: scheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
                child: issues.isEmpty
                    ? const ListTile(
                        leading: Icon(Icons.check_circle_outline_rounded),
                        title: Text('这次没有明显异常'),
                        subtitle: Text('保持现在的节奏就好。'),
                      )
                    : Column(
                        children: issues
                            .map(
                              (entry) => _IssueRow(
                                label: entry.key.label,
                                value: entry.value,
                                total: record.duration.inSeconds,
                                color: entry.key == IssueKind.sedentary
                                    ? scheme.tertiary
                                    : scheme.error,
                              ),
                            )
                            .toList(),
                      ),
              ),
            ),
            if (topIssue != null) ...[
              const SizedBox(height: 16),
              Card(
                color: scheme.tertiaryContainer,
                child: ListTile(
                  leading: Icon(
                    Icons.lightbulb_outline_rounded,
                    color: scheme.tertiary,
                  ),
                  title: Text('最常出现：${topIssue.key.label}'),
                  subtitle: Text(topIssue.key.advice),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('回到监测'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.replay_rounded),
              label: const Text('再测一次'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider(ColorScheme scheme) => Container(
    width: 1,
    height: 36,
    margin: const EdgeInsets.symmetric(horizontal: 10),
    color: scheme.outlineVariant,
  );

  String _duration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours == 0) return '${minutes}m';
    return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
  }

  String _summaryMessage(int score) {
    if (score >= 86) return '整体很稳。能觉察并回到自然的位置，就已经很好。';
    if (score >= 76) return '大部分时间都在不错的范围内。注意下午的疲劳段，给自己一次真正的起身。';
    return '今天身体前倾的时间偏长。下一次试着把屏幕抬高一点，让肩膀先松下来。';
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _IssueRow extends StatelessWidget {
  const _IssueRow({
    required this.label,
    required this.value,
    required this.total,
    required this.color,
  });

  final String label;
  final int value;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 78, child: Text(label, style: textTheme.bodyMedium)),
          Expanded(
            child: LinearProgressIndicator(
              value: total <= 0 ? 0 : (value / total).clamp(0, 1),
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: color,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${value ~/ 60} 分',
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
