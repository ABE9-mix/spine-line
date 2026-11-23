import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/posture_models.dart';

class LocalRepository {
  static const _settingsKey = 'spine_line.settings.v1';
  static const _sessionsKey = 'spine_line.sessions.v1';

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<List<SessionRecord>> loadSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => _sessionFromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveSessions(List<SessionRecord> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    final data = sessions.map(_sessionToJson).toList();
    await prefs.setString(_sessionsKey, jsonEncode(data));
  }

  Future<void> clearSessions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionsKey);
  }

  Map<String, dynamic> _sessionToJson(SessionRecord s) => {
    'id': s.id,
    'startedAt': s.startedAt.toIso8601String(),
    'duration': s.duration.inSeconds,
    'score': s.score,
    'breaks': s.breaks,
    'view': s.view.name,
    'issueSeconds': {
      for (final entry in s.issueSeconds.entries) entry.key.name: entry.value,
    },
  };

  SessionRecord _sessionFromJson(Map<String, dynamic> json) {
    final rawIssues = json['issueSeconds'] as Map<String, dynamic>? ?? const {};
    return SessionRecord(
      id:
          json['id'] as String? ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      startedAt:
          DateTime.tryParse(json['startedAt'] as String? ?? '') ??
          DateTime.now(),
      duration: Duration(seconds: json['duration'] as int? ?? 0),
      score: json['score'] as int? ?? 0,
      breaks: json['breaks'] as int? ?? 0,
      view: PostureView.values.firstWhere(
        (v) => v.name == json['view'],
        orElse: () => PostureView.side,
      ),
      issueSeconds: {
        for (final entry in rawIssues.entries)
          if (IssueKind.values.any((k) => k.name == entry.key))
            IssueKind.values.firstWhere((k) => k.name == entry.key):
                (entry.value as num?)?.toInt() ?? 0,
      },
    );
  }
}
