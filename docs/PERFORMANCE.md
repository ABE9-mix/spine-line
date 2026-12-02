# PERFORMANCE — 老旧 Android 性能审计与优化路线

审计日期：2026-12-02  
审计对象：`spine_line` 0.1.3 候选版本（MediaPipe Pose Landmarker）  
结论：**当前代码能构建，但不建议在 4GB 内存的 Android 9/10/11 低端机上以 720×480、相机原始帧率长时间运行。** 先做 P0 的输入降档、帧率门控、真正暂停和 UI 重建隔离，再考虑是否保留 MediaPipe 作为高端方案。

## 1. 主要热点

### 1.1 每帧输入管线

`lib/features/monitor/pose_source_mediapipe.dart` 使用 `ResolutionPreset.medium` + `ImageFormatGroup.nv21`：

- CameraX 的 NV21 路径会产生多次拷贝；
- `_cameraToRgba` 在 **UI isolate** 逐像素转换，720×480 输出约 1.32 MiB RGBA；
- `VisionImage.fromPixels` 内部再复制一份；
- SendPort 到 MediaPipe worker isolate 再复制；
- MediaPipe native 侧还会打包/复制。

按 720×480 估算：4 份 RGBA + 2 份 NV21 ≈ **6.57MB/帧**；30fps 约 **197MB/s** 内存分配/拷贝；15fps 约 **98.5MB/s**；10fps 约 **65.7MB/s**。480×320 同样口径约 **2.92MB/帧**，10fps 约 **29.2MB/s**，相对 720×480@30 降低约 **85%**。

### 1.2 帧率与队列

- `_onImage` 的 `_processing` 只覆盖“转换 + `detectAsync` 调用”，而 `detectAsync` 是同步返回；它不限制推理并发。
- MediaPipe `LiveStream` 会“一帧在跑、一帧排队、新帧替换排队帧”，但被替换的帧已经付过完整预处理成本。
- 当前没有读取 `PoseLandmarker.droppedFrames`，丢帧不可见。
- 已在 0.1.3 候选代码加入 **100ms 分析门控（最多 10 次/秒）**，被门控的帧不进入 RGBA 转换。

### 1.3 长时监测耗电/发热

按影响排序：

1. **Wakelock + 屏幕常亮**：`monitor_page.dart` 在监测启动后开启，只在页面 `dispose()` 关闭；暂停、结束、切到趋势/设置都不关闭。
2. **相机预览 + ImageAnalysis 双流**：持续 720×480 预览和图像流。
3. **整页 `ListenableBuilder`**：每个推理结果触发整个监测 Stack 重建；`_tick()` 每秒再通知一次。
4. **`SkeletonPainter`**：默认 `showSkeleton=false`，不是默认热点；开启后每帧画 12 根核心骨、7 个关节和 `RadialGradient` 光晕。
5. **`AppShell` 的 `IndexedStack`**：切到趋势/设置后 `MonitorView` 的相机、推理、计时和 Wakelock 继续。
6. **生命周期**：`inactive` 只 `togglePause()`，但 pause 只改布尔值，不停止 camera stream；回前台也不自动恢复。
7. **无前台服务**：当前只能在 App 前台、屏幕常亮时监测；锁屏/后台监测需要 `foregroundServiceType="camera"` 的服务和通知，属于另一个产品模式。

### 1.4 内存

主要不是长期泄漏，而是高频大块短命对象：720×480 每帧 1.32MiB RGBA × 多份；MediaPipe LiveStream 的“一帧在跑 + 一帧排队”最多再压约 2.6MiB。`PoseSmoother` / `PostureEngine` 的 33 点对象量很小，不是主热点。

### 1.5 领域层

- `PoseSmoother`、`PostureEngine._get()`、分数低通是三层平滑，CPU 小但增加姿态变化延迟。
- `PoseSmoother.motionScale=28.0` 是像素单位；降低分析分辨率后，同样的动作产生更小像素位移，alpha 更低、响应更慢。应改为随 `imageWidth/imageHeight` 缩放或归一化坐标。

## 2. 方案对比

| 维度 | MediaPipe Pose Landmarker Lite（当前） | LiteRT MoveNet Lightning | 裸 TFLite |
|---|---|---|---|
| 关键点 | 33 + world landmarks | 17 COCO（含耳朵、肩、髋、膝、踝） | 17 或自定义 |
| 输入 | detector 224×224 + landmarker 256×256 | 192×192 | 192×192 或自定义 |
| 模型体积 | 5.77MB | FP16 4.8MB / INT8 2.9MB | 同 MoveNet |
| Android 运行时 | `libmediapipe_tasks_vision.so` 约 15.5MB arm64 / 11MB arm32 | `flutter_litert` native libs，通常更小 | 最小 |
| minSdk | **28** | `flutter_litert` 4.x：24 | 19/21+（按 AAR） |
| Android 加速 | 当前 MediaPipe Pose **CPU only** | CPU XNNPACK 稳；GPU 老驱动有风险 | CPU/GPU/NNAPI 可配 |
| 跟踪/平滑 | 内置 | 需自建 | 需自建 |
| 4GB 低端适配 | 偏差，需要 480p/10fps 和减少拷贝 | 较好，低端候选 | 理论最轻，工程成本最高 |
| 工程成本 | 低（已接好） | 中 | 高 |

### minSdk 28 的代价

- Android 9/10/11 目标设备全部覆盖（API 28 = Android 9）；
- **Android 8.1 及以下被排除**，无法通过 `tools:overrideLibrary` 绕过 native runtime 的 API 依赖；
- 32-bit 4GB 设备的 native 内存压力更大，且当前 MediaPipe 在 Android 上没有 GPU 路径可卸载 CPU 负载。

## 3. 建议运行档位

| 模式 | 相机分析输出 | 分析 maxDim | 分析帧率 | 模型 | 骨架 | 触发 |
|---|---|---:|---:|---|---|---|
| 省电 | 360×240 | 360 | 6fps | MediaPipe lite 或 MoveNet INT8 | 强制关闭 | 省电模式、电量 <20%、电池温度 ≥38°C |
| 低端默认 | 480×320 | 480 | 10fps | MediaPipe lite / MoveNet INT8 | 关闭 | 4GB RAM、Android 9/10/11 |
| 标准 | 640×480 | 640 | 12–15fps | MediaPipe lite | 可选 | 中端机 |
| 高质量 | 720×480 | 720 | 15fps | MediaPipe lite | 可开 | 高端机/调试 |

## 4. 优化路线

### P0：立即止血

1. **分析帧率门控**：在 `_cameraToRgba` 之前按 6/10/12fps 丢弃帧；候选代码已加 10fps 门控。
2. **`VisionImage.deferred`**：只有 MediaPipe 真正开始该帧时才执行 NV21→RGBA；被 queue 替换的帧不再转换。
3. **真正暂停**：给 `PoseSource` 增加 `pause()/resume()`；暂停时停止 image stream、停止推理、关闭 Wakelock；结束/进入 summary 也关闭 Wakelock。
4. **离屏暂停**：`AppShell` 给 `MonitorView` 传 `active`；切到趋势/设置时停止相机流；避免 `screen=trends/settings` 启动仍开摄像头。
5. **UI 重建隔离**：`_onFrame` 的 `notifyListeners()` 限到 8–10Hz；`CameraPreview`、渐变、顶栏、控制栏移到 `ListenableBuilder` 外；骨架外包 `RepaintBoundary`，关闭时不创建 painter。
6. **基线埋点**：记录相机回调 FPS、提交 FPS、结果 FPS、`droppedFrames`、`_cameraToRgba` 耗时、推理耗时、PSS、电池温度。

### P1：结构性优化

1. 把 NV21→RGBA 移到 `Isolate.run` 或小型 native 插件（libyuv/GL），避免 UI isolate 逐像素转换。
2. 尝试 `ImageFormatGroup.yuv420` 三平面直传，绕开 NV21 的 Java 拷贝；必须 A/B 实测。
3. 自适应分析频率：noPose 3–5fps，有人 10–12fps，姿态稳定 5–6fps。
4. 低电量/热控：`PowerManager.isPowerSaveMode`、电量 <20%、温度 ≥38°C 时降 `maxDim=360`、6fps、关骨架、降预览分辨率。
5. 骨架绘制缓存 Paint/Path/Gradient，骨架刷新限到 8–10fps。
6. `PoseSmoother.motionScale` 按分辨率缩放；评估去掉一层 EMA。

### P2：架构和产品级

1. **低端机 MoveNet Lightning INT8 flavor**：192×192、17 点、2.9MB，`flutter_litert` 4.x 可把 minSdk 降到 24；需要补 17→Joint 映射、跟踪/裁剪、z=0 的 2D 髋角、自建平滑。
2. 高端保留 MediaPipe 33 点；`PoseSource` 接口已隔离，适合双 flavor。
3. native CameraX + MediaPipe/TFLite 一体管线，消除 UI isolate 转换和跨 isolate 拷贝。
4. 锁屏/后台监测独立设计：`foregroundServiceType="camera"` + 常驻通知；默认关闭。
5. 包体卫生：clean build 后复核是否仍有 MiSans 残留；0.1.3 已移除字体，构建后检查 APK 内 `assets/fonts`。

## 5. 验收指标

以下为建议门槛，需在目标机实测校准，不是实测值。

| 指标 | 条件 | 建议门槛 |
|---|---|---|
| 分析 FPS | 480×320，目标 10fps，连续 10 分钟 | 中位 ≥10fps；p95 帧间隔 ≤125ms |
| 丢帧率 | 同上 | `droppedFrames / submitted ≤10%` |
| UI 流畅度 | 监测页骨架关/开 | p95 build+raster ≤16.7ms；骨架开 ≤22ms |
| CPU | 8 核低端机，50% 亮度，10 分钟 | App 总 CPU ≤30%；UI isolate ≤10% |
| 内存 | 连续 60 分钟 | 稳态 PSS ≤250MB；峰值 ≤300MB；1h 增长 ≤20MB |
| 电池温度 | 25°C 环境，50% 亮度，60 分钟 | ≤40°C；温升 ≤8°C |
| 耗电/小时 | 4000mAh 级，50% 亮度 | 标准 ≤16%/h；省电 ≤10%/h |
| 启动 | 冷启动到可监测 | ≤2s；首次姿态 ≤3s |
| 稳定性 | 2 小时/20 次切 tab/10 次前后台 | 无 crash/ANR/OOM |

测试矩阵：

1. Android 9、4GB RAM、32-bit 低端机；
2. Android 10/11、4GB RAM、64-bit 低端机；
3. 中端基线机（用于判断低端优化是否牺牲体验）。

命令参考：

```bash
adb shell dumpsys batterystats --reset
adb shell dumpsys batterystats --charged com.spineline.spine_line
adb shell dumpsys meminfo com.spineline.spine_line
adb shell dumpsys cpuinfo
adb shell dumpsys thermalservice
adb shell dumpsys battery
adb shell dumpsys gfxinfo com.spineline.spine_line framestats
```

## 6. 最终判断

`PostureEngine` 和 `PoseSmoother` 不是性能瓶颈。优先修 `pose_source_mediapipe.dart` 的输入链、`monitor_page.dart` 的暂停/常亮/重建，以及 `app_shell.dart` 的离屏继续运行。完成 P0 后，再决定是否为 4GB 低端机单独做 MoveNet INT8/TFLite flavor；不要把一个 APK 同时降到 API 21 还保留 MediaPipe。
