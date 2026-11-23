import 'dart:math' as math;

import '../domain/posture_models.dart';

class DayStat {
  const DayStat({
    required this.date,
    required this.label,
    required this.score,
    required this.sitting,
    required this.sessions,
  });

  final DateTime date;
  final String label;
  final int score;
  final Duration sitting;
  final int sessions;
}

class DemoData {
  static List<SessionRecord> sessions(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    final data = <SessionRecord>[];

    // 今天的示例数据：两次专注时段 + 一次短会。
    data.add(
      SessionRecord(
        id: 'demo-today-1',
        startedAt: day.add(const Duration(hours: 9, minutes: 12)),
        duration: const Duration(minutes: 54),
        score: 88,
        breaks: 1,
        view: PostureView.side,
        issueSeconds: const {IssueKind.forwardHead: 260, IssueKind.slouch: 120},
      ),
    );
    data.add(
      SessionRecord(
        id: 'demo-today-2',
        startedAt: day.add(const Duration(hours: 11, minutes: 2)),
        duration: const Duration(minutes: 38),
        score: 79,
        breaks: 1,
        view: PostureView.side,
        issueSeconds: const {
          IssueKind.forwardHead: 400,
          IssueKind.trunkLean: 150,
        },
      ),
    );
    data.add(
      SessionRecord(
        id: 'demo-today-3',
        startedAt: day.add(const Duration(hours: 13, minutes: 35)),
        duration: const Duration(minutes: 61),
        score: 84,
        breaks: 2,
        view: PostureView.front,
        issueSeconds: const {
          IssueKind.shoulderTilt: 220,
          IssueKind.headTilt: 140,
        },
      ),
    );

    final seeds = <List<int>>[
      [86, 72, 34],
      [82, 58, 45],
      [91, 80, 26],
      [77, 46, 52],
      [88, 62, 39],
      [84, 54, 31],
    ];
    for (var i = 1; i <= 6; i++) {
      final d = day.subtract(Duration(days: i));
      final seed = seeds[i - 1];
      data.add(
        SessionRecord(
          id: 'demo-$i-1',
          startedAt: d.add(const Duration(hours: 9, minutes: 20)),
          duration: Duration(minutes: seed[1]),
          score: seed[0],
          breaks: 1,
          view: i.isEven ? PostureView.front : PostureView.side,
          issueSeconds: {
            IssueKind.forwardHead: seed[2] * 4,
            IssueKind.slouch: seed[2] * 2,
            IssueKind.shoulderTilt: i.isEven ? seed[2] * 3 : 0,
          }..removeWhere((_, v) => v == 0),
        ),
      );
      data.add(
        SessionRecord(
          id: 'demo-$i-2',
          startedAt: d.add(const Duration(hours: 15, minutes: 5)),
          duration: Duration(minutes: 28 + (i * 7) % 32),
          score: (seed[0] - 6).clamp(60, 100),
          breaks: 1,
          view: PostureView.side,
          issueSeconds: {
            IssueKind.forwardHead: seed[2] * 5,
            IssueKind.trunkLean: seed[2] * 2,
          },
        ),
      );
    }
    return data;
  }

  static int weightedScore(List<SessionRecord> sessions) {
    if (sessions.isEmpty) return 0;
    var total = 0.0;
    var minutes = 0.0;
    for (final s in sessions) {
      final m = s.duration.inSeconds / 60;
      total += s.score * m;
      minutes += m;
    }
    if (minutes == 0) return 0;
    return (total / minutes).round();
  }

  static Map<IssueKind, int> issueSeconds(List<SessionRecord> sessions) {
    final result = <IssueKind, int>{};
    for (final session in sessions) {
      for (final entry in session.issueSeconds.entries) {
        result.update(
          entry.key,
          (value) => value + entry.value,
          ifAbsent: () => entry.value,
        );
      }
    }
    return result;
  }

  static List<DayStat> week(List<SessionRecord> sessions, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final labels = ['一', '二', '三', '四', '五', '六', '日'];
    return List.generate(7, (index) {
      final date = today.subtract(Duration(days: 6 - index));
      final matches = sessions.where((s) {
        final d = s.startedAt;
        return d.year == date.year &&
            d.month == date.month &&
            d.day == date.day;
      }).toList();
      return DayStat(
        date: date,
        label: labels[date.weekday - 1],
        score: weightedScore(matches),
        sitting: Duration(
          seconds: matches.fold(0, (sum, s) => sum + s.duration.inSeconds),
        ),
        sessions: matches.length,
      );
    });
  }

  static List<SessionRecord> today(List<SessionRecord> sessions, DateTime now) {
    return sessions.where((s) {
      final d = s.startedAt;
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }).toList()..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  static int streak(List<SessionRecord> sessions, DateTime now) {
    final days = <String>{};
    for (final s in sessions) {
      days.add('${s.startedAt.year}-${s.startedAt.month}-${s.startedAt.day}');
    }
    var count = 0;
    var cursor = DateTime(now.year, now.month, now.day);
    while (days.contains('${cursor.year}-${cursor.month}-${cursor.day}')) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return math.max(count, 0);
  }
}
