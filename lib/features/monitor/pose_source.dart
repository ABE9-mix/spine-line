import 'package:flutter/widgets.dart';

import '../../domain/posture_models.dart';

enum PoseCameraFacing { front, back }

class PoseSourceException implements Exception {
  const PoseSourceException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class PoseSource {
  bool get isDemo;
  bool get mirrored;
  bool get isReady;
  Stream<PoseFrame> get frames;
  Future<void> start({PoseCameraFacing facing = PoseCameraFacing.front});
  Future<void> switchCamera();
  Future<void> stop();
  Future<void> dispose();
  Widget buildPreview();
  void setViewPreference(PostureView view);
}
