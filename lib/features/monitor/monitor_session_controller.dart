import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/pose_smoother.dart';
import '../../domain/posture_engine.dart';
import '../../domain/posture_models.dart';
import 'pose_source.dart';

class ReminderEvent {
  const ReminderEvent({
    required this.kind,
    required this.at,
    required this.message,
  });

  final IssueKind kind;
  final DateTime at;
  final String message;
}

class MonitorSessionController extends ChangeNotifier {
  MonitorSessionController({
    required this.source,
    required this.settings,
    CalibrationBaseline? baseline,
  }) : engine = PostureEngine(calibration: baseline);

  final PoseSource source;
  final AppSettings settings;
  final PostureEngine engine;
  final PoseSmoother _smoother = PoseSmoother();

  StreamSubscription<PoseFrame>? _subscription;
  Timer? _timer;
  DateTime? _startedAt;
  DateTime? _lastReminderAt;
  Duration _elapsed = Duration.zero;
  PostureAssessment _assessment = PostureAssessment.noPose;
  PoseFrame? _frame;
  bool _running = false;
  bool _starting = true;
  bool _paused = false;
  String? _error;
  double _fps = 0;
  DateTime _fpsWindowStart = DateTime.now();
  int _framesInWindow = 0;
  int _sittingSeconds = 0;
  int _badStreak = 0;
  int _breaks = 0;
  int _scoreSum = 0;
  int _scoreSamples = 0;
  int _lastSedentaryReminderMinute = -1;
  double _smoothedScore = 0;
  bool _hasSmoothedScore = false;
  final Map<IssueKind, int> _issueSeconds = {};
  final List<ReminderEvent> _reminders = [];
  ReminderEvent? _latestReminder;

  late PostureView _viewPreference;

  PostureAssessment get assessment => _assessment;
  PoseFrame? get frame => _frame;
  Duration get elapsed => _elapsed;
  bool get isRunning => _running;
  bool get isStarting => _starting;
  bool get isPaused => _paused;
  String? get error => _error;
  double get fps => _fps;
  int get score =>
      _assessment.hasPose && _hasSmoothedScore ? _smoothedScore.round() : 0;
  int get averageScore =>
      _scoreSamples == 0 ? 0 : (_scoreSum / _scoreSamples).round();
  int get sittingSeconds => _sittingSeconds;
  int get breaks => _breaks;
  Map<IssueKind, int> get issueSeconds => Map.unmodifiable(_issueSeconds);
  List<ReminderEvent> get reminders => List.unmodifiable(_reminders);
  ReminderEvent? get latestReminder => _latestReminder;
  PostureView get viewPreference => _viewPreference;

  Future<void> start() async {
    _viewPreference = settings.viewPreference;
    source.setViewPreference(_viewPreference);
    await _subscription?.cancel();
    _subscription = source.frames.listen(_onFrame);
    try {
      await source.start();
      _startedAt = DateTime.now();
      _running = true;
      _starting = false;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      _notify();
    } catch (error) {
      _starting = false;
      _running = false;
      _error = error is PoseSourceException ? error.message : '摄像头启动失败，请重试';
      _notify();
    }
  }

  Future<void> retry() async {
    _error = null;
    _starting = true;
    _notify();
    await source.stop();
    await start();
  }

  void _onFrame(PoseFrame frame) {
    _frame = frame;
    _framesInWindow++;
    final now = DateTime.now();
    final diff = now.difference(_fpsWindowStart).inMilliseconds;
    if (diff >= 1000) {
      _fps = _framesInWindow * 1000 / diff;
      _framesInWindow = 0;
      _fpsWindowStart = now;
    }
    if (!_running || _paused) return;
    if (frame.landmarks.isEmpty) {
      _smoother.update(frame);
      _assessment = PostureAssessment.noPose;
      _smoothedScore = 0;
      _hasSmoothedScore = false;
      _badStreak = 0;
      _notify();
      return;
    }
    final smoothed = _smoother.update(frame);
    _frame = smoothed;
    _assessment = engine.analyse(
      smoothed,
      preference: _viewPreference,
      sensitivity: settings.sensitivity,
    );
    if (_assessment.hasPose) {
      if (!_hasSmoothedScore) {
        _smoothedScore = _assessment.score.toDouble();
        _hasSmoothedScore = true;
      } else {
        _smoothedScore = _smoothedScore * 0.88 + _assessment.score * 0.12;
      }
    } else {
      _hasSmoothedScore = false;
    }
    _notify();
  }

  void _tick() {
    if (!_running || _paused) return;
    _elapsed += const Duration(seconds: 1);

    if (_assessment.hasPose) {
      _sittingSeconds++;
      _scoreSum += _assessment.score;
      _scoreSamples++;
      for (final finding in _assessment.findings) {
        if (finding.severity >= 0.45) {
          _issueSeconds.update(finding.kind, (v) => v + 1, ifAbsent: () => 1);
        }
      }
      if (_assessment.needsAdjustment) {
        _badStreak++;
      } else {
        _badStreak = 0;
      }
      if (settings.postureAlerts &&
          _badStreak >= settings.postureDelaySeconds &&
          _assessment.primary != null &&
          _canRemind()) {
        _emitReminder(
          _assessment.primary!.kind,
          '坐姿提醒：${_assessment.primary!.kind.label}。${_assessment.primary!.kind.advice}',
        );
      }
    } else {
      _badStreak = 0;
    }

    if (settings.sedentaryAlerts &&
        _sittingSeconds >= settings.sitReminderMinutes * 60 &&
        _sittingSeconds ~/ 60 != _lastSedentaryReminderMinute) {
      _lastSedentaryReminderMinute = _sittingSeconds ~/ 60;
      _emitReminder(
        IssueKind.sedentary,
        '已经连续坐了 ${settings.sitReminderMinutes} 分钟，起身活动两分钟吧。',
        ignoreCooldown: true,
      );
    }
    _notify();
  }

  bool _canRemind() {
    if (_lastReminderAt == null) return true;
    return DateTime.now().difference(_lastReminderAt!).inMinutes >= 2;
  }

  void _emitReminder(
    IssueKind kind,
    String message, {
    bool ignoreCooldown = false,
  }) {
    if (!ignoreCooldown && !_canRemind()) return;
    _lastReminderAt = DateTime.now();
    final event = ReminderEvent(
      kind: kind,
      at: DateTime.now(),
      message: message,
    );
    _reminders.add(event);
    _latestReminder = event;
    if (settings.haptics) {
      HapticFeedback.mediumImpact();
    }
    if (settings.sound) {
      SystemSound.play(SystemSoundType.alert);
    }
    _notify();
  }

  void dismissReminder() {
    _latestReminder = null;
    _notify();
  }

  Future<void> togglePause() async {
    _paused = !_paused;
    if (_paused) {
      _latestReminder = null;
    }
    _notify();
  }

  void markBreak() {
    _breaks++;
    _sittingSeconds = 0;
    _lastSedentaryReminderMinute = -1;
    _latestReminder = null;
    _notify();
  }

  void setViewPreference(PostureView view) {
    if (view == PostureView.unknown) return;
    _viewPreference = view;
    source.setViewPreference(view);
    _badStreak = 0;
    _notify();
  }

  Future<void> switchCamera() async {
    try {
      await source.switchCamera();
      _notify();
    } catch (_) {
      _error = '切换摄像头失败';
      _notify();
    }
  }

  Future<SessionRecord?> finish() async {
    if (_elapsed.inSeconds < 5) {
      _timer?.cancel();
      await source.stop();
      return null;
    }
    _timer?.cancel();
    _running = false;
    await source.stop();
    final started = _startedAt ?? DateTime.now().subtract(_elapsed);
    return SessionRecord(
      id: 'session-${DateTime.now().microsecondsSinceEpoch}',
      startedAt: started,
      duration: _elapsed,
      score: averageScore == 0 ? score : averageScore,
      breaks: _breaks,
      view: _assessment.view == PostureView.unknown
          ? (_viewPreference == PostureView.auto
                ? PostureView.side
                : _viewPreference)
          : _assessment.view,
      issueSeconds: Map<IssueKind, int>.from(_issueSeconds),
    );
  }

  void _notify() {
    if (!isDisposed) notifyListeners();
  }

  bool isDisposed = false;

  @override
  void dispose() {
    isDisposed = true;
    _timer?.cancel();
    _subscription?.cancel();
    source.dispose();
    super.dispose();
  }
}
