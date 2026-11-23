import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/visuals.dart';
import '../../domain/posture_models.dart';
import '../../state/app_controller.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.onStartMonitor,
  });

  final AppController controller;
  final VoidCallback onStartMonitor;

  @override
  Widget build(BuildContext context) {
    final today = controller.todaySessions;
    final hasData = today.isNotEmpty;
    final week = controller.weekStats;
    final latest = controller.latestSession;
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  children: [
                    const BrandMark(),
                    const Spacer(),
                    RoundIconButton(
                      icon: Icons.notifications_none_rounded,
                      onTap: () {},
                      size: 40,
                      background: AppColors.surface,
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Text(
                  controller.greeting,
                  style: Theme.of(context).textTheme.headlineLarge
                      ?.copyWith(fontSize: 34, letterSpacing: -1.0),
                ),
                const SizedBox(height: 2),
                Text(
                  '${controller.dateLine} · 今天也让背线松一点。',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 22),
                _TodayHero(
                  score: controller.todayScore,
                  hasData: hasData,
                  todayMinutes: controller.todaySitting.inMinutes,
                  breaks: controller.todayBreaks,
                  weekAverage: controller.weekAverage,
                  streak: controller.streakDays,
                ),
                const SizedBox(height: 14),
                _StartCard(onTap: onStartMonitor, latest: latest),
                const SizedBox(height: 28),
                SectionHeader(
                  title: '今日节奏',
                  subtitle: hasData
                      ? '深绿是坐姿良好的时段，赭色需要多留意。'
                      : '开始一次监测，今天的轨迹会在这里出现。',
                  action: hasData
                      ? const AppPill(
                          label: '实时',
                          icon: Icons.circle,
                          background: AppColors.primarySoft,
                          foreground: AppColors.primaryDeep,
                        )
                      : null,
                ),
                SoftCard(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  child: hasData
                      ? DayTimeline(sessions: today)
                      : const EmptyHint(
                          title: '今天还没有坐姿记录',
                          body: '把手机立在正前方，点上面的「开始监测」。',
                          icon: Icons.timeline_rounded,
                        ),
                ),
                const SizedBox(height: 28),
                SectionHeader(
                  title: '本周',
                  subtitle: '不用追求 100 分，只要比昨天更松一点。',
                  action: const AppPill(
                    label: '查看趋势',
                    icon: Icons.arrow_outward_rounded,
                  ),
                ),
                SoftCard(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${controller.weekAverage}',
                            style: Theme.of(context).textTheme.displayMedium
                                ?.copyWith(
                                  fontSize: 42,
                                  color: AppColors.primaryDark,
                                ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5, left: 5),
                            child: Text(
                              '平均分',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.north_east_rounded,
                                  size: 13,
                                  color: AppColors.primaryDeep,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${controller.streakDays} 天连续',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDeep,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      WeeklyBarChart(days: week, height: 100),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                SectionHeader(
                  title: '给你的提醒',
                  subtitle: hasData ? '把注意力放回身体，不用责备自己。' : '',
                ),
                _ReminderCard(latest: latest),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayHero extends StatelessWidget {
  const _TodayHero({
    required this.score,
    required this.hasData,
    required this.todayMinutes,
    required this.breaks,
    required this.weekAverage,
    required this.streak,
  });

  final int score;
  final bool hasData;
  final int todayMinutes;
  final int breaks;
  final int weekAverage;
  final int streak;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 224,
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.16),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -25,
            top: -16,
            child: Opacity(
              opacity: 0.16,
              child: SpineMotif(
                width: 156,
                height: 230,
                color: AppColors.cream,
                highlight: AppColors.accentSoft,
              ),
            ),
          ),
          Positioned(
            left: -60,
            bottom: -100,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.14),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '今日坐姿',
                      style: editorialLabel(
                        color: AppColors.cream.withValues(alpha: 0.56),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: AppColors.accentSoft,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const Spacer(),
                    AppPill(
                      label: hasData ? '本地记录' : '等待开始',
                      icon: Icons.lock_outline_rounded,
                      background: AppColors.white.withValues(alpha: 0.09),
                      foreground: AppColors.cream.withValues(alpha: 0.76),
                      border: BorderSide(
                        color: AppColors.white.withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      hasData ? '$score' : '--',
                      style: TextStyle(
                        fontSize: hasData ? 72 : 46,
                        height: 0.9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -3.4,
                        color: AppColors.cream,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12, left: 7),
                      child: Text(
                        hasData ? '/ 100' : '',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.cream.withValues(alpha: 0.42),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (hasData)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            score >= 82 ? '状态不错' : '该松一松了',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: score >= 82
                                  ? const Color(0xFFD8ECAF)
                                  : const Color(0xFFF0CE86),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '本周平均 $weekAverage',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.cream.withValues(alpha: 0.44),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const Spacer(),
                Container(
                  height: 1,
                  color: AppColors.white.withValues(alpha: 0.12),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    _HeroStat(
                      value: hasData ? _hm(todayMinutes) : '0m',
                      label: '今日坐姿时长',
                    ),
                    _HeroDivider(),
                    _HeroStat(value: '$breaks', label: '起身次数'),
                    _HeroDivider(),
                    _HeroStat(value: '$streak 天', label: '连续记录'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _hm(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '${m}m';
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              height: 1.0,
              fontWeight: FontWeight.w600,
              color: AppColors.cream,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              letterSpacing: 0.2,
              color: AppColors.cream.withValues(alpha: 0.42),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      color: AppColors.white.withValues(alpha: 0.10),
    );
  }
}

class _StartCard extends StatelessWidget {
  const _StartCard({required this.onTap, this.latest});

  final VoidCallback onTap;
  final SessionRecord? latest;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.videocam_outlined,
              color: AppColors.primaryDeep,
              size: 24,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('开始一次监测', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 3),
                Text(
                  latest == null
                      ? '前置摄像头，放在正前方；识别会在这台手机上完成'
                      : '上次 ${_time(latest!.startedAt)} · ${latest!.score} 分 · ${latest!.duration.inMinutes} 分钟',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.primaryDark,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.arrow_forward_rounded,
              color: AppColors.cream,
              size: 19,
            ),
          ),
        ],
      ),
    );
  }

  String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({this.latest});

  final SessionRecord? latest;

  @override
  Widget build(BuildContext context) {
    final issues =
        latest?.issueSeconds.entries.where((e) => e.value > 0).toList() ?? [];
    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: issues.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.spa_outlined, size: 22, color: AppColors.primary),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '今天还没有异常提醒。每一次起身，都是在给脊柱留一点空间。',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.55,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < issues.length && i < 2; i++)
                  _ReminderRow(
                    issue: issues[i].key,
                    seconds: issues[i].value,
                    isLast: i == issues.length - 1 || i == 1,
                  ),
              ],
            ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.issue,
    required this.seconds,
    this.isLast = false,
  });
  final IssueKind issue;
  final int seconds;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: issue == IssueKind.forwardHead
                  ? AppColors.accentSoft.withValues(alpha: 0.6)
                  : AppColors.primarySoft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              issue == IssueKind.forwardHead
                  ? Icons.south_rounded
                  : Icons.accessibility_new_rounded,
              size: 17,
              color: issue == IssueKind.forwardHead
                  ? AppColors.warn
                  : AppColors.primaryDeep,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${issue.label} · ${seconds ~/ 60} 分钟',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  issue.advice,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.mutedLight,
          ),
        ],
      ),
    );
  }
}
