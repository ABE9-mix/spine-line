import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/widgets/visuals.dart';
import '../../domain/posture_models.dart';
import '../../state/app_controller.dart';
import '../summary/session_summary_page.dart';
import 'monitor_session_controller.dart';
import 'pose_source_factory.dart';

/// 嵌入 AppShell 的监测视图。State 持有 controller，IndexedStack 切换
/// 趋势/设置时不会销毁它，摄像头和计时会保持运行。
class MonitorView extends StatefulWidget {
  const MonitorView({super.key, required this.appController});

  final AppController appController;

  @override
  State<MonitorView> createState() => _MonitorViewState();
}

class _MonitorViewState extends State<MonitorView> with WidgetsBindingObserver {
  late MonitorSessionController _controller;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = _createController();
    _startSession();
  }

  MonitorSessionController _createController() => MonitorSessionController(
    source: createPoseSource(),
    settings: widget.appController.settings,
  );

  Future<void> _startSession() async {
    await _controller.start();
    if (mounted && _controller.isRunning) {
      await WakelockPlus.enable();
    }
  }

  Future<void> _restartSession() async {
    _controller.dispose();
    if (!mounted) return;
    setState(() {
      _controller = _createController();
      _finishing = false;
    });
    await _startSession();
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
      _controller.togglePause();
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    final record = await _controller.finish();
    if (!mounted) return;
    if (record == null) {
      setState(() => _finishing = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('监测不足 5 秒，本次不记录')));
      return;
    }
    await widget.appController.addSession(record);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionSummaryPage(
          record: record,
          appController: widget.appController,
        ),
      ),
    );
    if (mounted) await _restartSession();
  }

  Future<void> _confirmClose() async {
    if (!_controller.isRunning) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('监测已结束')));
      return;
    }
    final shouldEnd = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('结束这次监测？', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                '当前坐姿会保存到今天的记录里。',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('结束并查看'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('继续监测'),
              ),
            ],
          ),
        );
      },
    );
    if (shouldEnd == true) await _finish();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: ListenableBuilder(
        listenable: Listenable.merge([_controller, widget.appController]),
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: _VideoStage(
                  controller: _controller,
                  showSkeleton: widget.appController.settings.showSkeleton,
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.48),
                          Colors.transparent,
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.64),
                        ],
                        stops: const [0, 0.2, 0.62, 1],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: SafeArea(
                  bottom: false,
                  minimum: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: _TopBar(
                    onClose: _confirmClose,
                    onSwitchCamera: _controller.source.isDemo
                        ? null
                        : _controller.switchCamera,
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 100,
                child: _StatusPill(controller: _controller),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(0, 0, 0, 16),
                  child: _ControlBar(
                    controller: _controller,
                    onPause: _controller.togglePause,
                    onFinish: _finish,
                  ),
                ),
              ),
              if (_controller.error != null)
                Positioned.fill(
                  child: ColoredBox(
                    color: scheme.surface.withValues(alpha: 0.94),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.videocam_off_outlined,
                              color: scheme.onSurfaceVariant,
                              size: 40,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _controller.error!,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: _controller.retry,
                              child: const Text('重新尝试'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _VideoStage extends StatelessWidget {
  const _VideoStage({required this.controller, required this.showSkeleton});

  final MonitorSessionController controller;
  final bool showSkeleton;

  @override
  Widget build(BuildContext context) {
    final frame = controller.frame;
    final scheme = Theme.of(context).colorScheme;
    final accent = controller.assessment.hasPose
        ? (controller.assessment.needsAdjustment
              ? scheme.tertiary
              : scheme.primary)
        : scheme.onSurfaceVariant;
    return Stack(
      fit: StackFit.expand,
      children: [
        controller.source.buildPreview(),
        if (showSkeleton && frame != null && frame.landmarks.isNotEmpty)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: SkeletonPainter(
                  frame: frame,
                  accent: accent,
                  mirrored: controller.source.mirrored,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onClose, this.onSwitchCamera});

  final VoidCallback onClose;
  final Future<void> Function()? onSwitchCamera;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.filledTonal(
          tooltip: '关闭监测',
          onPressed: onClose,
          icon: const Icon(Icons.close_rounded),
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                '实时监测',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: Colors.white),
              ),
              Text(
                '画面仅在本地处理',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: Colors.white70),
              ),
            ],
          ),
        ),
        if (onSwitchCamera == null)
          const SizedBox(width: 48)
        else
          IconButton.filledTonal(
            tooltip: '切换摄像头',
            onPressed: () => onSwitchCamera!(),
            icon: const Icon(Icons.cameraswitch_outlined),
          ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.controller});

  final MonitorSessionController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final assessment = controller.assessment;
    final status = controller.isPaused
        ? '已暂停'
        : !controller.isRunning
        ? (controller.isStarting ? '启动中' : '已结束')
        : !assessment.hasPose
        ? '寻找人体'
        : assessment.primary?.kind.shortLabel ?? '状态良好';
    final color = !controller.isRunning || controller.isPaused
        ? scheme.onSurfaceVariant
        : assessment.primary != null
        ? scheme.tertiary
        : scheme.primary;

    return Semantics(
      label: status,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(
              status,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: scheme.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlBar extends StatelessWidget {
  const _ControlBar({
    required this.controller,
    required this.onPause,
    required this.onFinish,
  });

  final MonitorSessionController controller;
  final VoidCallback onPause;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final assessment = controller.assessment;
    final hint = controller.isPaused
        ? '已暂停'
        : !controller.isRunning
        ? '监测已结束'
        : !assessment.hasPose
        ? '让上半身进入画面'
        : assessment.primary?.kind.shortLabel ?? '保持自然坐姿';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              Text(
                _formatDuration(controller.elapsed),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: onPause,
                    icon: Icon(
                      controller.isPaused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                    ),
                    label: Text(controller.isPaused ? '继续' : '暂停'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: null,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 52),
                  ),
                  child: const Text('校准准备中'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: '结束监测',
                onPressed: onFinish,
                icon: const Icon(Icons.stop_circle_outlined),
                style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }
}
