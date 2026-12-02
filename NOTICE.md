# NOTICE

## 项目许可证

本项目源码采用 **Apache License 2.0** 发布，完整文本见仓库根目录 `LICENSE`。

## 字体

0.1.3 起不再内置 MiSans 字体，使用 Android / 系统自带的 Noto Sans CJK 等无衬线字体；不随 APK 分发额外字体文件。

## 图标

Material Icons 由 Google 提供，遵循 Apache License 2.0。

## 参考项目

产品思路参考了 [linyiLYi/pose-monitor](https://github.com/linyiLYi/pose-monitor)（Apache-2.0）。本项目未复制其代码、训练数据或模型权重；仅参考「手机本地姿态识别 + 连续帧去抖 + 语音提醒」的产品方向。

## 模型与 SDK

- Android 0.1.3 使用 **MediaPipe Pose Landmarker**（Flutter 包 `mediapipe_vision` 0.5.0，Apache-2.0）。
- `pose_landmarker_lite.task` 模型为 Google MediaPipe 官方模型，Apache-2.0。
- MediaPipe 原生运行时来自 Google MediaPipe（Apache-2.0）；其上游 NOTICE 说明 Tasks API 可能上报匿名的性能/使用指标，不上传图像、音频或文本输入。本项目 Android Manifest 移除了 `INTERNET` 权限，运行时没有网络上传路径。
- 0.1.2 及更早版本曾使用 Google ML Kit Pose Detection；相关代码和依赖已在 0.1.3 移除。
