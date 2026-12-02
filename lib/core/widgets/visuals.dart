import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/posture_models.dart';
import '../theme/app_theme.dart';

class ScoreRing extends StatelessWidget {
  const ScoreRing({
    super.key,
    required this.score,
    this.size = 106,
    this.stroke = 9,
    this.color = AppColors.primary,
    this.trackColor = AppColors.primarySoft,
    this.textColor = AppColors.ink,
    this.label = '分',
    this.duration = const Duration(milliseconds: 900),
  });

  final int score;
  final double size;
  final double stroke;
  final Color color;
  final Color trackColor;
  final Color textColor;
  final String label;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: score / 100),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(
              value: value,
              color: color,
              trackColor: trackColor,
              stroke: stroke,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(value * 100).round()}',
                    style: TextStyle(
                      fontSize: size * 0.32,
                      height: 0.95,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1.2,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 2,
                      color: textColor.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.value,
    required this.color,
    required this.trackColor,
    required this.stroke,
  });

  final double value;
  final Color color;
  final Color trackColor;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect =
        Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final progress = Paint()
      ..shader = SweepGradient(
        colors: [color.withValues(alpha: 0.55), color],
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, track);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, progress);
    // 起点的圆点，像呼吸灯一样给环形一个视觉锚点。
    final angle = -math.pi / 2 + math.pi * 2 * value;
    final point = Offset(
      rect.center.dx + rect.width / 2 * math.cos(angle),
      rect.center.dy + rect.height / 2 * math.sin(angle),
    );
    canvas.drawCircle(point, stroke * 0.62, Paint()..color = AppColors.white);
    canvas.drawCircle(point, stroke * 0.46, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.color != color;
}

class SpineMotif extends StatelessWidget {
  const SpineMotif({
    super.key,
    this.width = 120,
    this.height = 180,
    this.color = AppColors.primarySoft,
    this.highlight = AppColors.accentSoft,
  });

  final double width;
  final double height;
  final Color color;
  final Color highlight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _SpineMotifPainter(color: color, highlight: highlight),
      ),
    );
  }
}

class _SpineMotifPainter extends CustomPainter {
  const _SpineMotifPainter({required this.color, required this.highlight});
  final Color color;
  final Color highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final points = <Offset>[
      Offset(size.width * 0.52, size.height * 0.08),
      Offset(size.width * 0.44, size.height * 0.20),
      Offset(size.width * 0.47, size.height * 0.32),
      Offset(size.width * 0.56, size.height * 0.44),
      Offset(size.width * 0.53, size.height * 0.57),
      Offset(size.width * 0.45, size.height * 0.70),
      Offset(size.width * 0.48, size.height * 0.83),
      Offset(size.width * 0.53, size.height * 0.94),
    ];
    final connector = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final cur = points[i];
      final mid = Offset((prev.dx + cur.dx) / 2, (prev.dy + cur.dy) / 2);
      path.quadraticBezierTo(prev.dx, mid.dy, mid.dx, mid.dy);
      path.quadraticBezierTo(cur.dx, mid.dy, cur.dx, cur.dy);
    }
    canvas.drawPath(path, connector);
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final w = 22.0 - (i * 1.3).abs().clamp(0, 8);
      final r = Rect.fromCenter(center: p, width: w, height: 7.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(6)),
        Paint()..color = i == 3 ? highlight : color,
      );
      canvas.drawLine(
        Offset(p.dx - w / 2, p.dy),
        Offset(p.dx - w / 2 - 8, p.dy + (i.isEven ? 2 : -2)),
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpineMotifPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.highlight != highlight;
}

class SkeletonPainter extends CustomPainter {
  SkeletonPainter({
    required this.frame,
    required this.accent,
    this.showGuides = true,
    this.mirrored = false,
    this.debugSkeleton = false,
  });

  final PoseFrame? frame;
  final Color accent;
  final bool showGuides;
  final bool mirrored;
  final bool debugSkeleton;

  static const _coreBones = <List<Joint>>[
    [Joint.leftEar, Joint.leftShoulder],
    [Joint.rightEar, Joint.rightShoulder],
    [Joint.leftShoulder, Joint.rightShoulder],
    [Joint.leftShoulder, Joint.leftHip],
    [Joint.rightShoulder, Joint.rightHip],
    [Joint.leftHip, Joint.rightHip],
  ];

  static const _coreJoints = <Joint>{
    Joint.leftEar,
    Joint.rightEar,
    Joint.leftShoulder,
    Joint.rightShoulder,
    Joint.leftHip,
    Joint.rightHip,
    Joint.nose,
  };

  static const _debugBones = <List<Joint>>[
    [Joint.leftEar, Joint.leftEyeInner],
    [Joint.leftEyeInner, Joint.leftEye],
    [Joint.leftEye, Joint.leftEyeOuter],
    [Joint.rightEar, Joint.rightEyeInner],
    [Joint.rightEyeInner, Joint.rightEye],
    [Joint.rightEye, Joint.rightEyeOuter],
    [Joint.leftEyeInner, Joint.nose],
    [Joint.rightEyeInner, Joint.nose],
    [Joint.nose, Joint.leftMouth],
    [Joint.nose, Joint.rightMouth],
    [Joint.leftShoulder, Joint.rightShoulder],
    [Joint.leftShoulder, Joint.leftElbow],
    [Joint.leftElbow, Joint.leftWrist],
    [Joint.rightShoulder, Joint.rightElbow],
    [Joint.rightElbow, Joint.rightWrist],
    [Joint.leftShoulder, Joint.leftHip],
    [Joint.rightShoulder, Joint.rightHip],
    [Joint.leftHip, Joint.rightHip],
    [Joint.leftHip, Joint.leftKnee],
    [Joint.leftKnee, Joint.leftAnkle],
    [Joint.rightHip, Joint.rightKnee],
    [Joint.rightKnee, Joint.rightAnkle],
    [Joint.leftAnkle, Joint.leftFootIndex],
    [Joint.rightAnkle, Joint.rightFootIndex],
    [Joint.leftEar, Joint.leftShoulder],
    [Joint.rightEar, Joint.rightShoulder],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final pose = frame;
    if (pose == null || pose.landmarks.isEmpty) return;

    Offset? point(Joint joint) {
      final lm = pose.landmarks[joint];
      if (lm == null || lm.likelihood < 0.32) return null;
      final imageWidth = pose.imageWidth > 0 ? pose.imageWidth : 1;
      final imageHeight = pose.imageHeight > 0 ? pose.imageHeight : 1;
      var nx = lm.x / imageWidth;
      var ny = lm.y / imageHeight;
      // 相机帧是传感器方向；按预览旋转到竖直方向。
      switch (pose.rotationDegrees % 360) {
        case 90:
          final oldX = nx;
          nx = 1 - ny;
          ny = oldX;
          break;
        case 180:
          nx = 1 - nx;
          ny = 1 - ny;
          break;
        case 270:
          final oldX = nx;
          nx = ny;
          ny = 1 - oldX;
          break;
      }
      if (mirrored) nx = 1 - nx;
      final rotatedWidth = pose.rotationDegrees % 180 == 0
          ? pose.imageWidth
          : pose.imageHeight;
      final rotatedHeight = pose.rotationDegrees % 180 == 0
          ? pose.imageHeight
          : pose.imageWidth;
      // CameraPreview 用 cover 填满卡片，用同样的 cover 比例和居中偏移
      // 画骨架，避免骨架浮在画面另一侧。
      if (pose.imageWidth > 1 && pose.imageHeight > 1) {
        final scale = math.max(
          size.width / rotatedWidth,
          size.height / rotatedHeight,
        );
        final drawWidth = rotatedWidth * scale;
        final drawHeight = rotatedHeight * scale;
        final dx = (size.width - drawWidth) / 2;
        final dy = (size.height - drawHeight) / 2;
        return Offset(
          (dx + nx * drawWidth).clamp(-20, size.width + 20),
          (dy + ny * drawHeight).clamp(-20, size.height + 20),
        );
      }
      return Offset(
        (nx * size.width).clamp(-20, size.width + 20),
        (ny * size.height).clamp(-20, size.height + 20),
      );
    }

    if (showGuides) {
      final shoulderL = point(Joint.leftShoulder);
      final shoulderR = point(Joint.rightShoulder);
      final hipL = point(Joint.leftHip);
      final hipR = point(Joint.rightHip);
      if (shoulderL != null &&
          shoulderR != null &&
          hipL != null &&
          hipR != null) {
        final midShoulder = Offset(
          (shoulderL.dx + shoulderR.dx) / 2,
          (shoulderL.dy + shoulderR.dy) / 2,
        );
        final midHip = Offset((hipL.dx + hipR.dx) / 2, (hipL.dy + hipR.dy) / 2);
        final guide = Paint()
          ..color = Colors.white.withValues(alpha: 0.22)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke;
        canvas.drawLine(midShoulder, midHip, guide);
        canvas.drawCircle(
          midShoulder,
          4,
          Paint()..color = Colors.white.withValues(alpha: 0.55),
        );
      }
    }

    final bonePaint = Paint()
      ..color = accent
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final softPaint = Paint()
      ..color = accent.withValues(alpha: 0.24)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final bones = debugSkeleton ? _debugBones : _coreBones;
    for (final bone in bones) {
      final a = point(bone[0]);
      final b = point(bone[1]);
      if (a == null || b == null) continue;
      canvas.drawLine(a, b, softPaint);
      canvas.drawLine(a, b, bonePaint);
    }

    final jointPaint = Paint()..color = Colors.white;
    final jointCore = Paint()..color = accent;
    final joints = debugSkeleton ? Joint.values : _coreJoints;
    for (final joint in joints) {
      final p = point(joint);
      if (p == null) continue;
      canvas.drawCircle(p, 4.5, jointPaint);
      canvas.drawCircle(p, 2.8, jointCore);
    }

    // 头肩区域给一个柔和的提醒光晕。
    final nose = point(Joint.nose);
    if (nose != null) {
      final halo = Paint()
        ..shader = RadialGradient(
          colors: [accent.withValues(alpha: 0.24), accent.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: nose, radius: 70));
      canvas.drawCircle(nose, 70, halo);
    }
  }

  @override
  bool shouldRepaint(covariant SkeletonPainter oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.accent != accent ||
      oldDelegate.debugSkeleton != debugSkeleton;
}

class DemoCameraScene extends StatelessWidget {
  const DemoCameraScene({super.key, this.frame, this.view = PostureView.side});

  final PoseFrame? frame;
  final PostureView view;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DemoScenePainter(frame: frame, view: view),
      size: Size.infinite,
    );
  }
}

class _DemoScenePainter extends CustomPainter {
  _DemoScenePainter({this.frame, this.view = PostureView.side});
  final PoseFrame? frame;
  final PostureView view;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1A2028), Color(0xFF12161D), Color(0xFF171E25)],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    // 窗光
    final window = Paint()..color = Colors.white.withValues(alpha: 0.05);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.06,
          size.height * 0.05,
          size.width * 0.28,
          size.height * 0.38,
        ),
        const Radius.circular(18),
      ),
      window,
    );
    canvas.drawLine(
      Offset(size.width * 0.20, size.height * 0.05),
      Offset(size.width * 0.20, size.height * 0.43),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      Offset(size.width * 0.06, size.height * 0.22),
      Offset(size.width * 0.34, size.height * 0.22),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..strokeWidth = 1,
    );

    // 书桌
    final desk = Paint()
      ..color = const Color(0xFF53606C).withValues(alpha: 0.64);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          -size.width * 0.05,
          size.height * 0.66,
          size.width * 1.08,
          size.height * 0.055,
        ),
        const Radius.circular(8),
      ),
      desk,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.08,
        size.height * 0.705,
        size.width * 0.035,
        size.height * 0.24,
      ),
      Paint()..color = const Color(0xFF3F4955).withValues(alpha: 0.8),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.78,
        size.height * 0.705,
        size.width * 0.035,
        size.height * 0.24,
      ),
      Paint()..color = const Color(0xFF3F4955).withValues(alpha: 0.8),
    );

    // 椅子
    final chair = Paint()
      ..color = const Color(0xFF8794A0).withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round;
    final chairPath = Path()
      ..moveTo(size.width * 0.28, size.height * 0.25)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.45,
        size.width * 0.25,
        size.height * 0.64,
        size.width * 0.39,
        size.height * 0.73,
      )
      ..lineTo(size.width * 0.56, size.height * 0.73);
    canvas.drawPath(chairPath, chair);
    canvas.drawLine(
      Offset(size.width * 0.40, size.height * 0.73),
      Offset(size.width * 0.34, size.height * 0.93),
      Paint()
        ..color = const Color(0xFF697581).withValues(alpha: 0.7)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(size.width * 0.54, size.height * 0.73),
      Offset(size.width * 0.68, size.height * 0.90),
      Paint()
        ..color = const Color(0xFF697581).withValues(alpha: 0.7)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );

    if (view == PostureView.front) {
      _paintFrontFigure(canvas, size);
      return;
    }

    // 侧坐的人形，粗笔触表达，真正的细节交给骨架层。
    final body = Paint()
      ..color = const Color(0xFF91C7A6).withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 24
      ..strokeCap = StrokeCap.round;
    final silhouette = Path()
      ..moveTo(size.width * 0.52, size.height * 0.27)
      ..cubicTo(
        size.width * 0.43,
        size.height * 0.35,
        size.width * 0.44,
        size.height * 0.48,
        size.width * 0.47,
        size.height * 0.57,
      )
      ..lineTo(size.width * 0.55, size.height * 0.66)
      ..lineTo(size.width * 0.70, size.height * 0.67)
      ..lineTo(size.width * 0.72, size.height * 0.88);
    canvas.drawPath(silhouette, body);
    canvas.drawLine(
      Offset(size.width * 0.49, size.height * 0.39),
      Offset(size.width * 0.67, size.height * 0.57),
      Paint()
        ..color = const Color(0xFF91C7A6).withValues(alpha: 0.78)
        ..strokeWidth = 15
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(size.width * 0.55, size.height * 0.22),
      26,
      Paint()..color = const Color(0xFF91C7A6).withValues(alpha: 0.82),
    );

    // 桌面绿植
    final pot = Paint()
      ..color = const Color(0xFFB58B5E).withValues(alpha: 0.82);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.80, size.height * 0.57, 26, 30),
        const Radius.circular(5),
      ),
      pot,
    );
    final leaf = Paint()
      ..color = const Color(0xFF7DD3A4).withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.82, size.height * 0.57),
      Offset(size.width * 0.80, size.height * 0.48),
      leaf,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.77, size.height * 0.47),
        width: 22,
        height: 10,
      ),
      leaf,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.85, size.height * 0.45),
        width: 20,
        height: 9,
      ),
      leaf,
    );

    // 轻量的扫描光带
    final scan = Paint()
      ..shader =
          LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: 0.08),
              Colors.white.withValues(alpha: 0),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(
            Rect.fromLTWH(
              0,
              size.height * 0.42,
              size.width,
              size.height * 0.12,
            ),
          );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.42, size.width, size.height * 0.12),
      scan,
    );
  }

  void _paintFrontFigure(Canvas canvas, Size size) {
    final dark = const Color(0xFF91C7A6).withValues(alpha: 0.78);
    final body = Paint()
      ..color = dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 24
      ..strokeCap = StrokeCap.round;
    final thin = Paint()
      ..color = dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round;

    // 椅背
    canvas.drawLine(
      Offset(size.width * 0.33, size.height * 0.26),
      Offset(size.width * 0.33, size.height * 0.74),
      Paint()
        ..color = const Color(0xFF697581).withValues(alpha: 0.45)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(size.width * 0.67, size.height * 0.26),
      Offset(size.width * 0.67, size.height * 0.74),
      Paint()
        ..color = const Color(0xFF697581).withValues(alpha: 0.45)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    // 正面头肩、躯干、手臂、腿
    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.22),
      27,
      Paint()..color = dark,
    );
    canvas.drawLine(
      Offset(size.width * 0.50, size.height * 0.295),
      Offset(size.width * 0.50, size.height * 0.365),
      thin,
    );
    canvas.drawLine(
      Offset(size.width * 0.40, size.height * 0.37),
      Offset(size.width * 0.60, size.height * 0.37),
      body,
    );
    canvas.drawLine(
      Offset(size.width * 0.42, size.height * 0.39),
      Offset(size.width * 0.35, size.height * 0.56),
      thin,
    );
    canvas.drawLine(
      Offset(size.width * 0.58, size.height * 0.39),
      Offset(size.width * 0.65, size.height * 0.56),
      thin,
    );
    canvas.drawLine(
      Offset(size.width * 0.43, size.height * 0.39),
      Offset(size.width * 0.37, size.height * 0.60),
      thin,
    );
    canvas.drawLine(
      Offset(size.width * 0.57, size.height * 0.39),
      Offset(size.width * 0.63, size.height * 0.60),
      thin,
    );
    canvas.drawLine(
      Offset(size.width * 0.43, size.height * 0.56),
      Offset(size.width * 0.57, size.height * 0.56),
      body,
    );
    canvas.drawLine(
      Offset(size.width * 0.43, size.height * 0.57),
      Offset(size.width * 0.43, size.height * 0.79),
      body,
    );
    canvas.drawLine(
      Offset(size.width * 0.57, size.height * 0.57),
      Offset(size.width * 0.57, size.height * 0.79),
      body,
    );
    canvas.drawLine(
      Offset(size.width * 0.43, size.height * 0.79),
      Offset(size.width * 0.42, size.height * 0.95),
      body,
    );
    canvas.drawLine(
      Offset(size.width * 0.57, size.height * 0.79),
      Offset(size.width * 0.58, size.height * 0.95),
      body,
    );

    // 桌面和绿植在画面两侧，不挡住坐姿。
    final desk = Paint()
      ..color = const Color(0xFF53606C).withValues(alpha: 0.6);
    canvas.drawRect(
      Rect.fromLTWH(
        0,
        size.height * 0.73,
        size.width * 0.28,
        size.height * 0.05,
      ),
      desk,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.72,
        size.height * 0.73,
        size.width * 0.28,
        size.height * 0.05,
      ),
      desk,
    );
  }

  @override
  bool shouldRepaint(covariant _DemoScenePainter oldDelegate) =>
      oldDelegate.frame != frame || oldDelegate.view != view;
}
