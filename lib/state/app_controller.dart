import 'package:flutter/foundation.dart';

import '../data/demo_data.dart';
import '../data/local_repository.dart';
import '../domain/posture_models.dart';

class AppController extends ChangeNotifier {
  AppController({required this.repository});

  final LocalRepository repository;

  AppSettings settings = const AppSettings();
  List<SessionRecord> sessions = const [];
  bool isReady = false;
  bool isDemoData = false;

  Future<void> load() async {
    settings = await repository.loadSettings();
    sessions = await repository.loadSessions();
    if (sessions.isEmpty && kIsWeb) {
      sessions = DemoData.sessions(DateTime.now());
      isDemoData = true;
    }
    isReady = true;
    notifyListeners();
  }

  List<SessionRecord> get todaySessions =>
      DemoData.today(sessions, DateTime.now());

  int get todayScore => DemoData.weightedScore(todaySessions);

  Duration get todaySitting => Duration(
    seconds: todaySessions.fold(0, (sum, s) => sum + s.duration.inSeconds),
  );

  int get todayBreaks => todaySessions.fold(0, (sum, s) => sum + s.breaks);

  int get todayGoalPercent {
    if (settings.dailyGoalMinutes <= 0) return 0;
    return (todaySitting.inMinutes / settings.dailyGoalMinutes * 100)
        .clamp(0, 100)
        .round();
  }

  SessionRecord? get latestSession =>
      todaySessions.isEmpty ? null : todaySessions.first;

  List<DayStat> get weekStats => DemoData.week(sessions, DateTime.now());

  int get weekAverage {
    final values = weekStats
        .where((d) => d.score > 0)
        .map((d) => d.score)
        .toList();
    if (values.isEmpty) return 0;
    return (values.reduce((a, b) => a + b) / values.length).round();
  }

  int get streakDays => DemoData.streak(sessions, DateTime.now());

  Map<IssueKind, int> get weekIssues {
    final start = DateTime.now().subtract(const Duration(days: 7));
    return DemoData.issueSeconds(
      sessions.where((s) => s.startedAt.isAfter(start)).toList(),
    );
  }

  List<SessionRecord> get recentSessions => (List<SessionRecord>.from(
    sessions,
  )..sort((a, b) => b.startedAt.compareTo(a.startedAt))).take(12).toList();

  Future<void> updateSettings(AppSettings value) async {
    settings = value;
    notifyListeners();
    await repository.saveSettings(value);
  }

  Future<void> addSession(SessionRecord record) async {
    sessions = [...sessions, record];
    notifyListeners();
    await repository.saveSessions(sessions);
  }

  Future<void> clearSessionData() async {
    sessions = const [];
    isDemoData = false;
    notifyListeners();
    await repository.clearSessions();
  }

  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 6) return '夜深了';
    if (hour < 11) return '早上好';
    if (hour < 14) return '中午好';
    if (hour < 18) return '下午好';
    return '晚上好';
  }

  String get dateLine {
    final now = DateTime.now();
    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    return '${now.month} 月 ${now.day} 日 · 周${weekdays[now.weekday - 1]}';
  }
}
