import 'package:flutter_test/flutter_test.dart';
import 'package:spine_line/domain/posture_engine.dart';
import 'package:spine_line/domain/posture_models.dart';

PoseFrame frame(Map<Joint, List<double>> data) {
  final landmarks = <Joint, Landmark>{};
  for (final entry in data.entries) {
    landmarks[entry.key] = Landmark(
      joint: entry.key,
      x: entry.value[0],
      y: entry.value[1],
      z: entry.value.length > 2 ? entry.value[2] : 0,
      likelihood: entry.value.length > 3 ? entry.value[3] : 0.95,
    );
  }
  return PoseFrame(landmarks: landmarks, timestamp: DateTime.now());
}

Map<Joint, List<double>> sidePose({
  double earX = 0.505,
  double shoulderX = 0.49,
}) => {
  Joint.nose: [0.61, 0.245, 0, 0.95],
  Joint.leftEar: [earX, 0.235, 0, 0.7],
  Joint.rightEar: [earX + 0.004, 0.235, 0, 0.95],
  Joint.leftShoulder: [shoulderX - 0.01, 0.365, 0, 0.9],
  Joint.rightShoulder: [shoulderX, 0.365, 0, 0.95],
  Joint.leftHip: [0.494, 0.57, 0, 0.7],
  Joint.rightHip: [0.502, 0.57, 0, 0.95],
  Joint.leftKnee: [0.63, 0.665, 0, 0.9],
  Joint.rightKnee: [0.638, 0.665, 0, 0.9],
  Joint.leftAnkle: [0.707, 0.884, 0, 0.8],
  Joint.rightAnkle: [0.715, 0.884, 0, 0.9],
};

Map<Joint, List<double>> frontPose({
  double leftShoulderY = 0.368,
  double rightShoulderY = 0.368,
  double leftEarY = 0.245,
  double rightEarY = 0.245,
}) => {
  Joint.nose: [0.5, 0.245, 0, 0.95],
  Joint.leftEar: [0.445, leftEarY, 0, 0.9],
  Joint.rightEar: [0.555, rightEarY, 0, 0.9],
  Joint.leftShoulder: [0.398, leftShoulderY, 0, 0.95],
  Joint.rightShoulder: [0.602, rightShoulderY, 0, 0.95],
  Joint.leftHip: [0.432, 0.578, 0, 0.92],
  Joint.rightHip: [0.568, 0.578, 0, 0.92],
  Joint.leftKnee: [0.43, 0.79, 0, 0.86],
  Joint.rightKnee: [0.57, 0.79, 0, 0.86],
  Joint.leftAnkle: [0.42, 0.956, 0, 0.8],
  Joint.rightAnkle: [0.58, 0.956, 0, 0.8],
};

void main() {
  group('PostureEngine side view', () {
    test('natural side pose scores well', () {
      final engine = PostureEngine();
      final result = engine.analyse(frame(sidePose()));
      expect(result.hasPose, isTrue);
      expect(result.view, PostureView.side);
      expect(result.score, greaterThan(85));
      expect(result.primary?.kind, isNot(IssueKind.forwardHead));
    });

    test('forward ear triggers forward-head finding', () {
      final engine = PostureEngine();
      final result = engine.analyse(frame(sidePose(earX: 0.61)));
      expect(result.view, PostureView.side);
      expect(
        result.findings.any((f) => f.kind == IssueKind.forwardHead),
        isTrue,
      );
      expect(result.score, lessThan(85));
    });
  });

  group('PostureEngine front view', () {
    test('even shoulders pass', () {
      final engine = PostureEngine();
      final result = engine.analyse(frame(frontPose()));
      expect(result.view, PostureView.front);
      expect(result.score, greaterThan(85));
    });

    test('uneven shoulders trigger shoulder-tilt finding', () {
      final engine = PostureEngine();
      final result = engine.analyse(frame(frontPose(leftShoulderY: 0.40)));
      expect(result.view, PostureView.front);
      expect(
        result.findings.any((f) => f.kind == IssueKind.shoulderTilt),
        isTrue,
      );
    });

    test('tilted ears trigger head-tilt finding', () {
      final engine = PostureEngine();
      final result = engine.analyse(frame(frontPose(leftEarY: 0.27)));
      expect(result.findings.any((f) => f.kind == IssueKind.headTilt), isTrue);
    });
  });
}
