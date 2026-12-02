import 'dart:math' as math;

/// 与 MediaPipe Pose 拓扑一致的 33 个人体关键点。
/// 不依赖具体推理框架，后续换模型只改适配层。
enum Joint {
  nose,
  leftEyeInner,
  leftEye,
  leftEyeOuter,
  rightEyeInner,
  rightEye,
  rightEyeOuter,
  leftEar,
  rightEar,
  leftMouth,
  rightMouth,
  leftShoulder,
  rightShoulder,
  leftElbow,
  rightElbow,
  leftWrist,
  rightWrist,
  leftPinky,
  rightPinky,
  leftIndex,
  rightIndex,
  leftThumb,
  rightThumb,
  leftHip,
  rightHip,
  leftKnee,
  rightKnee,
  leftAnkle,
  rightAnkle,
  leftHeel,
  rightHeel,
  leftFootIndex,
  rightFootIndex,
}

class Point3 {
  const Point3(this.x, this.y, [this.z = 0]);
  final double x;
  final double y;
  final double z;

  Point3 operator -(Point3 other) =>
      Point3(x - other.x, y - other.y, z - other.z);
  Point3 operator +(Point3 other) =>
      Point3(x + other.x, y + other.y, z + other.z);
  Point3 operator *(double factor) =>
      Point3(x * factor, y * factor, z * factor);

  double get length => math.sqrt(x * x + y * y + z * z);

  Point3 normalized() {
    final l = length;
    return l == 0 ? const Point3(0, 0, 0) : this * (1 / l);
  }

  static double distance(Point3 a, Point3 b) => (a - b).length;
  static Point3 midpoint(Point3 a, Point3 b) => (a + b) * 0.5;
}

class Landmark {
  const Landmark({
    required this.joint,
    required this.x,
    required this.y,
    required this.z,
    required this.likelihood,
  });

  final Joint joint;
  final double x;
  final double y;
  final double z;
  final double likelihood;
}

class PoseFrame {
  const PoseFrame({
    required this.landmarks,
    required this.timestamp,
    this.mirrored = false,
    this.imageWidth = 1,
    this.imageHeight = 1,
    this.rotationDegrees = 0,
  });

  final Map<Joint, Landmark> landmarks;
  final DateTime timestamp;
  final bool mirrored;

  /// 姿态模型返回的归一化坐标换算出图像像素坐标；绘制骨架时用这个尺寸归一化。
  final double imageWidth;
  final double imageHeight;
  final int rotationDegrees;

  Landmark? operator [](Joint joint) => landmarks[joint];

  static const empty = <Joint, Landmark>{};
}

enum PostureView { auto, front, side, unknown }

extension PostureViewText on PostureView {
  String get label => switch (this) {
    PostureView.auto => '自动',
    PostureView.front => '正面',
    PostureView.side => '侧面',
    PostureView.unknown => '未识别',
  };

  String get fullLabel => switch (this) {
    PostureView.auto => '自动判断',
    PostureView.front => '正面视角',
    PostureView.side => '侧面视角',
    PostureView.unknown => '调整机位',
  };
}

enum IssueKind {
  forwardHead,
  slouch,
  headTilt,
  shoulderTilt,
  trunkLean,
  crossLeg,
  sedentary,
  none,
}

extension IssueKindText on IssueKind {
  String get label => switch (this) {
    IssueKind.forwardHead => '头前伸',
    IssueKind.slouch => '含胸驼背',
    IssueKind.headTilt => '头部侧倾',
    IssueKind.shoulderTilt => '高低肩',
    IssueKind.trunkLean => '身体侧倾',
    IssueKind.crossLeg => '腿部交叉',
    IssueKind.sedentary => '久坐',
    IssueKind.none => '状态良好',
  };

  String get shortLabel => switch (this) {
    IssueKind.forwardHead => '头前伸',
    IssueKind.slouch => '驼背',
    IssueKind.headTilt => '歪头',
    IssueKind.shoulderTilt => '高低肩',
    IssueKind.trunkLean => '侧倾',
    IssueKind.crossLeg => '翘腿',
    IssueKind.sedentary => '久坐',
    IssueKind.none => '良好',
  };

  String get advice => switch (this) {
    IssueKind.forwardHead => '下巴微收，后脑勺向上延伸，让耳朵回到肩膀正上方。',
    IssueKind.slouch => '把胸骨轻轻抬起，肩胛骨向后下方放松，别用腰硬撑。',
    IssueKind.headTilt => '让双眼保持水平，头部回到脊柱中线。',
    IssueKind.shoulderTilt => '放松较高一侧的肩膀，检查手臂是否长时间撑着桌面。',
    IssueKind.trunkLean => '把重心移回坐骨，双脚均匀踩地。',
    IssueKind.crossLeg => '双脚平放地面，膝盖朝前，给骨盆一个中立的位置。',
    IssueKind.sedentary => '站起来走两分钟，接杯水，让髋部和眼睛都休息一下。',
    IssueKind.none => '保持现在的状态，记得每隔一段时间起身活动。',
  };
}

class PostureFinding {
  const PostureFinding({
    required this.kind,
    required this.severity,
    required this.valueText,
    this.isPrimary = false,
  });

  final IssueKind kind;
  final double severity; // 0..1
  final String valueText;
  final bool isPrimary;
}

class PostureMetrics {
  const PostureMetrics({
    this.headForwardDeg,
    this.trunkLeanDeg,
    this.headTiltDeg,
    this.shoulderTiltDeg,
    this.hipAngleDeg,
    this.legsVisible = false,
    this.confidence = 0,
  });

  final double? headForwardDeg;
  final double? trunkLeanDeg;
  final double? headTiltDeg;
  final double? shoulderTiltDeg;
  final double? hipAngleDeg;
  final bool legsVisible;
  final double confidence;
}

class PostureAssessment {
  const PostureAssessment({
    required this.score,
    required this.view,
    required this.metrics,
    required this.findings,
    required this.message,
    required this.hasPose,
    this.primary,
  });

  final int score;
  final PostureView view;
  final PostureMetrics metrics;
  final List<PostureFinding> findings;
  final String message;
  final bool hasPose;
  final PostureFinding? primary;

  bool get isGood => score >= 82;
  bool get needsAdjustment => primary != null && primary!.severity > 0.45;

  static const noPose = PostureAssessment(
    score: 0,
    view: PostureView.unknown,
    metrics: PostureMetrics(),
    findings: [],
    message: '请让上半身进入画面',
    hasPose: false,
  );
}

class CalibrationBaseline {
  const CalibrationBaseline({
    this.headForwardDeg = 0,
    this.headTiltDeg = 0,
    this.shoulderTiltDeg = 0,
    this.trunkLeanDeg = 0,
  });

  final double headForwardDeg;
  final double headTiltDeg;
  final double shoulderTiltDeg;
  final double trunkLeanDeg;
}

class SessionRecord {
  const SessionRecord({
    required this.id,
    required this.startedAt,
    required this.duration,
    required this.score,
    required this.breaks,
    required this.issueSeconds,
    this.view = PostureView.side,
  });

  final String id;
  final DateTime startedAt;
  final Duration duration;
  final int score;
  final int breaks;
  final Map<IssueKind, int> issueSeconds;
  final PostureView view;

  Map<String, int> get issueSecondsByName => {
    for (final entry in issueSeconds.entries) entry.key.label: entry.value,
  };

  SessionRecord copyWith({
    String? id,
    DateTime? startedAt,
    Duration? duration,
    int? score,
    int? breaks,
    Map<IssueKind, int>? issueSeconds,
    PostureView? view,
  }) {
    return SessionRecord(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      duration: duration ?? this.duration,
      score: score ?? this.score,
      breaks: breaks ?? this.breaks,
      issueSeconds: issueSeconds ?? this.issueSeconds,
      view: view ?? this.view,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.postureAlerts = true,
    this.sedentaryAlerts = true,
    this.sound = true,
    this.haptics = true,
    this.sensitivity = 1.0,
    this.viewPreference = PostureView.auto,
    this.sitReminderMinutes = 45,
    this.postureDelaySeconds = 12,
    this.dailyGoalMinutes = 240,
    this.didOnboard = false,
    this.showSkeleton = false,
  });

  final bool postureAlerts;
  final bool sedentaryAlerts;
  final bool sound;
  final bool haptics;
  final double sensitivity;
  final PostureView viewPreference;
  final int sitReminderMinutes;
  final int postureDelaySeconds;
  final int dailyGoalMinutes;
  final bool didOnboard;

  /// 调试用骨架叠加。不同机型的镜像映射可能不同，默认关闭。
  final bool showSkeleton;

  AppSettings copyWith({
    bool? postureAlerts,
    bool? sedentaryAlerts,
    bool? sound,
    bool? haptics,
    double? sensitivity,
    PostureView? viewPreference,
    int? sitReminderMinutes,
    int? postureDelaySeconds,
    int? dailyGoalMinutes,
    bool? didOnboard,
    bool? showSkeleton,
  }) {
    return AppSettings(
      postureAlerts: postureAlerts ?? this.postureAlerts,
      sedentaryAlerts: sedentaryAlerts ?? this.sedentaryAlerts,
      sound: sound ?? this.sound,
      haptics: haptics ?? this.haptics,
      sensitivity: sensitivity ?? this.sensitivity,
      viewPreference: viewPreference ?? this.viewPreference,
      sitReminderMinutes: sitReminderMinutes ?? this.sitReminderMinutes,
      postureDelaySeconds: postureDelaySeconds ?? this.postureDelaySeconds,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      didOnboard: didOnboard ?? this.didOnboard,
      showSkeleton: showSkeleton ?? this.showSkeleton,
    );
  }

  Map<String, dynamic> toJson() => {
    'postureAlerts': postureAlerts,
    'sedentaryAlerts': sedentaryAlerts,
    'sound': sound,
    'haptics': haptics,
    'sensitivity': sensitivity,
    'viewPreference': viewPreference.name,
    'sitReminderMinutes': sitReminderMinutes,
    'postureDelaySeconds': postureDelaySeconds,
    'dailyGoalMinutes': dailyGoalMinutes,
    'didOnboard': didOnboard,
    'showSkeleton': showSkeleton,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      postureAlerts: json['postureAlerts'] as bool? ?? true,
      sedentaryAlerts: json['sedentaryAlerts'] as bool? ?? true,
      sound: json['sound'] as bool? ?? true,
      haptics: json['haptics'] as bool? ?? true,
      sensitivity: (json['sensitivity'] as num?)?.toDouble() ?? 1.0,
      viewPreference: PostureView.values.firstWhere(
        (v) => v.name == json['viewPreference'],
        orElse: () => PostureView.auto,
      ),
      sitReminderMinutes: json['sitReminderMinutes'] as int? ?? 45,
      postureDelaySeconds: json['postureDelaySeconds'] as int? ?? 12,
      dailyGoalMinutes: json['dailyGoalMinutes'] as int? ?? 240,
      didOnboard: json['didOnboard'] as bool? ?? false,
      showSkeleton: json['showSkeleton'] as bool? ?? false,
    );
  }
}
