# 脊线 · SpineLine

纯本地、Android 优先的视觉坐姿与久坐提醒 App。Flutter 构建 UI，摄像头画面只在本机推理，不做账号、云端上传和视频留存。

参考了 [linyiLYi/pose-monitor](https://github.com/linyiLYi/pose-monitor) 的产品思路：手机前置/后置摄像头 + 本地姿态模型 + 连续帧去抖 + 语音/触觉提醒。本项目把 17 点 MoveNet + 小分类器的旧方案，换成了 **33 点姿态模型路线 + 纯 Dart 几何分析 + 个性化校准**，并覆盖正面、侧面和自动视角。

## 现在能跑什么

- Flutter UI：Material 3 深色界面，一级导航为「监测 / 趋势 / 设置」，另有本次小结与校准页面。
- Web 预览：`createPoseSource()` 自动切到 `DemoPoseSource`，不调用摄像头，用于看界面和交互。
- Android 0.1.3：`camera` 取帧 + MediaPipe Pose Landmarker（Apache-2.0，模型 `pose_landmarker_lite`）在设备端推理，33 个关键点回传给纯 Dart `PostureEngine`；默认使用**前置摄像头**，也可在监测页切后置。
- MediaPipe 原生运行时要求 **Android 9（API 28）及以上**；这是替换 ML Kit 后当前版本的兼容性边界。
- 0.1.3 不再依赖 Google ML Kit；历史 0.1.2 的 ML Kit / WorkManager 修复记录仅保留在 git 历史中。
- 坐姿提醒状态机：连续异常去抖、提醒冷却、暂停/继续、久坐计时、本次记录。
- 骨架与分数平滑：`PoseSmoother` 自适应 EMA 抑制关键点抖动，实时分数再做低通，画面数字不会在阈值附近乱跳；MediaPipe 的归一化关键点按输入图像尺寸换算，骨架按 CameraPreview 的 cover 裁切对齐。
- 骨架叠加默认关闭；需要调试时在「设置 → 检测 → 显示骨架」打开。不同机型的前置镜像链路可能不同，默认不展示以免误导。
- 本地持久化：`shared_preferences` 保存设置和每次监测的分数/问题时长。

> 这是产品级原型，不是医疗器械。阈值和提醒策略应在真实用户、真实工位和不同机型上做一轮校准后再上线。

## 界面预览

Material 3 深色、监测优先的界面：

| 监测 | 趋势 | 设置 |
| --- | --- | --- |
| ![监测](docs/screens/04-monitor.png) | ![趋势](docs/screens/02-trends.png) | ![设置](docs/screens/03-settings.png) |

| 本次小结 | 校准 |
| --- | --- |
| ![本次小结](docs/screens/05-summary.png) | ![校准](docs/screens/06-calibration.png) |

## 快速运行

本机 Flutter 位于 `C:\Users\ABE9\.workbuddy\binaries\flutter`（当前 PATH 里的 `flutter` 已指向它）。

```powershell
cd F:\deepseek\evo\spine_line
flutter pub get
flutter analyze
flutter test

# 看 UI（Web Demo，无摄像头）
flutter run -d chrome

# 真机（Android，需要 Android SDK / Java 17+）
flutter run -d <device-id>
```

Android 构建说明：Flutter 3.47 模板使用 AGP 9.1 / Gradle 9.3.1，需要 JDK 17 或更高；本机已把 JDK 17 放在 `F:\deepseek\evo\tools\jdk17`。`permission_handler_android` 暂时 pin 到 13.0.1（compileSdk 35），避免 14.x 的 compileSdk 37 预览平台问题。

如果只想看设计预览，项目根目录的 `build\web` 里已经有一份构建；也可以在开发服务器启动后用浏览器打开：

- `http://127.0.0.1:5173/`：正常入口
- `http://127.0.0.1:5173/preview.html?screen=trends`：手机宽度 iframe 预览
- `...preview.html?screen=monitor` / `settings` / `summary`：快速看各屏

## 安装包

已构建的 Android release（**release keystore 签名**，可直接侧载测试）：

- **GitHub Release**：<https://github.com/ABE9-mix/spine-line/releases/tag/v0.1.3>
- `dist/SpineLine-0.1.3-arm64.apk`（39.4MB，Android 9+；源文件在 `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`）
- `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk`（32.4MB，较老设备）
- `build/app/outputs/flutter-apk/app-x86_64-release.apk`（44.3MB，模拟器）

安装前请确认手机允许安装未知来源应用；签名已从 debug key 换成独立 release keystore，**从旧 debug 签名版本升级必须先卸载旧版**，否则 Android 会报 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`。首次打开需要授予相机权限。当前 release 包只声明 `CAMERA` 和 `WAKE_LOCK` 权限，没有网络、存储、录音权限。默认使用**前置摄像头**，监测页右上角可切换后置。

签名密钥位于本机 `android/keystore/spine-line-release.jks`，密码配置在 `android/key.properties`，两者都被 `.gitignore` 排除，不会提交到仓库；克隆仓库后按 `android/key.properties.example` 配置自己的 keystore。缺少配置时 release 会回退到 debug key，仅供本地调试，不要用于发布。

## F-Droid 状态

0.1.3 已移除 Google ML Kit，改用 Apache-2.0 的 MediaPipe Pose Landmarker；项目使用 Apache-2.0 `LICENSE`，不再内置 MiSans 字体，并提供了 `fastlane/metadata/android/zh-CN` 元数据。MediaPipe 原生运行时要求 Android 9（API 28+），且 native runtime 仍需要在 F-Droid 构建配方中做一次可重复构建验证。

0.1.3 迁移记录：

- 从 Google ML Kit Pose Detection 切换到 **MediaPipe Pose Landmarker**（`mediapipe_vision` 0.5.0，Apache-2.0），移除 `google_mlkit_pose_detection` 与本地插件副本。
- MediaPipe 原生运行时要求 **Android 9 / API 28+**；0.1.2 的 ML Kit/WorkManager 历史兼容修复不再适用。
- 内置 `pose_landmarker_lite.task`（Apache-2.0），启动时不下载模型。
- 骨架叠加默认关闭；需要调试时在「设置 → 检测 → 显示骨架」打开。
- 提醒开关使用 `ListenableBuilder` 监听 `AppController`，切换后立即刷新并持久化。

## 目录结构

```text
lib/
  core/
    theme/              # M3 ColorScheme、type scale、组件主题
    widgets/            # 骨架绘制等
  domain/
    posture_models.dart # 33 关节、评估结果、设置、会话记录
    posture_engine.dart # 纯 Dart 坐姿分析（正面/侧面/自动）
  data/
    local_repository.dart
    demo_data.dart
  state/
    app_controller.dart # 设置、历史、今日统计
  features/
    trends/             # 趋势
    monitor/            # 实时监测 + MediaPipe 姿态源适配
    summary/            # 本次小结
    settings/           # 设置
    calibration/        # 校准
    shell/              # 底部导航
  main.dart
assets/mediapipe/       # pose_landmarker_lite.task + manifest
docs/
  SOLUTION.md           # 方案、模型、检测规则、路线图
  DESIGN.md             # UI 设计系统与页面说明
```

## 关键依赖

| 依赖 | 作用 |
| --- | --- |
| `camera` | CameraX / AVFoundation 预览与图像流 |
| `mediapipe_vision` | 设备端 33 点姿态检测（MediaPipe Pose Landmarker，Apache-2.0） |
| `permission_handler` | 相机权限 |
| `shared_preferences` | 本地设置与记录 |
| `wakelock_plus` | 监测期间保持屏幕常亮 |

## 隐私边界

- 无网络权限也能运行核心功能。
- 原始帧只在内存中转换为 RGBA 后送入 MediaPipe，不写文件、不上传。
- 只持久化分数、时长、问题类型和秒数，不保存画面。
- 摄像头权限被拒绝时，App 仍可查看历史与设置。

## 已知限制

- Android 真机监测需要 App 在前台；Android 对后台摄像头有系统级限制，首版不做后台偷拍式监测。
- 当前 0.1.3 的 MediaPipe 原生运行时要求 Android 9（API 28）；Android 8.x 及更早版本不再支持。低端设备建议使用 `pose_landmarker_lite` 并降低分析帧率（性能优化路线见 `docs/PERFORMANCE.md`）。
- 侧面视角下，若只拍到上半身，髋角与腿部交叉不可用，App 会自动降级为头前伸/躯干角度。
- 目前为规则 + 校准方案，阈值未做临床验证；建议在真实用户上收集匿名关键点统计后再训练轻量时序模型。
- 校准页当前是 M3 说明页，按钮显示「校准接口准备中」，因为 `CalibrationBaseline` 还没有接入 UI 采集流程；接上基线后即可启用真实校准。
- 背景活动、旁人入镜可能影响单人体姿态；后续可加多人体筛选和画面质量提示。
- 见 `docs/SOLUTION.md` 的「验证计划」与「路线图」。
