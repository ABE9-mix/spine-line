import 'dart:math' as math;

import 'posture_models.dart';

/// 纯 Dart 的坐姿分析器。
///
/// 设计要点：
/// 1. 前后帧 EMA 平滑，降低关键点抖动；
/// 2. 侧面看「耳—肩」与「肩—髋」几何，正面看肩线、耳线、躯干中线；
/// 3. 自动视角根据肩宽 / 躯干长度比例判断，并带滞回；
/// 4. 输出连续 severity，而不是硬分类，方便 UI 和提醒状态机使用。
class PostureEngine {
  PostureEngine({this.calibration});

  CalibrationBaseline? calibration;
  PostureView _lastView = PostureView.unknown;
  final Map<Joint, Point3> _smoothed = {};

  static const _visibilityThreshold = 0.55;
  static const _emaAlpha = 0.28;

  PostureAssessment analyse(
    PoseFrame frame, {
    PostureView preference = PostureView.auto,
    double sensitivity = 1.0,
  }) {
    final landmarks = frame.landmarks;
    final rawLeftShoulder = landmarks[Joint.leftShoulder];
    final rawRightShoulder = landmarks[Joint.rightShoulder];
    final rawLeftHip = landmarks[Joint.leftHip];
    final rawRightHip = landmarks[Joint.rightHip];
    final leftShoulder = _get(landmarks, Joint.leftShoulder);
    final rightShoulder = _get(landmarks, Joint.rightShoulder);
    final leftHip = _get(landmarks, Joint.leftHip);
    final rightHip = _get(landmarks, Joint.rightHip);

    if (leftShoulder == null || rightShoulder == null) {
      return PostureAssessment.noPose;
    }

    final shoulderMid = Point3.midpoint(leftShoulder, rightShoulder);
    final hasHips = leftHip != null && rightHip != null;
    final hipMid = hasHips ? Point3.midpoint(leftHip, rightHip) : null;
    final torsoLength = hipMid == null
        ? math.max(Point3.distance(leftShoulder, rightShoulder) * 1.25, 0.10)
        : math.max(Point3.distance(shoulderMid, hipMid), 0.10);
    final shoulderRatio =
        Point3.distance(leftShoulder, rightShoulder) / torsoLength;

    final nose = landmarks[Joint.nose];
    final leftEar = landmarks[Joint.leftEar];
    final rightEar = landmarks[Joint.rightEar];

    final view = _resolveView(
      preference,
      shoulderRatio,
      leftEar,
      rightEar,
      nose,
    );
    final confidence = _confidence([
      rawLeftShoulder,
      rawRightShoulder,
      rawLeftHip,
      rawRightHip,
      nose,
      leftEar,
      rightEar,
    ]);

    if (view == PostureView.unknown) {
      return PostureAssessment(
        score: 0,
        view: view,
        metrics: PostureMetrics(confidence: confidence),
        findings: const [],
        message: '调整一下机位：让肩膀和髋部都入镜',
        hasPose: false,
      );
    }

    final findings = <PostureFinding>[];
    final metrics = view == PostureView.side
        ? _analyseSide(
            landmarks: landmarks,
            shoulderMid: shoulderMid,
            hipMid: hipMid,
            torsoLength: torsoLength,
            nose: nose,
            leftEar: leftEar,
            rightEar: rightEar,
            findings: findings,
            sensitivity: sensitivity,
          )
        : _analyseFront(
            landmarks: landmarks,
            leftShoulder: leftShoulder,
            rightShoulder: rightShoulder,
            shoulderMid: shoulderMid,
            hipMid: hipMid,
            torsoLength: torsoLength,
            nose: nose,
            leftEar: leftEar,
            rightEar: rightEar,
            findings: findings,
            sensitivity: sensitivity,
          );

    findings.sort((a, b) => b.severity.compareTo(a.severity));
    final scoredFindings = findings.where((f) => f.severity > 0.04).toList();
    final penalty = scoredFindings.fold<double>(
      0,
      (sum, f) => sum + _penalty(f, sensitivity),
    );
    final score = (100 - penalty).clamp(50, 100).round();
    final primary = scoredFindings.isEmpty ? null : scoredFindings.first;

    final message = primary == null
        ? (view == PostureView.side ? '耳肩对齐，背线很漂亮' : '肩线平稳，继续保持')
        : primary.kind.advice;

    return PostureAssessment(
      score: score,
      view: view,
      metrics: metrics.copyWith(confidence: confidence),
      findings: scoredFindings,
      message: message,
      hasPose: true,
      primary: primary,
    );
  }

  double _penalty(PostureFinding f, double sensitivity) {
    final base = switch (f.kind) {
      IssueKind.forwardHead => 38.0,
      IssueKind.slouch => 28.0,
      IssueKind.headTilt => 16.0,
      IssueKind.shoulderTilt => 13.0,
      IssueKind.trunkLean => 20.0,
      IssueKind.crossLeg => 10.0,
      IssueKind.sedentary => 0.0,
      IssueKind.none => 0.0,
    };
    return base * f.severity * sensitivity;
  }

  PostureMetrics _analyseSide({
    required Map<Joint, Landmark> landmarks,
    required Point3 shoulderMid,
    required Point3? hipMid,
    required double torsoLength,
    required Landmark? nose,
    required Landmark? leftEar,
    required Landmark? rightEar,
    required List<PostureFinding> findings,
    required double sensitivity,
  }) {
    final ear = _moreVisible(leftEar, rightEar);
    final earPoint = ear == null ? null : _get(landmarks, ear.joint);
    final facePoint = nose != null ? _get(landmarks, Joint.nose) : earPoint;
    final facing = facePoint == null ? 1.0 : (facePoint.x - shoulderMid.x).sign;

    double? headForwardDeg;
    if (earPoint != null && confidenceOf(ear) > 0.45) {
      final dx = (earPoint.x - shoulderMid.x) * facing;
      final dy = math.max(shoulderMid.y - earPoint.y, 0.02);
      headForwardDeg =
          _angleFromVertical(dx, dy) - (calibration?.headForwardDeg ?? 0);
      final severity = _severity(
        headForwardDeg,
        10 / sensitivity,
        28 / sensitivity,
      );
      findings.add(
        PostureFinding(
          kind: IssueKind.forwardHead,
          severity: severity,
          valueText: '${headForwardDeg.round()}°',
        ),
      );
    }

    double? trunkLeanDeg;
    if (hipMid != null) {
      trunkLeanDeg =
          _angleFromVertical(
            shoulderMid.x - hipMid.x,
            math.max(hipMid.y - shoulderMid.y, 0.04),
          ) -
          (calibration?.trunkLeanDeg ?? 0);
      final severity = _severity(
        trunkLeanDeg.abs(),
        9 / sensitivity,
        22 / sensitivity,
      );
      findings.add(
        PostureFinding(
          kind: IssueKind.trunkLean,
          severity: severity,
          valueText: '${trunkLeanDeg.abs().round()}°',
        ),
      );

      final slouchRatio = ((shoulderMid.x - hipMid.x) * facing) / torsoLength;
      final slouchSeverity = _severity(
        slouchRatio,
        0.06 / sensitivity,
        0.20 / sensitivity,
      );
      findings.add(
        PostureFinding(
          kind: IssueKind.slouch,
          severity: slouchSeverity,
          valueText: slouchSeverity > 0.3 ? '含胸' : '自然',
        ),
      );
    }

    double? hipAngleDeg;
    final leftKnee = _get(landmarks, Joint.leftKnee);
    final rightKnee = _get(landmarks, Joint.rightKnee);
    final knee = _moreVisiblePoint(leftKnee, rightKnee);
    final hip = hipMid;
    if (hip != null && knee != null) {
      hipAngleDeg = _angleAt(shoulderMid, hip, knee);
      final severity = _severity(
        88 - hipAngleDeg,
        5 / sensitivity,
        25 / sensitivity,
      );
      findings.add(
        PostureFinding(
          kind: IssueKind.slouch,
          severity: severity * 0.65,
          valueText: '${hipAngleDeg.round()}°',
        ),
      );
    }

    return PostureMetrics(
      headForwardDeg: headForwardDeg,
      trunkLeanDeg: trunkLeanDeg,
      hipAngleDeg: hipAngleDeg,
      confidence: 0,
    );
  }

  PostureMetrics _analyseFront({
    required Map<Joint, Landmark> landmarks,
    required Point3 leftShoulder,
    required Point3 rightShoulder,
    required Point3 shoulderMid,
    required Point3? hipMid,
    required double torsoLength,
    required Landmark? nose,
    required Landmark? leftEar,
    required Landmark? rightEar,
    required List<PostureFinding> findings,
    required double sensitivity,
  }) {
    final shoulderTilt = _lineTilt(leftShoulder, rightShoulder);
    final shoulderSeverity = _severity(
      (shoulderTilt - (calibration?.shoulderTiltDeg ?? 0)).abs(),
      3.5 / sensitivity,
      10 / sensitivity,
    );
    findings.add(
      PostureFinding(
        kind: IssueKind.shoulderTilt,
        severity: shoulderSeverity,
        valueText: '${shoulderTilt.toStringAsFixed(1)}°',
      ),
    );

    double? headTilt;
    if (leftEar != null && rightEar != null) {
      headTilt = _lineTilt(
        Point3(leftEar.x, leftEar.y),
        Point3(rightEar.x, rightEar.y),
      );
      final severity = _severity(
        (headTilt - (calibration?.headTiltDeg ?? 0)).abs(),
        3.5 / sensitivity,
        12 / sensitivity,
      );
      findings.add(
        PostureFinding(
          kind: IssueKind.headTilt,
          severity: severity,
          valueText: '${headTilt.toStringAsFixed(1)}°',
        ),
      );
    }

    double? trunkLean;
    if (hipMid != null) {
      trunkLean = _angleFromVertical(
        shoulderMid.x - hipMid.x,
        math.max(hipMid.y - shoulderMid.y, 0.04),
      );
      final severity = _severity(
        (trunkLean - (calibration?.trunkLeanDeg ?? 0)).abs(),
        4.5 / sensitivity,
        14 / sensitivity,
      );
      findings.add(
        PostureFinding(
          kind: IssueKind.trunkLean,
          severity: severity,
          valueText: '${trunkLean.abs().toStringAsFixed(1)}°',
        ),
      );
    }

    final legsVisible = _legsVisible(landmarks);
    if (legsVisible) {
      final cross = _detectCrossLeg(landmarks);
      findings.add(
        PostureFinding(
          kind: IssueKind.crossLeg,
          severity: cross ? 0.8 : 0,
          valueText: cross ? '已交叉' : '自然',
        ),
      );
    }

    return PostureMetrics(
      trunkLeanDeg: trunkLean,
      headTiltDeg: headTilt,
      shoulderTiltDeg: shoulderTilt,
      legsVisible: legsVisible,
      confidence: 0,
    );
  }

  bool _legsVisible(Map<Joint, Landmark> landmarks) {
    final joints = [
      Joint.leftKnee,
      Joint.rightKnee,
      Joint.leftAnkle,
      Joint.rightAnkle,
      Joint.leftHip,
      Joint.rightHip,
    ];
    return joints.every((j) {
      final lm = landmarks[j];
      return lm != null &&
          lm.likelihood > 0.52 &&
          lm.x > 0.02 &&
          lm.x < 0.98 &&
          lm.y < 0.98;
    });
  }

  bool _detectCrossLeg(Map<Joint, Landmark> landmarks) {
    final lh = landmarks[Joint.leftHip];
    final rh = landmarks[Joint.rightHip];
    final la = landmarks[Joint.leftAnkle];
    final ra = landmarks[Joint.rightAnkle];
    if (lh == null || rh == null || la == null || ra == null) return false;
    // 用髋部左右关系判断图像左右，再看脚踝是否越过身体中线。
    final leftIsImageLeft = lh.x < rh.x;
    final cross = leftIsImageLeft
        ? (la.x > rh.x + 0.02 || ra.x < lh.x - 0.02)
        : (ra.x > lh.x + 0.02 || la.x < rh.x - 0.02);
    return cross;
  }

  PostureView _resolveView(
    PostureView preference,
    double shoulderRatio,
    Landmark? leftEar,
    Landmark? rightEar,
    Landmark? nose,
  ) {
    if (preference == PostureView.front || preference == PostureView.side) {
      _lastView = preference;
      return preference;
    }

    PostureView detected;
    if (shoulderRatio < 0.40) {
      detected = PostureView.side;
    } else if (shoulderRatio > 0.62) {
      detected = PostureView.front;
    } else {
      // 灰色地带：正面时双耳通常都可见；侧面时只有一只耳朵稳定可见。
      final earsVisible = [
        if (leftEar != null && leftEar.likelihood > 0.5) 1,
        if (rightEar != null && rightEar.likelihood > 0.5) 1,
      ].length;
      detected = earsVisible >= 2 ? PostureView.front : PostureView.side;
    }

    // 滞回：避免在两档之间来回跳。
    if (_lastView != PostureView.unknown && detected != _lastView) {
      final threshold = _lastView == PostureView.side ? 0.52 : 0.50;
      if (shoulderRatio > threshold && shoulderRatio < 0.60) {
        return _lastView;
      }
    }
    _lastView = detected;
    return detected;
  }

  double _severity(double value, double warnAt, double maxAt) {
    if (value <= warnAt) return 0;
    return ((value - warnAt) / math.max(maxAt - warnAt, 0.001)).clamp(0.0, 1.0);
  }

  double _lineTilt(Point3 a, Point3 b) {
    final dx = (b.x - a.x).abs();
    final dy = (b.y - a.y).abs();
    if (dx < 0.0001) return 90;
    var angle = math.atan2(dy, dx) * 180 / math.pi;
    if (angle > 90) angle = 180 - angle;
    return angle;
  }

  double _angleFromVertical(double dx, double dy) {
    if (dy.abs() < 0.0001) return 90;
    return math.atan2(dx.abs(), dy.abs()) * 180 / math.pi;
  }

  double _angleAt(Point3 a, Point3 b, Point3 c) {
    final v1 = (a - b).normalized();
    final v2 = (c - b).normalized();
    final dot = (v1.x * v2.x + v1.y * v2.y + v1.z * v2.z).clamp(-1.0, 1.0);
    return math.acos(dot) * 180 / math.pi;
  }

  double _confidence(List<Landmark?> points) {
    final valid = points.whereType<Landmark>().toList();
    if (valid.isEmpty) return 0;
    return valid.map((p) => p.likelihood).reduce((a, b) => a + b) /
        valid.length;
  }

  Landmark? _moreVisible(Landmark? a, Landmark? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.likelihood >= b.likelihood ? a : b;
  }

  Point3? _moreVisiblePoint(Point3? a, Point3? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.y <= b.y ? a : b;
  }

  Point3? _get(Map<Joint, Landmark> map, Joint joint) {
    final lm = map[joint];
    if (lm == null || lm.likelihood < _visibilityThreshold) return null;
    final raw = Point3(lm.x, lm.y, lm.z);
    final previous = _smoothed[joint];
    final next = previous == null
        ? raw
        : previous * (1 - _emaAlpha) + raw * _emaAlpha;
    _smoothed[joint] = next;
    return next;
  }

  double confidenceOf(Landmark? landmark) => landmark?.likelihood ?? 0;
}

extension on PostureMetrics {
  PostureMetrics copyWith({double? confidence}) => PostureMetrics(
    headForwardDeg: headForwardDeg,
    trunkLeanDeg: trunkLeanDeg,
    headTiltDeg: headTiltDeg,
    shoulderTiltDeg: shoulderTiltDeg,
    hipAngleDeg: hipAngleDeg,
    legsVisible: legsVisible,
    confidence: confidence ?? this.confidence,
  );
}
