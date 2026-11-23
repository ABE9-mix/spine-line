import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/charts.dart';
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
  int _range = 0;

  @override
  Widget build(BuildContext context) {
    final week = widget.controller.weekStats;
    final issues = widget.controller.weekIssues;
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
                      label: widget.controller.isDemoData ? '示例数据' : '本地数据',
                      icon: Icons.lock_outline_rounded,
                      background: AppColors.surface,
                      foreground: AppColors.muted,
                      border: const BorderSide(color: AppColors.line),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Text('趋势', style: Theme.of(context).textTheme.headlineLarge),
                const SizedBox(height: 4),
                Text(
                  '看长期，不盯一整天。身体的变化，比单次分数更诚实。',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                _RangeTabs(
                  selected: _range,
                  onChanged: (v) => setState(() => _range = v),
                ),
                const SizedBox(height: 16),
                SoftCard(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('本周平均', style: editorialLabel()),
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${widget.controller.weekAverage}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .displayMedium
                                        ?.copyWith(
                                          fontSize: 46,
                                          color: AppColors.primaryDark,
                                        ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: 7,
                                      left: 4,
                                    ),
                                    child: Text(
                                      '分',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const Spacer(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              AppPill(
                                label: widget.controller.weekAverage >= 82
                                    ? '比上周稳'
                                    : '给自己一点空间',
                                icon: widget.controller.weekAverage >= 82
                                    ? Icons.trending_up_rounded
                                    : Icons.spa_outlined,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${widget.controller.streakDays} 天连续记录',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      WeeklyBarChart(days: week, height: 120),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        label: '本周坐姿',
                        value: '${_hours(week)}h',
                        icon: Icons.chair_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniStat(
                        label: '平均起身',
                        value: '${_avgBreaks()} 次',
                        icon: Icons.directions_walk_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniStat(
                        label: '最佳一天',
                        value: '${_best(week)} 分',
                        icon: Icons.wb_sunny_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const SectionHeader(
                  title: '异常分布',
                  subtitle: '知道问题什么时候出现，比盯着分数更有用。',
                ),
                SoftCard(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                  child: IssueBars(data: issues),
                ),
                const SizedBox(height: 28),
                const SectionHeader(title: '最近 5 周', subtitle: '颜色越深，坐姿越稳定。'),
                SoftCard(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: ScoreHeatmap(sessions: widget.controller.sessions),
                ),
                const SizedBox(height: 28),
                const SectionHeader(title: '一条观察'),
                SoftCard(
                  color: AppColors.primaryDark,
                  border: false,
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.lightbulb_outline_rounded,
                          color: Color(0xFFD8ECAF),
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _insight(issues),
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.65,
                            color: AppColors.cream.withValues(alpha: 0.88),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  String _hours(List<DayStat> week) {
    var minutes = 0;
    for (final day in week) {
      minutes += day.sitting.inMinutes;
    }
    return (minutes / 60).toStringAsFixed(1);
  }

  String _avgBreaks() {
    final list = widget.controller.todaySessions;
    if (list.isEmpty) return '0';
    final total = list.fold<int>(0, (sum, s) => sum + s.breaks);
    return (total / list.length).toStringAsFixed(1);
  }

  int _best(List<DayStat> week) {
    var best = 0;
    for (final day in week) {
      if (day.score > best) best = day.score;
    }
    return best;
  }

  String _insight(Map<IssueKind, int> issues) {
    if (issues.isEmpty) {
      return '本周还没有明显的异常聚集。继续保持每小时起身一次，让身体有机会换一个姿势。';
    }
    final sorted = issues.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.first;
    return '本周最常出现的是「${top.key.label}」，累计约 ${top.value ~/ 60} 分钟。下午三点后更容易出现，建议把屏幕抬高一点，并在整点起身接杯水。';
  }
}

class _RangeTabs extends StatelessWidget {
  const _RangeTabs({required this.selected, required this.onChanged});
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: ['本周', '上周', '本月'].asMap().entries.map((entry) {
        final active = selected == entry.key;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () => onChanged(entry.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: active ? AppColors.primaryDark : AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: active ? AppColors.primaryDark : AppColors.line,
                ),
              ),
              child: Text(
                entry.value,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: active ? AppColors.cream : AppColors.muted,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              height: 1.0,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 9, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
