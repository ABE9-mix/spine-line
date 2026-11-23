# NOTICE

## 字体

本应用内置 **MiSans Regular** 字体。MiSans 由小米科技有限责任公司发布，遵循《MiSans 字体知识产权许可协议》，允许在 App 等作品中使用；本项目在「设置 → 关于」和本文件中注明使用了 MiSans 字体。

## 图标

Material Icons 由 Google 提供，遵循 Apache License 2.0。

## 参考项目

产品思路参考了 [linyiLYi/pose-monitor](https://github.com/linyiLYi/pose-monitor)（Apache-2.0）。本项目未复制其代码、训练数据或模型权重；仅参考「手机本地姿态识别 + 连续帧去抖 + 语音提醒」的产品方向。

## 模型与 SDK

- Android 首版使用 Google ML Kit Pose Detection（通过 `google_mlkit_pose_detection` Flutter 封装）。
- 后续可切换 MediaPipe Pose Landmarker、RTMPose LiteRT 等方案；各自遵循上游许可。
- 所有模型推理在设备本地完成。
