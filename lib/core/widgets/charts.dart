import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../domain/posture_models.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';

class SegmentedControl<T> extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.values,
    required this.selected,
    required this.labelFor,
    required this.onChanged,
    this.height = 40,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelFor;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.bgDeep,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: values.map((value) {
          final active = value == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(value),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: active ? AppColors.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: AppColors.shadow.withValues(alpha: 0.8),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  labelFor(value),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    color: active ? AppColors.ink : AppColors.muted,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class ToggleRow extends StatelessWidget {
  const ToggleRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primarySoft.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 18, color: AppColors.primaryDeep),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
          Switch.adaptive(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class SettingValueRow extends StatelessWidget {
  const SettingValueRow({
    super.key,
    required this.title,
    required this.value,
    required this.onTap,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: AppColors.primaryDeep),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.mutedLight,
            ),
          ],
        ),
      ),
    );
  }
}

class WeeklyBarChart extends StatelessWidget {
  const WeeklyBarChart({super.key, required this.days, this.height = 156});

  final List<DayStat> days;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxScore = 100;
    return SizedBox(
      height: height + 34,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: days.map((day) {
          final ratio = day.score == 0 ? 0.05 : day.score / maxScore;
          final isToday = _isToday(day.date);
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SizedBox(
                  height: height * ratio,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    width: 18,
                    decoration: BoxDecoration(
                      color: day.score == 0
                          ? AppColors.line
                          : isToday
                          ? AppColors.primaryDark
                          : AppColors.primary.withValues(alpha: 0.32),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isToday ? '今' : day.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                    color: isToday
                        ? AppColors.primaryDark
                        : AppColors.mutedLight,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}

class ScoreHeatmap extends StatelessWidget {
  const ScoreHeatmap({super.key, required this.sessions, this.weeks = 5});

  final List<SessionRecord> sessions;
  final int weeks;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(
      Duration(days: today.weekday - 1 + (weeks - 1) * 7),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 5.0;
        final cell = (constraints.maxWidth - gap * 6) / 7;
        return Column(
          children: [
            Row(
              children: ['一', '二', '三', '四', '五', '六', '日']
                  .map(
                    (d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                            color: AppColors.mutedLight,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: weeks * 7,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: gap,
                crossAxisSpacing: gap,
                childAspectRatio: 1,
              ),
              itemBuilder: (context, index) {
                final date = start.add(Duration(days: index));
                final daySessions = sessions.where((s) {
                  final d = s.startedAt;
                  return d.year == date.year &&
                      d.month == date.month &&
                      d.day == date.day;
                }).toList();
                final score = DemoData.weightedScore(daySessions);
                final inFuture = date.isAfter(today);
                final color = inFuture
                    ? Colors.transparent
                    : score == 0
                    ? AppColors.line.withValues(alpha: 0.55)
                    : Color.lerp(
                        AppColors.primarySoft,
                        AppColors.primaryDeep,
                        (score / 100).clamp(0.12, 1.0),
                      )!;
                return Container(
                  width: cell,
                  height: cell,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: score > 0
                      ? Center(
                          child: Text(
                            '$score',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                              color: score > 72
                                  ? AppColors.white
                                  : AppColors.primaryDeep,
                            ),
                          ),
                        )
                      : null,
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class DayTimeline extends StatelessWidget {
  const DayTimeline({super.key, required this.sessions});

  final List<SessionRecord> sessions;

  @override
  Widget build(BuildContext context) {
    final startHour = 8;
    final endHour = 20;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final total = (endHour - startHour) * 60.0;
            return SizedBox(
              height: 44,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 18,
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.bgDeep,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  for (final session in sessions)
                    _sessionBar(session, width, startHour, total, 10),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [8, 12, 16, 20]
                          .map(
                            (h) => Text(
                              '$h:00',
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w500,
                                color: AppColors.mutedLight,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: const [
            _LegendDot(color: AppColors.primary, label: '坐姿良好'),
            _LegendDot(color: AppColors.accent, label: '需要调整'),
            _LegendDot(color: AppColors.bad, label: '久坐提醒'),
          ],
        ),
      ],
    );
  }

  Widget _sessionBar(
    SessionRecord s,
    double width,
    int startHour,
    double total,
    double top,
  ) {
    final startMinutes = s.startedAt.hour * 60 + s.startedAt.minute;
    final left = ((startMinutes - startHour * 60) / total * width).clamp(
      0.0,
      width,
    );
    final w = (s.duration.inMinutes / total * width).clamp(4.0, width - left);
    final color = s.score >= 82
        ? AppColors.primary
        : (s.score >= 70 ? AppColors.accent : AppColors.bad);
    return Positioned(
      left: left,
      top: top,
      width: w,
      child: Tooltip(
        message:
            '${s.startedAt.hour.toString().padLeft(2, '0')}:${s.startedAt.minute.toString().padLeft(2, '0')} · ${s.score} 分',
        child: Container(
          height: 24,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(7),
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class IssueBars extends StatelessWidget {
  const IssueBars({super.key, required this.data, this.maxSeconds});

  final Map<IssueKind, int> data;
  final int? maxSeconds;

  @override
  Widget build(BuildContext context) {
    final entries = data.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (entries.isEmpty) {
      return const EmptyHint(
        title: '还没有异常记录',
        body: '保持现在的坐姿，今天的线条很干净。',
        icon: Icons.check_circle_outline_rounded,
      );
    }
    final max = maxSeconds ?? entries.map((e) => e.value).reduce(math.max);
    return Column(
      children: entries.take(5).map((entry) {
        final fraction = (entry.value / max).clamp(0.05, 1.0);
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                child: Text(
                  entry.key.shortLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 8,
                    color: entry.key == IssueKind.crossLeg
                        ? AppColors.accent
                        : AppColors.primary,
                    backgroundColor: AppColors.bgDeep,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 56,
                child: Text(
                  _formatDuration(entry.value),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    if (m < 1) return '${seconds}s';
    if (m < 60) return '$m 分钟';
    return '${m ~/ 60}h ${m % 60}m';
  }
}
