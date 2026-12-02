# 脊线 · 纯本地坐姿监测方案

## 1. 目标与边界

**目标**：用一台手机，在用户工作/学习时通过摄像头识别久坐与不健康坐姿，按用户开关给出温和提醒；识别覆盖正面、侧面和自动判断；所有推理在手机本地完成。

**非目标（首版）**：医疗诊断、脊柱侧弯筛查、多人监控、云端账号、后台常驻偷拍、自动纠正设备控制。

**产品原则**：

- 只做「提醒」，不做「审判」：先肯定，再给一个可以立刻做的小调整。
- 本地优先：不联网也能工作，默认不上传任何画面。
- 可解释：每一条提醒都能说清是哪个角度、哪一段时间的哪一个问题。
- 可退出：提醒、声音、震动、久坐时长都能单独关掉。

## 2. 为什么不是复刻 pose-monitor

| 维度 | pose-monitor 旧方案 | 脊线 |
| --- | --- | --- |
| 姿态模型 | MoveNet Thunder，17 个 COCO 关键点 | MediaPipe Pose Landmarker，33 个关键点，含可见度与 z 值 |
| 分类方式 | 全连接网络，用 876 张图片训练 3 类 | 纯 Dart 几何规则 + EMA 平滑 + 个人基线校准 |
| 视角 | 主要是后置摄像头侧前方；后加前置但主要上半身 | 正面 / 侧面 / 自动，按肩宽与耳朵可见度判断 |
| 反馈 | 连续 30 帧 + 30 帧后语音 | 连续时间 + 严重度 + 冷却 + 触觉/系统提示音；可暂停 |
| 数据 | 不保存 | 本地保存分数、问题时长，可清空 |
| UI | 原生 Android 单页 | Flutter 多页产品化 UI，后续可扩 iOS/Web/桌面 |

几何规则的优势：不需要为每个人重新训练分类器，阈值可以解释，校准后能适配肩宽、驼背基线、桌面高度差异。劣势：需要更多工程化的平滑与状态机，避免抖动误报——方案把这一层单独抽成 `PostureEngine` + `MonitorSessionController`。

## 3. 模型选型

### 当前：MediaPipe Pose Landmarker（0.1.3）

- 使用 `mediapipe_vision` 0.5.0，`PoseLandmarker` 33 点 + world landmarks。
- 模型 `pose_landmarker_lite.task`（Apache-2.0）打包进 APK，启动时不下载模型。
- 单人实时流，CPU 推理；Android 原生运行时要求 **Android 9 / API 28+**。
- 相机帧在 Dart 层从 NV21/YUV420 转 RGBA，再用 `VisionImage.fromPixels` 送入 MediaPipe；原始帧不落盘。
- 代码入口：`lib/features/monitor/pose_source_mediapipe.dart`。

**为什么适合这个产品**：姿态提醒是低频决策（每秒 8–12 帧就够），MediaPipe Pose Landmarker 的 33 点覆盖耳朵、髋、膝、踝，侧面头前伸和正面高低肩都更可靠；Apache-2.0 依赖也比 ML Kit 更适合 F-Droid 方向的发行。

### 备选：LiteRT / TFLite MoveNet

- MoveNet Lightning/Thunder 是 Apache-2.0 模型，可用 `flutter_litert` 直接推理；17 点对髋/膝足够，但没有耳朵，侧面头前伸需要额外处理。
- 适合需要 Android 8 以下兼容或进一步降低包体的版本，需要自建前后处理和坐标映射。

### 不采用

- ML Kit Pose Detection：proprietary SDK，F-Droid 主仓库不允许（0.1.3 已移除）。
- 直接上大模型（RTMPose-L / Heavy）：手机发热和耗电不划算，坐姿提醒不需要。

## 4. 端到端管线

```mermaid
flowchart LR
  A[CameraX / camera] --> B[MediaPipePoseSource<br/>33 landmarks]
  B --> C[PostureEngine<br/>视角 / 指标 / severity]
  C --> D[MonitorSessionController<br/>去抖 / 冷却 / 久坐]
  D --> E[Flutter UI<br/>骨架 / 分数 / 提醒]
  D --> F[(LocalRepository)]
  G[DemoPoseSource] --> C
```

```text
CameraX / camera plugin
        │  (YUV420 / NV21, 480–720p, 8–12 fps)
        ▼
MediaPipePoseSource  ── 原始帧只在内存中
        │  33 landmarks + visibility
        ▼
PoseFrame (纯 Dart，33 Joint)
        │
        ├─ EMA 平滑（每关节 alpha=0.28）
        ├─ 可见度门限（shoulder/hip ≥0.55）
        ▼
PostureEngine
        ├─ 视角判断：肩宽 / 躯干长度 + 耳朵可见度 + 滞回
        ├─ 侧面：头前伸角、躯干前倾角、含胸比例、髋角
        ├─ 正面：头侧倾、肩线倾斜、躯干侧倾、腿部交叉
        └─ severity（0–1）+ score（50–100）
        ▼
MonitorSessionController
        ├─ 连续时间去抖（默认 12s）
        ├─ 提醒冷却（2min）
        ├─ 久坐计时（默认 45min）
        ├─ 暂停 / 起身 / 结束
        └─ 会话记录
        ▼
Flutter UI（实时骨架、评分、提示） + LocalRepository
```

### 4.1 视角判断

`shoulderRatio = 双肩距离 / 肩中点到髋中点距离`

- `shoulderRatio < 0.40`：侧面。
- `shoulderRatio > 0.62`：正面。
- 灰色区间：双耳都可见判正面，否则判侧面。
- 用上一帧视角做 0.50–0.60 的滞回，避免边界抖动。

> 如果髋部不可见，则用肩宽 × 1.25 估计躯干长度；此时视角判断仍可工作，但髋角不可用。

### 4.2 侧面指标

以「耳—肩—髋」为主，不依赖鼻子（口罩/侧脸时鼻子可能不稳）。

| 指标 | 计算 | 提醒阈值（默认，灵敏度 1.0） |
| --- | --- | --- |
| 头前伸角 | 耳相对肩中点的前向偏移与竖直方向夹角，按面朝方向取符号 | >10° 开始计分，>28° 高严重度 |
| 躯干前倾角 | 肩中点相对髋中点的偏移与竖直方向夹角 | >9° 开始，>22° 高 |
| 含胸比例 | 肩中点相对髋中点的前向偏移 / 躯干长度 | >0.06 开始，>0.20 高 |
| 髋角 | 肩—髋—膝三点夹角 | 明显小于 88° 时计入轻度驼背/塌腰 |

> 阈值不是诊断标准。校准后会减去个人自然基线（`CalibrationBaseline`）。

### 4.3 正面指标

| 指标 | 计算 | 提醒阈值（默认） |
| --- | --- | --- |
| 头侧倾 | 双耳连线相对水平线角度 | >3.5° 开始，>12° 高 |
| 高低肩 | 双肩连线相对水平线角度 | >3.5° 开始，>10° 高 |
| 躯干侧倾 | 肩中点相对髋中点的横向偏移与竖直方向夹角 | >4.5° 开始，>14° 高 |
| 腿部交叉 | 脚踝越过对侧髋部中线（下半身可见时） | 命中即 0.8 严重度 |

### 4.4 置信度与误报控制

- 关键点 `likelihood < 0.55` 视为不可用；肩或髋缺失直接返回 `noPose`。
- 每个关节做 EMA 平滑，减少关键点跳动。
- `severity` 是连续值，不是 0/1；`PostureSessionController` 只有连续 12 秒（可配置）都处于 `needsAdjustment` 才提醒。
- 提醒后 2 分钟冷却；用户暂停、离开画面或手动点「休息」会重置异常 streak。
- 久坐计时与姿态提醒独立：即使坐姿很好，45 分钟也会提醒起身。
- 首次使用建议做 5 秒校准：记录自然坐姿下的头前伸、肩线、躯干角度作为基线。

### 4.5 评分

`score = clamp(100 - Σ(问题基础权重 × severity × 灵敏度), 50, 100)`

权重：头前伸 38、含胸 28、躯干前倾 20、头侧倾 16、高低肩 13、腿部交叉 10。这个分数用于趋势，不是医学量表。

## 5. 提醒状态机

```text
监测开始
  │
  ├─ 有姿态且连续正常 ──> 良好
  ├─ 有姿态且异常 ──> 异常累计
  │       ├─ < 12s：不打扰
  │       └─ ≥ 12s：提醒一次 → 2min 冷却
  ├─ 无姿态 ──> 等待人体，不累计异常
  ├─ 连续坐姿 ≥ 45min ──> 久坐提醒（可单独关闭）
  ├─ 用户暂停 ──> 所有计时停止
  └─ 用户点「休息」──> 久坐计时清零，记录一次起身
```

提醒方式按平台能力：触觉（`HapticFeedback`）+ 系统提示音；后续可加本地 TTS。语音不是默认项，避免办公室打扰。

## 6. 隐私与权限

- 只申请 `CAMERA`；不申请网络、存储、位置。
- 原始帧只在内存中使用，姿态源不写磁盘。
- 本地持久化只有设置和 session 聚合数据：开始时间、时长、分数、问题秒数。
- 首屏和设置页明确写「画面不出手机」。
- 未来如果加导出/分享，只导出聚合数据，不带图。

## 7. 工程架构与多端扩展

```text
Flutter UI (features/*)
      │ 依赖
      ▼
AppController (settings / history / today)
      │
MonitorSessionController (状态机 / 计时 / 提醒)
      │
      ├── PostureEngine (纯 Dart, 100% 可单测)
      └── PoseSource (接口)
              ├── MediaPipePoseSource (Android 当前)
              └── DemoPoseSource (Web/CI)
```

- `PostureEngine` 不 import Flutter，也不 import 任何相机/ML 库；可以用标准 Dart 单测覆盖。
- `PoseSource` 只暴露 `Stream<PoseFrame>`、预览 Widget、切换摄像头；换模型只改适配层。
- 多端顺序：Android（当前，MediaPipe）→ iOS（`camera` 有 AVFoundation 实现，MediaPipe iOS 支持）→ Web（MediaPipe/WASM + `mediapipe_vision`）→ 桌面（`mediapipe_vision`）。
- 视觉层使用 Material 3 + 自定义 tokens，不依赖平台专属控件；手机宽度自适应，未来平板用双栏。

### 7.1 0.1.3 迁移与兼容性

- **姿态 SDK**：从 Google ML Kit 切换到 MediaPipe Pose Landmarker；`google_mlkit_pose_detection` 和本地插件副本已删除。
- **Android 版本**：MediaPipe 原生运行时要求 API 28（Android 9）；0.1.3 的 `minSdk=28`。Android 8.x 及更早版本不再支持。
- **默认摄像头**：坐姿监测默认使用**前置摄像头**（`PoseCameraFacing.front`），监测页右上角可切后置。
- **相机帧**：CameraX 的 NV21/YUV420 帧在 Dart 层转 RGBA 后送入 MediaPipe；原始帧不写磁盘。
- **抖动**：`PoseSmoother` 对 33 个关键点做自适应 EMA，骨架和 `PostureEngine` 都使用平滑后的帧；实时分数再做低通。
- **骨架坐标**：MediaPipe 返回归一化坐标，`PoseFrame` 乘以结果宽高；`SkeletonPainter` 按 CameraPreview 的 cover 裁切映射。骨架仍默认关闭，只用于调试。

## 8. 性能目标

| 指标 | 目标 |
| --- | --- |
| 分析帧率 | 8–12 fps（480–720p，按机型自动降级） |
| 单帧推理 | 中端 Android < 40ms（base 模型） |
| 启动 | 冷启动到可监测 < 2s（模型随包） |
| 内存 | 峰值 < 250MB |
| 耗电 | 30 分钟监测 < 8% 电量（目标，实测校准） |
| 包体 | 0.1.3 clean arm64 APK 约 39.4MB（MediaPipe lite + 依赖） |

优化顺序：降低分析分辨率 → 丢帧而不是排队 → 只在有姿态时跑分析 → GPU delegate 可选 → 高负载自动降帧。

## 9. 验证计划

1. **单元测试**：正面/侧面合成关键点覆盖正常、头前伸、高低肩、歪头、侧倾、翘腿；断言视角与 finding。
2. **桌面录屏回放**：用 10 段真实坐姿视频离线跑 `PostureEngine`，统计误报/漏报；阈值按场景分档。
3. **真机矩阵**：至少 3 种屏幕比例、3 个价位（低端/中端/旗舰）、前置/后置、冷启动/热启动。
4. **用户校准**：招募 8–12 名用户，记录自然坐姿 5 秒，检查校准前后误报率。
5. **可解释性检查**：每条提醒都能回放到具体指标；若只出现「综合分低」而无具体 finding，不提醒。

## 10. 路线图

- **M0（本仓库）**：Flutter UI + 纯 Dart 检测 + Android MediaPipe 适配 + 演示数据。
- **M1**：真机调试、相机方向/镜像校准、前台常亮、TTS、通知权限、低端机降级。
- **M2**：iOS 适配；Web 复用 MediaPipe/WASM；平板双栏。
- **M3**：连续 7 天趋势、个人基线、提醒时段学习（只学本地聚合数据）。
- **M4**：可选训练轻量时序模型（输入 33 点序列，输出问题概率），保留规则作为兜底与解释层。

## 11. 许可与归属

- 本项目代码采用 Apache License 2.0；完整文本见根目录 `LICENSE`。
- 当前使用 MediaPipe Pose Landmarker / `mediapipe_vision`（Apache-2.0）；`pose_landmarker_lite.task` 为 Apache-2.0 模型。
- 参考项目 `linyiLYi/pose-monitor` 为 Apache-2.0；本方案仅参考产品思路，不复用其代码或模型。
- 0.1.3 起不内置 MiSans 字体，使用系统无衬线字体，避免额外字体资产许可问题。
