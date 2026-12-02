import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart' hide Landmark;
import 'package:permission_handler/permission_handler.dart';

import '../../domain/posture_models.dart';
import 'pose_source.dart';

/// Android / iOS 的本地姿态源。
/// CameraX / AVFoundation 取帧 -> MediaPipe Pose Landmarker 在设备端推理。
/// 画面帧不写入磁盘，也不发往网络。
class MediaPipePoseSource implements PoseSource {
  final _frames = StreamController<PoseFrame>.broadcast();
  final Stopwatch _clock = Stopwatch()..start();
  CameraController? _controller;
  PoseLandmarker? _landmarker;
  StreamSubscription<PoseLandmarkerResult>? _resultSubscription;
  List<CameraDescription> _cameras = const [];
  PoseCameraFacing _facing = PoseCameraFacing.back;
  bool _processing = false;
  bool _ready = false;
  int _lastTimestamp = -1;
  int _lastFrameAt = 0;
  int _imageLogCount = 0;

  /// 低端机默认最多 10 次/秒的分析；相机以 30Hz 回调时，
  /// 被门控丢弃的帧不会进入 NV21→RGBA 转换。
  static const _analysisIntervalMs = 100;

  @override
  bool get isDemo => false;

  @override
  bool get mirrored => _facing == PoseCameraFacing.front;

  @override
  bool get isReady => _ready;

  @override
  Stream<PoseFrame> get frames => _frames.stream;

  @override
  Future<void> start({PoseCameraFacing facing = PoseCameraFacing.front}) async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      throw const PoseSourceException('需要相机权限才能开始监测');
    }
    _facing = facing;
    _cameras = await availableCameras();
    if (_cameras.isEmpty) {
      throw const PoseSourceException('没有找到可用摄像头');
    }
    _landmarker ??= await PoseLandmarker.create(
      PoseLandmarkerOptions(
        model: VisionModels.poseLandmarker,
        runningMode: RunningMode.liveStream,
        numPoses: 1,
      ),
    );
    _resultSubscription ??= _landmarker!.results.listen(_onResult);
    await _openSelectedCamera();
  }

  Future<void> _openSelectedCamera() async {
    final description = _cameras.firstWhere(
      (c) =>
          c.lensDirection ==
          (_facing == PoseCameraFacing.front
              ? CameraLensDirection.front
              : CameraLensDirection.back),
      orElse: () => _cameras.first,
    );
    final controller = CameraController(
      description,
      ResolutionPreset.medium,
      enableAudio: false,
      // CameraX 直接给 NV21；MediaPipe 需要 RGBA，由 _cameraToRgba 转换。
      imageFormatGroup: ImageFormatGroup.nv21,
    );
    await controller.initialize();
    _controller = controller;
    await controller.startImageStream(_onImage);
    _ready = true;
  }

  @override
  Future<void> switchCamera() async {
    await _stopStream();
    _facing = _facing == PoseCameraFacing.front
        ? PoseCameraFacing.back
        : PoseCameraFacing.front;
    await _openSelectedCamera();
  }

  Future<void> _stopStream() async {
    final controller = _controller;
    _controller = null;
    _ready = false;
    if (controller != null) {
      try {
        if (controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
      } catch (_) {}
      await controller.dispose();
    }
  }

  @override
  Future<void> stop() async {
    await _stopStream();
  }

  @override
  Future<void> dispose() async {
    await _stopStream();
    await _resultSubscription?.cancel();
    _resultSubscription = null;
    await _landmarker?.dispose();
    _landmarker = null;
    await _frames.close();
  }

  @override
  void setViewPreference(PostureView view) {
    // 视角偏好由分析层使用，采集层无需切换硬件。
  }

  @override
  Widget buildPreview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const ColoredBox(color: Color(0xFF20352A));
    }
    final previewSize = controller.value.previewSize;
    if (previewSize == null) {
      return CameraPreview(controller);
    }
    Widget preview = CameraPreview(controller);
    if (mirrored) {
      preview = Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(-1, 1, 1),
        child: preview,
      );
    }
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: previewSize.height,
        height: previewSize.width,
        child: preview,
      ),
    );
  }

  Future<void> _onImage(CameraImage image) async {
    if (_processing || !_ready) return;
    final wallClock = DateTime.now().millisecondsSinceEpoch;
    if (wallClock - _lastFrameAt < _analysisIntervalMs) return;
    _lastFrameAt = wallClock;
    _processing = true;
    final landmarker = _landmarker;
    final controller = _controller;
    if (landmarker == null || controller == null) {
      _processing = false;
      return;
    }
    try {
      final rgba = _cameraToRgba(image);
      final input = VisionImage.fromPixels(
        pixels: rgba,
        width: image.width,
        height: image.height,
        format: VisionPixelFormat.rgba,
      );
      final now = _clock.elapsedMilliseconds;
      _lastTimestamp = now > _lastTimestamp ? now : _lastTimestamp + 1;
      landmarker.detectAsync(
        input,
        timestampMilliseconds: _lastTimestamp,
        rotationDegrees: controller.description.sensorOrientation % 360,
      );
    } catch (error) {
      debugPrint('MediaPipe pose error: $error');
      _frames.add(PoseFrame(landmarks: const {}, timestamp: DateTime.now()));
    } finally {
      _processing = false;
    }
  }

  void _onResult(PoseLandmarkerResult result) {
    if (result.poseLandmarks.isEmpty) {
      _frames.add(
        PoseFrame(
          landmarks: const {},
          timestamp: DateTime.now(),
          imageWidth: result.imageWidth.toDouble(),
          imageHeight: result.imageHeight.toDouble(),
        ),
      );
      return;
    }
    final pose = result.poseLandmarks.first;
    final landmarks = <Joint, Landmark>{};
    for (var i = 0; i < pose.length && i < Joint.values.length; i++) {
      final lm = pose[i];
      final joint = Joint.values[i];
      landmarks[joint] = Landmark(
        joint: joint,
        x: lm.x * result.imageWidth,
        y: lm.y * result.imageHeight,
        z: lm.z * result.imageWidth,
        likelihood: lm.visibility ?? lm.presence ?? 1.0,
      );
    }
    if (_imageLogCount < 3) {
      final xs = landmarks.values.map((e) => e.x);
      final ys = landmarks.values.map((e) => e.y);
      debugPrint(
        'MediaPipe poses=1 image=${result.imageWidth}x${result.imageHeight} '
        'rangeX=${_range(xs)} rangeY=${_range(ys)}',
      );
      _imageLogCount++;
    }
    _frames.add(
      PoseFrame(
        landmarks: landmarks,
        timestamp: DateTime.now(),
        mirrored: mirrored,
        imageWidth: result.imageWidth.toDouble(),
        imageHeight: result.imageHeight.toDouble(),
      ),
    );
  }

  String _range(Iterable<double> values) {
    if (values.isEmpty) return 'empty';
    var min = values.first;
    var max = values.first;
    for (final value in values) {
      if (value < min) min = value;
      if (value > max) max = value;
    }
    return '${min.toStringAsFixed(0)}..${max.toStringAsFixed(0)}';
  }

  Uint8List _cameraToRgba(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final out = Uint8List(width * height * 4);
    if (image.planes.length == 1) {
      final bytes = image.planes.first.bytes;
      final ySize = width * height;
      final uvWidth = width ~/ 2;
      var outIndex = 0;
      for (var y = 0; y < height; y++) {
        final uvRow = (y ~/ 2) * uvWidth;
        for (var x = 0; x < width; x++) {
          final yIndex = y * width + x;
          final uvIndex = ySize + (uvRow + (x ~/ 2)) * 2;
          final yy = bytes[yIndex.clamp(0, bytes.length - 1)];
          final v = (uvIndex < bytes.length ? bytes[uvIndex] : 128) - 128;
          final u = (uvIndex + 1 < bytes.length ? bytes[uvIndex + 1] : 128) - 128;
          out[outIndex++] = (yy + 1.402 * v).round().clamp(0, 255);
          out[outIndex++] = (yy - 0.344136 * u - 0.714136 * v)
              .round()
              .clamp(0, 255);
          out[outIndex++] = (yy + 1.772 * u).round().clamp(0, 255);
          out[outIndex++] = 255;
        }
      }
      return out;
    }

    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];
    var outIndex = 0;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final yy = yPlane.bytes[y * yPlane.bytesPerRow + x];
        final uvRow = y ~/ 2;
        final uIndex =
            uvRow * uPlane.bytesPerRow + (x ~/ 2) * (uPlane.bytesPerPixel ?? 1);
        final vIndex =
            uvRow * vPlane.bytesPerRow + (x ~/ 2) * (vPlane.bytesPerPixel ?? 1);
        final u = (uPlane.bytes[uIndex]) - 128;
        final v = (vPlane.bytes[vIndex]) - 128;
        out[outIndex++] = (yy + 1.402 * v).round().clamp(0, 255);
        out[outIndex++] = (yy - 0.344136 * u - 0.714136 * v)
            .round()
            .clamp(0, 255);
        out[outIndex++] = (yy + 1.772 * u).round().clamp(0, 255);
        out[outIndex++] = 255;
      }
    }
    return out;
  }
}

PoseSource createPoseSource() => MediaPipePoseSource();
