import 'posture_models.dart';

/// 对 ML Kit 的逐帧关键点做轻量时序平滑。
///
/// - 静止时 alpha 小，压住关键点抖动；
/// - 明显移动时 alpha 自动变大，避免动作跟手太慢。
/// 只作用于分析/骨架显示，不改变原始帧和隐私边界。
class PoseSmoother {
  PoseSmoother({
    this.minAlpha = 0.12,
    this.maxAlpha = 0.58,
    this.motionScale = 28.0,
  });

  final double minAlpha;
  final double maxAlpha;

  /// 关键点移动达到这个像素量时，视为真实动作，提升响应。
  final double motionScale;

  final Map<Joint, Point3> _previous = {};

  PoseFrame update(PoseFrame frame) {
    if (frame.landmarks.isEmpty) {
      _previous.clear();
      return frame;
    }

    final smoothed = <Joint, Landmark>{};
    for (final entry in frame.landmarks.entries) {
      final lm = entry.value;
      if (lm.likelihood < 0.32) {
        smoothed[entry.key] = lm;
        continue;
      }
      final raw = Point3(lm.x, lm.y, lm.z);
      final previous = _previous[entry.key];
      if (previous == null) {
        _previous[entry.key] = raw;
        smoothed[entry.key] = lm;
        continue;
      }

      final speed = (raw - previous).length;
      final progress = (speed / motionScale).clamp(0.0, 1.0);
      final alpha = (minAlpha + (maxAlpha - minAlpha) * progress).clamp(
        minAlpha,
        maxAlpha,
      );
      final next = previous * (1 - alpha) + raw * alpha;
      _previous[entry.key] = next;
      smoothed[entry.key] = Landmark(
        joint: lm.joint,
        x: next.x,
        y: next.y,
        z: next.z,
        likelihood: lm.likelihood,
      );
    }

    // 已经离开画面的关节不要拖着旧坐标。
    _previous.removeWhere((joint, _) => !frame.landmarks.containsKey(joint));

    return PoseFrame(
      landmarks: smoothed,
      timestamp: frame.timestamp,
      mirrored: frame.mirrored,
      imageWidth: frame.imageWidth,
      imageHeight: frame.imageHeight,
      rotationDegrees: frame.rotationDegrees,
    );
  }
}
