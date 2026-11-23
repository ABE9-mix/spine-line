import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/visuals.dart';
import '../../domain/posture_models.dart';
import '../../state/app_controller.dart';
import '../summary/session_summary_page.dart';
import 'monitor_session_controller.dart';
import 'pose_source_factory.dart';

class MonitorPage extends StatefulWidget {
  const MonitorPage({super.key, required this.appController});

  final AppController appController;

  @override
  State<MonitorPage> createState() => _MonitorPageState();
}

class _MonitorPageState extends State<MonitorPage> with WidgetsBindingObserver {
  late final MonitorSessionController _controller;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable();
    _controller = MonitorSessionController(
      source: createPoseSource(),
      settings: widget.appController.settings,
    );
    _controller.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive &&
        _controller.isRunning &&
        !_controller.isPaused) {
      // 摄像头的生命周期由平台管理；这里仅暂停计时，避免把后台时间算进坐姿。
      _controller.togglePause();
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    final record = await _controller.finish();
    if (!mounted) return;
    if (record == null) {
      Navigator.of(context).pop();
      return;
    }
    await widget.appController.addSession(record);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SessionSummaryPage(
          record: record,
          appController: widget.appController,
        ),
      ),
    );
  }

  Future<void> _confirmClose() async {
    if (!_controller.isRunning) {
      Navigator.of(context).pop();
      return;
    }
    final shouldEnd = await showModalBottomSheet<bool>(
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
            Text('结束这次监测？', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              '当前坐姿会被保存到今天的记录里。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('继续监测'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('结束并查看'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (shouldEnd == true) await _finish();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            return Column(
              children: [
                _TopBar(
                  onClose: _confirmClose,
                  onSwitchCamera: _controller.source.isDemo
                      ? null
                      : _controller.switchCamera,
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final stageHeight = (constraints.maxHeight - 330).clamp(
                        240.0,
                        520.0,
                      );
                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                        child: Column(
                          children: [
                            _ViewSelector(
                              selected: _controller.viewPreference,
                              onChanged: _controller.setViewPreference,
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: stageHeight,
                              child: _CameraStage(controller: _controller),
                            ),
                            const SizedBox(height: 12),
                            _LivePanel(
                              controller: _controller,
                              onPause: _controller.togglePause,
                              onBreak: _controller.markBreak,
                              onFinish: _finish,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onClose, this.onSwitchCamera});

  final VoidCallback onClose;
  final Future<void> Function()? onSwitchCamera;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        children: [
          _DarkCircleButton(icon: Icons.close_rounded, onTap: onClose),
          Expanded(
            child: Column(
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _PulseDot(),
                    const SizedBox(width: 7),
                    Text(
                      '实时监测',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.cream.withValues(alpha: 0.96),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '画面仅在本地处理',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.cream.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          if (onSwitchCamera == null)
            const SizedBox(width: 44)
          else
            _DarkCircleButton(
              icon: Icons.cameraswitch_outlined,
              onTap: () => onSwitchCamera!(),
            ),
        ],
      ),
    );
  }
}

class _DarkCircleButton extends StatelessWidget {
  const _DarkCircleButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white.withValues(alpha: 0.09),
      shape: CircleBorder(
        side: BorderSide(color: AppColors.white.withValues(alpha: 0.12)),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: AppColors.cream, size: 20),
        ),
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final v = 0.55 + _controller.value * 0.45;
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: const Color(0xFFA9E0B7).withValues(alpha: v),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFA9E0B7).withValues(alpha: 0.2 * v),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ViewSelector extends StatelessWidget {
  const _ViewSelector({required this.selected, required this.onChanged});

  final PostureView selected;
  final ValueChanged<PostureView> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '视角',
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w600,
            color: AppColors.cream.withValues(alpha: 0.46),
          ),
        ),
        const SizedBox(width: 12),
        ...[PostureView.auto, PostureView.front, PostureView.side].map(
          (view) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onChanged(view),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected == view
                      ? AppColors.cream
                      : AppColors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: selected == view
                        ? AppColors.cream
                        : AppColors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Text(
                  view.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: selected == view
                        ? AppColors.primaryDark
                        : AppColors.cream.withValues(alpha: 0.66),
                  ),
                ),
              ),
            ),
          ),
        ),
        const Spacer(),
        if (selected == PostureView.auto)
          Text(
            '自动识别',
            style: TextStyle(
              fontSize: 10,
              color: AppColors.cream.withValues(alpha: 0.36),
            ),
          ),
      ],
    );
  }
}

class _CameraStage extends StatelessWidget {
  const _CameraStage({required this.controller});

  final MonitorSessionController controller;

  @override
  Widget build(BuildContext context) {
    final assessment = controller.assessment;
    final accent = controller.score >= 82
        ? const Color(0xFFD8ECAF)
        : controller.score >= 70
        ? const Color(0xFFF0CE86)
        : const Color(0xFFF0A78F);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Stack(
        fit: StackFit.expand,
        children: [
          controller.source.buildPreview(),
          if (controller.source.isDemo && assessment.hasPose)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: SkeletonPainter(
                    frame: controller.frame,
                    accent: accent,
                    mirrored: controller.source.mirrored,
                  ),
                ),
              ),
            ),
          if (!controller.source.isDemo)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: SkeletonPainter(
                    frame: controller.frame,
                    accent: accent,
                    mirrored: controller.source.mirrored,
                  ),
                ),
              ),
            ),
          // 顶部和底部的可读性渐变
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.primaryDark.withValues(alpha: 0.22),
                      Colors.transparent,
                      Colors.transparent,
                      AppColors.primaryDark.withValues(alpha: 0.52),
                    ],
                    stops: const [0, 0.18, 0.66, 1],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 14,
            top: 14,
            child: Row(
              children: [
                _GlassPill(
                  label: controller.source.isDemo
                      ? '演示画面'
                      : (assessment.hasPose ? '已检测到人体' : '本地识别中'),
                  dotColor: controller.source.isDemo
                      ? AppColors.accentSoft
                      : (assessment.hasPose
                            ? const Color(0xFFBFE8C5)
                            : const Color(0xFFF0CE86)),
                ),
                const SizedBox(width: 7),
                _GlassPill(
                  label: assessment.view == PostureView.unknown
                      ? '寻找人体'
                      : assessment.view.fullLabel,
                  icon: Icons.center_focus_strong_rounded,
                ),
              ],
            ),
          ),
          Positioned(
            right: 14,
            top: 14,
            child: _GlassPill(
              label: '${controller.fps.toStringAsFixed(0)} FPS',
              icon: Icons.bolt_rounded,
            ),
          ),
          if (!assessment.hasPose)
            Center(
              child: Container(
                width: 220,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryDark.withValues(alpha: 0.58),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.person_search_outlined,
                      color: AppColors.cream.withValues(alpha: 0.8),
                      size: 28,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      controller.isStarting ? '正在启动本地识别' : '让上半身进入画面',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.cream.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '手机离身体约 1 米，镜头与肩同高',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.5,
                        color: AppColors.cream.withValues(alpha: 0.48),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        assessment.hasPose
                            ? assessment.message
                            : '把手机放稳，坐回自然的位置',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                          color: AppColors.cream.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        controller.source.isDemo ? '模拟数据 · 用于界面预览' : '关键点不离开本机',
                        style: TextStyle(
                          fontSize: 9,
                          letterSpacing: 0.4,
                          color: AppColors.cream.withValues(alpha: 0.42),
                        ),
                      ),
                    ],
                  ),
                ),
                if (assessment.hasPose)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: accent.withValues(alpha: 0.36)),
                    ),
                    child: Text(
                      assessment.primary?.kind.shortLabel ?? '状态良好',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (controller.error != null)
            Positioned.fill(
              child: ColoredBox(
                color: AppColors.primaryDark.withValues(alpha: 0.86),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.videocam_off_outlined,
                          color: AppColors.cream,
                          size: 32,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          controller.error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.cream.withValues(alpha: 0.86),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: controller.retry,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.cream,
                            side: BorderSide(
                              color: AppColors.cream.withValues(alpha: 0.34),
                            ),
                          ),
                          child: const Text('重新尝试'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({required this.label, this.icon, this.dotColor});

  final String label;
  final IconData? icon;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryDark.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null)
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.only(right: 5),
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          if (icon != null) ...[
            Icon(
              icon,
              size: 11,
              color: AppColors.cream.withValues(alpha: 0.72),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
              color: AppColors.cream.withValues(alpha: 0.82),
            ),
          ),
        ],
      ),
    );
  }
}

class _LivePanel extends StatelessWidget {
  const _LivePanel({
    required this.controller,
    required this.onPause,
    required this.onBreak,
    required this.onFinish,
  });

  final MonitorSessionController controller;
  final VoidCallback onPause;
  final VoidCallback onBreak;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final assessment = controller.assessment;
    final scoreColor = controller.score >= 82
        ? AppColors.primary
        : controller.score >= 70
        ? AppColors.warn
        : AppColors.bad;
    final metrics = _metricsFor(assessment);
    return SoftCard(
      radius: AppRadius.xl,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      shadow: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ScoreRing(
                score: assessment.hasPose ? controller.score : 0,
                size: 68,
                stroke: 6,
                color: scoreColor,
                trackColor: AppColors.bgDeep,
                label: '实时',
                duration: const Duration(milliseconds: 260),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      assessment.hasPose
                          ? (assessment.needsAdjustment ? '稍微调整一下' : '这条背线很好看')
                          : '正在寻找你的坐姿',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      assessment.hasPose
                          ? (assessment.primary?.kind.advice ??
                                '保持自然呼吸，每隔 45 分钟起身一次。')
                          : '请让肩膀和髋部都出现在画面中。',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatDuration(controller.elapsed),
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.0,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: AppColors.ink,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    '本次时长',
                    style: TextStyle(fontSize: 10, color: AppColors.muted),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: assessment.needsAdjustment
                  ? AppColors.accentSoft.withValues(alpha: 0.5)
                  : AppColors.primarySoft.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                Icon(
                  assessment.needsAdjustment
                      ? Icons.lightbulb_outline_rounded
                      : Icons.eco_outlined,
                  size: 15,
                  color: assessment.needsAdjustment
                      ? AppColors.warn
                      : AppColors.primaryDeep,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    assessment.needsAdjustment && assessment.primary != null
                        ? '${assessment.primary!.kind.label} · ${assessment.primary!.valueText}'
                        : '耳、肩、髋在一条自然的线上',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: assessment.needsAdjustment
                          ? AppColors.inkSoft
                          : AppColors.primaryDeep,
                    ),
                  ),
                ),
                if (controller.latestReminder != null)
                  GestureDetector(
                    onTap: controller.dismissReminder,
                    child: const Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: metrics.map((m) {
              return Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.value,
                      style: TextStyle(
                        fontSize: 17,
                        height: 1.0,
                        fontWeight: FontWeight.w600,
                        color: m.highlight ? AppColors.warn : AppColors.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      m.label,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: onPause,
                    style: FilledButton.styleFrom(
                      backgroundColor: controller.isPaused
                          ? AppColors.primary
                          : AppColors.primaryDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    icon: Icon(
                      controller.isPaused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                      size: 19,
                    ),
                    label: Text(controller.isPaused ? '继续监测' : '暂停'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _SmallAction(
                icon: Icons.accessibility_new_rounded,
                label: '休息',
                onTap: onBreak,
              ),
              const SizedBox(width: 8),
              _SmallAction(
                icon: Icons.stop_circle_outlined,
                label: '结束',
                onTap: onFinish,
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<_Metric> _metricsFor(PostureAssessment assessment) {
    if (assessment.view == PostureView.front) {
      return [
        _Metric(
          '头侧倾',
          assessment.metrics.headTiltDeg == null
              ? '--'
              : '${assessment.metrics.headTiltDeg!.toStringAsFixed(1)}°',
        ),
        _Metric(
          '肩线',
          assessment.metrics.shoulderTiltDeg == null
              ? '--'
              : '${assessment.metrics.shoulderTiltDeg!.toStringAsFixed(1)}°',
        ),
        _Metric(
          '躯干',
          assessment.metrics.trunkLeanDeg == null
              ? '--'
              : '${assessment.metrics.trunkLeanDeg!.toStringAsFixed(1)}°',
        ),
      ];
    }
    return [
      _Metric(
        '头前伸',
        assessment.metrics.headForwardDeg == null
            ? '--'
            : '${assessment.metrics.headForwardDeg!.round()}°',
        highlight: (assessment.metrics.headForwardDeg ?? 0) > 15,
      ),
      _Metric(
        '躯干',
        assessment.metrics.trunkLeanDeg == null
            ? '--'
            : '${assessment.metrics.trunkLeanDeg!.toStringAsFixed(1)}°',
      ),
      _Metric(
        '髋角',
        assessment.metrics.hipAngleDeg == null
            ? '--'
            : '${assessment.metrics.hipAngleDeg!.round()}°',
      ),
    ];
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}

class _Metric {
  const _Metric(this.label, this.value, {this.highlight = false});
  final String label;
  final String value;
  final bool highlight;
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 48,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          side: const BorderSide(color: AppColors.line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.inkSoft),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 9, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
