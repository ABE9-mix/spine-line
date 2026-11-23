import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/charts.dart';
import '../../domain/posture_models.dart';

class CalibrationPage extends StatefulWidget {
  const CalibrationPage({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  State<CalibrationPage> createState() => _CalibrationPageState();
}

class _CalibrationPageState extends State<CalibrationPage>
    with SingleTickerProviderStateMixin {
  PostureView _view = PostureView.side;
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );
  bool _running = false;
  bool _done = false;

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _running = true;
      _done = false;
    });
    await _progress.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _running = false;
      _done = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  RoundIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.of(context).pop(),
                    size: 42,
                  ),
                  const Spacer(),
                  Text('校准坐姿', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  const SizedBox(width: 42),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '先让身体回到\n它最自然的位置。',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '校准会记录你自然坐姿的基线。之后的提醒，会以「你自己」为参照，而不是一个标准模板。',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: Container(
                        height: 282,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.primaryDark,
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            Positioned(
                              right: -30,
                              top: -10,
                              child: Opacity(
                                opacity: 0.15,
                                child: Transform.rotate(
                                  angle: -0.16,
                                  child: const Icon(
                                    Icons.wifi_tethering_rounded,
                                    size: 260,
                                    color: AppColors.cream,
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _CalibrationIllustration(view: _view),
                              ),
                            ),
                            Positioned(
                              left: 18,
                              top: 16,
                              child: AppPill(
                                label: _view == PostureView.side
                                    ? '侧面视角'
                                    : '正面视角',
                                icon: Icons.center_focus_strong_rounded,
                                background: AppColors.white.withValues(
                                  alpha: 0.09,
                                ),
                                foreground: AppColors.cream.withValues(
                                  alpha: 0.72,
                                ),
                                border: BorderSide(
                                  color: AppColors.white.withValues(
                                    alpha: 0.14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: 220,
                      child: SegmentedControl<PostureView>(
                        values: const [PostureView.side, PostureView.front],
                        selected: _view,
                        labelFor: (v) => v.label,
                        onChanged: (v) => setState(() => _view = v),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const _TipRow(
                      icon: Icons.height_rounded,
                      title: '镜头与肩同高',
                      body: '手机放稳，画面里能看到肩膀、髋部和膝盖。',
                    ),
                    const _TipRow(
                      icon: Icons.social_distance_rounded,
                      title: '距离 1–1.5 米',
                      body: '太近会丢失下半身，太远关键点会变小。',
                    ),
                    const _TipRow(
                      icon: Icons.chair_outlined,
                      title: '保持自然坐姿',
                      body: '不用刻意挺到最直，平常工作时的状态就好。',
                    ),
                    const SizedBox(height: 10),
                    if (_done)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '校准完成。之后在监测中如果偏离这个基线，才会提醒你。',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.55,
                                  color: AppColors.primaryDeep,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
              child: SizedBox(
                height: 54,
                width: double.infinity,
                child: FilledButton(
                  onPressed: _running
                      ? null
                      : (_done ? widget.onCompleted : _start),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  child: _running
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                value: _progress.value,
                                strokeWidth: 2,
                                color: AppColors.cream,
                                backgroundColor: AppColors.white.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              '保持自然坐姿…',
                              style: TextStyle(color: AppColors.cream),
                            ),
                          ],
                        )
                      : Text(
                          _done ? '完成校准' : '开始 5 秒校准',
                          style: const TextStyle(
                            color: AppColors.cream,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  const _TipRow({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: AppColors.primaryDeep),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CalibrationIllustration extends CustomPainter {
  const _CalibrationIllustration({required this.view});
  final PostureView view;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.cream.withValues(alpha: 0.82)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final soft = Paint()
      ..color = AppColors.cream.withValues(alpha: 0.20)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final centerX = size.width * 0.52;
    final head = Offset(centerX, size.height * 0.19);
    final neck = Offset(centerX, size.height * 0.26);
    final shoulder = Offset(centerX, size.height * 0.34);
    final hip = Offset(centerX + size.width * 0.03, size.height * 0.60);
    final knee = Offset(centerX + size.width * 0.15, size.height * 0.72);
    final ankle = Offset(centerX + size.width * 0.17, size.height * 0.94);

    canvas.drawCircle(head, size.width * 0.055, paint);
    canvas.drawLine(head + const Offset(0, 20), neck, paint);
    final torso = Path()
      ..moveTo(neck.dx, neck.dy)
      ..cubicTo(
        centerX - 6,
        shoulder.dy,
        centerX + 8,
        hip.dy - 30,
        hip.dx,
        hip.dy,
      );
    canvas.drawPath(torso, paint);
    canvas.drawLine(
      Offset(shoulder.dx - 40, shoulder.dy + 8),
      Offset(shoulder.dx + 42, shoulder.dy + 8),
      paint,
    );
    canvas.drawLine(
      Offset(shoulder.dx + 38, shoulder.dy + 8),
      Offset(shoulder.dx + 70, size.height * 0.55),
      paint,
    );
    canvas.drawLine(
      Offset(shoulder.dx + 70, size.height * 0.55),
      Offset(shoulder.dx + 100, size.height * 0.57),
      paint,
    );
    canvas.drawLine(hip, knee, paint);
    canvas.drawLine(knee, ankle, paint);

    // 基线：耳—肩
    final ear = Offset(head.dx - 8, head.dy + 2);
    canvas.drawLine(ear, Offset(shoulder.dx + 3, shoulder.dy + 8), soft);
    // 地面和椅子线
    canvas.drawLine(
      Offset(size.width * 0.18, size.height * 0.92),
      Offset(size.width * 0.82, size.height * 0.92),
      soft,
    );
    canvas.drawLine(
      Offset(size.width * 0.25, size.height * 0.67),
      Offset(size.width * 0.25, size.height * 0.92),
      soft,
    );
    canvas.drawLine(
      Offset(size.width * 0.35, size.height * 0.67),
      Offset(size.width * 0.35, size.height * 0.92),
      soft,
    );

    // 镜头取景框
    final frame = Rect.fromLTWH(
      size.width * 0.18,
      size.height * 0.06,
      size.width * 0.64,
      size.height * 0.80,
    );
    final corner = Paint()
      ..color = AppColors.accentSoft.withValues(alpha: 0.62)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const len = 16.0;
    // 左上
    canvas.drawLine(
      frame.topLeft,
      frame.topLeft + const Offset(len, 0),
      corner,
    );
    canvas.drawLine(
      frame.topLeft,
      frame.topLeft + const Offset(0, len),
      corner,
    );
    // 右上
    canvas.drawLine(
      frame.topRight,
      frame.topRight - const Offset(len, 0),
      corner,
    );
    canvas.drawLine(
      frame.topRight,
      frame.topRight + const Offset(0, len),
      corner,
    );
    // 左下
    canvas.drawLine(
      frame.bottomLeft,
      frame.bottomLeft + const Offset(len, 0),
      corner,
    );
    canvas.drawLine(
      frame.bottomLeft,
      frame.bottomLeft - const Offset(0, len),
      corner,
    );
    // 右下
    canvas.drawLine(
      frame.bottomRight,
      frame.bottomRight - const Offset(len, 0),
      corner,
    );
    canvas.drawLine(
      frame.bottomRight,
      frame.bottomRight - const Offset(0, len),
      corner,
    );

    if (view == PostureView.front) {
      // 正面视角用肩线高亮。
      final mid = Offset(centerX, shoulder.dy + 8);
      canvas.drawLine(
        mid - const Offset(50, 0),
        mid + const Offset(50, 0),
        Paint()
          ..color = AppColors.accentSoft
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalibrationIllustration oldDelegate) =>
      oldDelegate.view != view;
}
