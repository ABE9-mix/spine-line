import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../domain/posture_models.dart';
import '../../state/app_controller.dart';

class TrendsPage extends StatefulWidget {
  const TrendsPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<TrendsPage> createState() => _TrendsPageState();
}

class _TrendsPageState extends State<TrendsPage> {
  bool _month = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final week = widget.controller.weekStats;
    final values = _month ? _monthValues() : week.map((d) => d.score).toList();
    final labels = _month
        ? const ['1-5', '6-10', '11-15', '16-20', '21-25', '26-30']
        : week.map((d) => d.label).toList();
    final average = _average(values);
    final rangeSessions = _month ? _monthSessions() : _weekSessions();
    final issues = DemoData.issueSeconds(rangeSessions);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          Row(
            children: [
              Text('趋势', style: textTheme.displaySmall),
              const Spacer(),
              if (widget.controller.isDemoData)
                Chip(
                  avatar: const Icon(Icons.info_outline_rounded, size: 16),
                  label: const Text('示例数据'),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '看长期变化，不被某一天的数字绑架。',
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('周')),
              ButtonSegment(value: true, label: Text('月')),
            ],
            selected: {_month},
            onSelectionChanged: (selection) =>
                setState(() => _month = selection.first),
            showSelectedIcon: false,
            style: ButtonStyle(
              minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: scheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _month ? '近 30 天 · 5 天一组' : '本周',
                    style: textTheme.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        average == 0 ? '--' : '$average',
                        style: textTheme.displaySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 5, bottom: 5),
                        child: Text(
                          '平均分',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${widget.controller.streakDays} 天连续',
                        style: textTheme.labelMedium?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _TrendChart(
                    values: values,
                    labels: labels,
                    color: scheme.primary,
                    trackColor: scheme.surfaceContainerHighest,
                    labelColor: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: scheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _SmallStat(
                      value: '${_sumMinutes(rangeSessions) ~/ 60}h',
                      label: _month ? '近 30 天坐姿' : '本周坐姿',
                    ),
                  ),
                  _Divider(color: scheme.outlineVariant),
                  Expanded(
                    child: _SmallStat(
                      value: '${_avgBreaks(rangeSessions)}',
                      label: '平均起身',
                    ),
                  ),
                  _Divider(color: scheme.outlineVariant),
                  Expanded(
                    child: _SmallStat(
                      value: '${_best(rangeSessions)}',
                      label: '最佳一天',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text('异常分布', style: textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            '知道问题什么时候出现，比盯着分数更有用。',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            color: scheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
              child: issues.isEmpty
                  ? const ListTile(
                      leading: Icon(Icons.check_circle_outline_rounded),
                      title: Text('本周没有明显异常'),
                      subtitle: Text('保持现在的节奏就好。'),
                    )
                  : Column(
                      children: issues.entries
                          .toList()
                          .sortedByValue()
                          .take(4)
                          .map(
                            (entry) => _IssueRow(
                              label: entry.key.label,
                              value: entry.value,
                              color: entry.key == IssueKind.sedentary
                                  ? scheme.tertiary
                                  : scheme.error,
                            ),
                          )
                          .toList(),
                    ),
            ),
          ),
          const SizedBox(height: 28),
          Text('最近记录', style: textTheme.titleLarge),
          const SizedBox(height: 10),
          Card(
            color: scheme.surfaceContainerLow,
            child: Column(
              children: widget.controller.recentSessions
                  .take(3)
                  .map(
                    (session) => ListTile(
                      leading: const Icon(Icons.history_rounded),
                      title: Text(
                        '${session.score} 分 · ${session.view.fullLabel}',
                      ),
                      subtitle: Text(
                        '${_date(session.startedAt)} · ${session.duration.inMinutes} 分钟',
                      ),
                      trailing: Text(
                        '${session.breaks} 次起身',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  List<int> _monthValues() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = List<int>.filled(6, 0);
    for (var i = 0; i < 6; i++) {
      final end = today
          .add(const Duration(days: 1))
          .subtract(Duration(days: i * 5));
      final start = end.subtract(const Duration(days: 5));
      final matches = widget.controller.sessions
          .where((s) => s.startedAt.isAfter(start) && !s.startedAt.isAfter(end))
          .toList();
      result[5 - i] = DemoData.weightedScore(matches);
    }
    return result;
  }

  int _average(List<int> values) {
    final valid = values.where((value) => value > 0).toList();
    if (valid.isEmpty) return 0;
    return (valid.reduce((a, b) => a + b) / valid.length).round();
  }

  List<SessionRecord> _weekSessions() {
    final now = DateTime.now();
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 6));
    return widget.controller.sessions
        .where((session) => session.startedAt.isAfter(start))
        .toList();
  }

  List<SessionRecord> _monthSessions() {
    final now = DateTime.now();
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 29));
    return widget.controller.sessions
        .where((session) => session.startedAt.isAfter(start))
        .toList();
  }

  int _sumMinutes(List<SessionRecord> sessions) =>
      sessions.fold(0, (sum, session) => sum + session.duration.inMinutes);

  int _avgBreaks(List<SessionRecord> sessions) {
    if (sessions.isEmpty) return 0;
    return (sessions.fold<int>(0, (sum, s) => sum + s.breaks) / sessions.length)
        .round();
  }

  int _best(List<SessionRecord> sessions) => sessions.fold(
    0,
    (best, session) => session.score > best ? session.score : best,
  );

  String _date(DateTime value) =>
      '${value.month} 月 ${value.day} 日 ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({
    required this.values,
    required this.labels,
    required this.color,
    required this.trackColor,
    required this.labelColor,
  });

  final List<int> values;
  final List<String> labels;
  final Color color;
  final Color trackColor;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final maxValue = values.fold(
      100,
      (max, value) => value > max ? value : max,
    );
    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: values.asMap().entries.map((entry) {
          final value = entry.value;
          final height = value == 0
              ? 4.0
              : (value / maxValue * 104).clamp(4, 104).toDouble();
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  value == 0 ? '--' : '$value',
                  style: textTheme.labelSmall?.copyWith(color: labelColor),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 104,
                  width: 24,
                  alignment: Alignment.bottomCenter,
                  decoration: BoxDecoration(
                    color: trackColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: height,
                    width: 24,
                    decoration: BoxDecoration(
                      color: value >= 82 ? color : color.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  labels[entry.key],
                  style: textTheme.labelSmall?.copyWith(color: labelColor),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SmallStat extends StatelessWidget {
  const _SmallStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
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

class _Divider extends StatelessWidget {
  const _Divider({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 32,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: color,
    );
  }
}

class _IssueRow extends StatelessWidget {
  const _IssueRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 72, child: Text(label, style: textTheme.bodyMedium)),
          Expanded(
            child: LinearProgressIndicator(
              value: (value / 3600).clamp(0.04, 1),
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
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

extension on List<MapEntry<IssueKind, int>> {
  List<MapEntry<IssueKind, int>> sortedByValue() =>
      this..sort((a, b) => b.value.compareTo(a.value));
}
