import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/widgets/visuals.dart';
import '../../domain/posture_models.dart';
import 'pose_source.dart';

/// Web / 桌面预览使用的模拟姿态源。
/// 只生成关键点，不读取任何摄像头；Android 真机走 MediaPipe 适配器。
class DemoPoseSource implements PoseSource {
  DemoPoseSource();

  final _frames = StreamController<PoseFrame>.broadcast();
  Timer? _timer;
  PostureView _view = PostureView.side;
  int _tick = 0;
  bool _running = false;

  @override
  bool get isDemo => true;

  @override
  bool get mirrored => false;

  @override
  bool get isReady => _running;

  @override
  Stream<PoseFrame> get frames => _frames.stream;

  @override
  Future<void> start({PoseCameraFacing facing = PoseCameraFacing.front}) async {
    _running = true;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 120), (_) => _emit());
    _emit();
  }

  @override
  Future<void> switchCamera() async {
    _view = _view == PostureView.side ? PostureView.front : PostureView.side;
  }

  @override
  void setViewPreference(PostureView view) {
    if (view != PostureView.auto && view != PostureView.unknown) {
      _view = view;
    }
  }

  @override
  Future<void> stop() async {
    _running = false;
    _timer?.cancel();
    _timer = null;
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _frames.close();
  }

  @override
  Widget buildPreview() => _DemoPreview(view: _view);

  void _emit() {
    if (!_running) return;
    _tick++;
    final sway = math.sin(_tick / 18) * 0.012;
    final breath = math.sin(_tick / 26) * 0.006;
    final points = <Joint, Landmark>{};

    void add(
      Joint joint,
      double x,
      double y, [
      double likelihood = 0.94,
      double z = 0,
    ]) {
      points[joint] = Landmark(
        joint: joint,
        x: x,
        y: y,
        z: z,
        likelihood: likelihood,
      );
    }

    if (_view == PostureView.side) {
      // 侧坐在桌前：面朝画面右侧。
      add(Joint.leftEar, 0.500 + sway * 0.3, 0.235 + breath, 0.72);
      add(Joint.rightEar, 0.504 + sway * 0.3, 0.235 + breath, 0.91);
      add(Joint.leftEyeInner, 0.585 + sway * 0.2, 0.222 + breath, 0.55);
      add(Joint.leftEye, 0.594 + sway * 0.2, 0.221 + breath, 0.55);
      add(Joint.rightEyeInner, 0.585 + sway * 0.2, 0.222 + breath, 0.88);
      add(Joint.rightEye, 0.594 + sway * 0.2, 0.221 + breath, 0.88);
      add(Joint.nose, 0.612 + sway, 0.245 + breath, 0.92);
      add(Joint.leftMouth, 0.605 + sway, 0.262 + breath, 0.65);
      add(Joint.rightMouth, 0.605 + sway, 0.262 + breath, 0.88);
      add(Joint.leftShoulder, 0.482, 0.365 + breath * 0.4, 0.64);
      add(Joint.rightShoulder, 0.492, 0.365 + breath * 0.4, 0.94);
      add(Joint.leftElbow, 0.515, 0.475 + breath * 0.3, 0.72);
      add(Joint.rightElbow, 0.520, 0.478 + breath * 0.3, 0.88);
      add(Joint.leftWrist, 0.642, 0.565 + breath * 0.2, 0.73);
      add(Joint.rightWrist, 0.648, 0.568 + breath * 0.2, 0.91);
      add(Joint.leftHip, 0.494, 0.570 + breath * 0.3, 0.67);
      add(Joint.rightHip, 0.502, 0.570 + breath * 0.3, 0.93);
      add(Joint.leftKnee, 0.630, 0.665 + breath * 0.2, 0.61);
      add(Joint.rightKnee, 0.638, 0.665 + breath * 0.2, 0.88);
      add(Joint.leftAnkle, 0.707, 0.884, 0.56);
      add(Joint.rightAnkle, 0.715, 0.884, 0.85);
      add(Joint.leftHeel, 0.704, 0.902, 0.50);
      add(Joint.rightHeel, 0.712, 0.902, 0.80);
      add(Joint.leftFootIndex, 0.756, 0.900, 0.47);
      add(Joint.rightFootIndex, 0.764, 0.900, 0.77);
    } else {
      // 正面坐姿：肩线与髋线可见。
      add(Joint.nose, 0.500 + sway * 0.35, 0.245 + breath, 0.96);
      add(Joint.leftEyeInner, 0.478 + sway, 0.226 + breath, 0.92);
      add(Joint.rightEyeInner, 0.522 + sway, 0.226 + breath, 0.92);
      add(Joint.leftEye, 0.470 + sway, 0.225 + breath, 0.92);
      add(Joint.rightEye, 0.530 + sway, 0.225 + breath, 0.92);
      add(Joint.leftEar, 0.445 + sway, 0.245 + breath, 0.90);
      add(Joint.rightEar, 0.555 + sway, 0.245 + breath, 0.90);
      add(Joint.leftMouth, 0.488 + sway, 0.266 + breath, 0.85);
      add(Joint.rightMouth, 0.512 + sway, 0.266 + breath, 0.85);
      add(Joint.leftShoulder, 0.398, 0.368 + breath * 0.4, 0.95);
      add(Joint.rightShoulder, 0.602, 0.368 + breath * 0.4, 0.95);
      add(Joint.leftElbow, 0.360, 0.490, 0.83);
      add(Joint.rightElbow, 0.640, 0.490, 0.83);
      add(Joint.leftWrist, 0.365, 0.610, 0.80);
      add(Joint.rightWrist, 0.635, 0.610, 0.80);
      add(Joint.leftHip, 0.432, 0.578 + breath * 0.3, 0.92);
      add(Joint.rightHip, 0.568, 0.578 + breath * 0.3, 0.92);
      add(Joint.leftKnee, 0.430, 0.790, 0.86);
      add(Joint.rightKnee, 0.570, 0.790, 0.86);
      add(Joint.leftAnkle, 0.420, 0.956, 0.80);
      add(Joint.rightAnkle, 0.580, 0.956, 0.80);
      add(Joint.leftHeel, 0.416, 0.968, 0.72);
      add(Joint.rightHeel, 0.584, 0.968, 0.72);
      add(Joint.leftFootIndex, 0.455, 0.970, 0.68);
      add(Joint.rightFootIndex, 0.545, 0.970, 0.68);
    }

    _frames.add(
      PoseFrame(landmarks: points, timestamp: DateTime.now(), mirrored: false),
    );
  }
}

class _DemoPreview extends StatelessWidget {
  const _DemoPreview({required this.view});
  final PostureView view;

  @override
  Widget build(BuildContext context) {
    return RepositoryProviderDemo(child: DemoCameraScene(view: view));
  }
}

/// Demo preview needs no frame; the silhouette is painted independently.
class RepositoryProviderDemo extends StatelessWidget {
  const RepositoryProviderDemo({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

PoseSource createPoseSource() => DemoPoseSource();
