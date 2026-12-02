import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/posture_models.dart';
import 'pose_source.dart';

/// Android / iOS 的本地姿态源。
/// CameraX 负责取帧，ML Kit Pose Detection 在设备端推理；
/// 画面帧不写入磁盘，也不发往网络。
class MlKitPoseSource implements PoseSource {
  final _frames = StreamController<PoseFrame>.broadcast();
  CameraController? _controller;
  PoseDetector? _detector;
  List<CameraDescription> _cameras = const [];
  PoseCameraFacing _facing = PoseCameraFacing.back;
  bool _processing = false;
  bool _ready = false;
  int _imageLogCount = 0;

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
    _detector ??= PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.base,
      ),
    );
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
      // CameraX 会直接把分析帧整理成单平面 NV21，ML Kit 对此兼容性最好。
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
    await _detector?.close();
    _detector = null;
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
    // 用 cover 填满卡片，保持比例不拉伸；前置默认镜像，符合照镜子的直觉。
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
    _processing = true;
    final detector = _detector;
    final controller = _controller;
    if (detector == null || controller == null) {
      _processing = false;
      return;
    }
    try {
      if (_imageLogCount < 3) {
        debugPrint(
          'MlKit frame: ${image.width}x${image.height} '
          'format=${image.format.group} planes=${image.planes.length} '
          'rotation=${controller.description.sensorOrientation}',
        );
        _imageLogCount++;
      }
      final input = _toInputImage(image, controller.description);
      final poses = await detector.processImage(input);
      if (_imageLogCount <= 3) {
        final xs = poses.isEmpty
            ? const <double>[]
            : poses.first.landmarks.values.map((e) => e.x).toList();
        final ys = poses.isEmpty
            ? const <double>[]
            : poses.first.landmarks.values.map((e) => e.y).toList();
        debugPrint(
          'MlKit poses=${poses.length} rangeX=${_range(xs)} rangeY=${_range(ys)} '
          'image=${image.width}x${image.height} '
          'preview=${_controller?.value.previewSize}',
        );
      }
      if (poses.isEmpty) {
        _frames.add(PoseFrame(landmarks: const {}, timestamp: DateTime.now()));
      } else {
        final pose = poses.first;
        final landmarks = <Joint, Landmark>{};
        for (final lm in pose.landmarks.values) {
          final joint = _jointFrom(lm.type);
          if (joint == null) continue;
          landmarks[joint] = Landmark(
            joint: joint,
            x: lm.x,
            y: lm.y,
            z: lm.z,
            likelihood: lm.likelihood,
          );
        }
        final rotation = _rotationFor(controller.description);
        final rotated =
            rotation == InputImageRotation.rotation90deg ||
            rotation == InputImageRotation.rotation270deg;
        // ML Kit 内部已经按 rotation 把图旋转到竖直方向，输出的
        // position3D 也在旋转后的像素空间里；骨架用这个尺寸即可。
        _frames.add(
          PoseFrame(
            landmarks: landmarks,
            timestamp: DateTime.now(),
            mirrored: mirrored,
            imageWidth: rotated
                ? image.height.toDouble()
                : image.width.toDouble(),
            imageHeight: rotated
                ? image.width.toDouble()
                : image.height.toDouble(),
            rotationDegrees: 0,
          ),
        );
      }
    } catch (error) {
      debugPrint('MlKit pose error: $error');
      _frames.add(PoseFrame(landmarks: const {}, timestamp: DateTime.now()));
    } finally {
      _processing = false;
    }
  }

  String _range(List<double> values) {
    if (values.isEmpty) return 'empty';
    var min = values.first;
    var max = values.first;
    for (final value in values) {
      if (value < min) min = value;
      if (value > max) max = value;
    }
    return '${min.toStringAsFixed(0)}..${max.toStringAsFixed(0)}';
  }

  InputImage _toInputImage(CameraImage image, CameraDescription description) {
    final rotation = _rotationFor(description);
    // camera_android_camerax 在 nv21 模式下仍会把 group 标成 yuv420，
    // 但 planes 已经合并成一个 NV21 平面；此时不能再做 YUV 转换。
    if ((image.format.group == ImageFormatGroup.nv21 ||
            image.format.group == ImageFormatGroup.yuv420) &&
        image.planes.length == 1) {
      final raw = image.planes.first.bytes;
      final expected = image.width * image.height * 3 ~/ 2;
      // 某些 CameraX 版本会给 NV21 平面加行对齐 padding；InputImage.fromByteArray
      // 对长度敏感，先裁成标准 NV21 长度。
      final bytes = raw.length == expected
          ? Uint8List.fromList(raw)
          : (raw.length > expected
                ? Uint8List.fromList(raw.sublist(0, expected))
                : (Uint8List(expected)..setRange(0, raw.length, raw)));
      if (_imageLogCount <= 3) {
        debugPrint(
          'MlKit input: bytes=${raw.length} -> ${bytes.length} '
          'expected=$expected stride=${image.planes.first.bytesPerRow}',
        );
      }
      return InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
    }
    if (image.format.group == ImageFormatGroup.bgra8888 &&
        image.planes.length == 1) {
      return InputImage.fromBytes(
        bytes: image.planes.first.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.bgra8888,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
    }
    return InputImage.fromBytes(
      bytes: _yuv420ToNv21(image),
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: InputImageFormat.nv21,
        bytesPerRow: image.width,
      ),
    );
  }

  Uint8List _yuv420ToNv21(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];
    final out = Uint8List(width * height * 3 ~/ 2);

    var dst = 0;
    for (var row = 0; row < height; row++) {
      final start = row * yPlane.bytesPerRow;
      out.setRange(dst, dst + width, yPlane.bytes, start);
      dst += width;
    }

    final uvHeight = height ~/ 2;
    final uvWidth = width ~/ 2;
    var uvDst = width * height;
    for (var row = 0; row < uvHeight; row++) {
      for (var col = 0; col < uvWidth; col++) {
        final vIndex =
            row * vPlane.bytesPerRow + col * (vPlane.bytesPerPixel ?? 1);
        final uIndex =
            row * uPlane.bytesPerRow + col * (uPlane.bytesPerPixel ?? 1);
        out[uvDst++] = vPlane.bytes[vIndex];
        out[uvDst++] = uPlane.bytes[uIndex];
      }
    }
    return out;
  }

  InputImageRotation _rotationFor(CameraDescription description) {
    switch (description.sensorOrientation % 360) {
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  Joint? _jointFrom(PoseLandmarkType type) {
    try {
      return Joint.values.byName(type.name);
    } catch (_) {
      return null;
    }
  }
}

PoseSource createPoseSource() => MlKitPoseSource();
