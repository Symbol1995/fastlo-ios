import '../config/app_config.dart';
import '../models/models.dart';

class FastingMath {
  static const catalog = <FastingPlan>[
    FastingPlan(id: 'lean168', fastHours: 16, eatHours: 8, pro: false),
    FastingPlan(id: 'gentle1410', fastHours: 14, eatHours: 10, pro: false),
    FastingPlan(id: 'fatburn186', fastHours: 18, eatHours: 6, pro: true),
    FastingPlan(id: 'warrior204', fastHours: 20, eatHours: 4, pro: true),
    FastingPlan(id: 'omad231', fastHours: 23, eatHours: 1, pro: true),
    FastingPlan(id: 'deep36', fastHours: 36, eatHours: 0, pro: true),
  ];

  static const stages = <MetabolicStage>[
    MetabolicStage(index: 0, id: 'bloodSugar', startHour: 0, endHour: 4),
    MetabolicStage(index: 1, id: 'fatBurning', startHour: 4, endHour: 12),
    MetabolicStage(index: 2, id: 'ketosis', startHour: 12, endHour: 16),
    MetabolicStage(index: 3, id: 'deepFatBurn', startHour: 16, endHour: 18),
    MetabolicStage(index: 4, id: 'autophagy', startHour: 18, endHour: 24),
    MetabolicStage(index: 5, id: 'cellularRenewal', startHour: 24, endHour: null),
  ];

  static FastingPlan planById(String id, {FastingPlan? custom}) {
    if (id == 'custom' && custom != null) return custom;
    return catalog.firstWhere((plan) => plan.id == id, orElse: () => catalog.first);
  }

  static bool isUnlocked(FastingPlan plan, {required bool isPro}) => !plan.pro || isPro;

  static String recommendPlan(OnboardingAnswers answers) {
    var id = switch (answers.eatHours) {
      <= 4 => 'warrior204',
      <= 6 => 'fatburn186',
      <= 8 => 'lean168',
      _ => 'gentle1410',
    };

    if (answers.goal == 'lose' && answers.experience != 'beginner') {
      if (id == 'gentle1410') {
        id = 'lean168';
      } else if (id == 'lean168' && answers.experience == 'experienced') {
        id = 'fatburn186';
      }
    }
    if (answers.goal == 'energy' && (id == 'warrior204' || id == 'fatburn186')) {
      id = answers.experience == 'beginner' ? 'gentle1410' : 'lean168';
    }
    if (answers.goal == 'routine' && answers.experience == 'beginner' && id != 'gentle1410') {
      id = 'lean168';
    }
    if (answers.experience == 'beginner' && (id == 'fatburn186' || id == 'warrior204')) {
      id = 'lean168';
    }
    if (answers.experience == 'intermediate' && id == 'warrior204') {
      id = 'fatburn186';
    }
    return id;
  }

  static String startingPlanId(String recommendedId, {required bool isPro}) {
    final plan = planById(recommendedId);
    if (isUnlocked(plan, isPro: isPro)) return recommendedId;
    return AppConfig.defaultPlanId;
  }

  static Duration elapsed(DateTime start, DateTime now) {
    final value = now.difference(start);
    return value.isNegative ? Duration.zero : value;
  }

  static Duration remaining(DateTime start, double goalHours, DateTime now) {
    final goal = start.add(Duration(minutes: (goalHours * 60).round()));
    return goal.difference(now);
  }

  static double progress(Duration elapsed, double goalHours) {
    if (goalHours <= 0) return 0;
    return (elapsed.inSeconds / (goalHours * 3600)).clamp(0.0, 1.0);
  }

  static int stageIndex(Duration elapsed) {
    final hours = elapsed.inSeconds / 3600.0;
    if (hours < 4) return 0;
    if (hours < 12) return 1;
    if (hours < 16) return 2;
    if (hours < 18) return 3;
    if (hours < 24) return 4;
    return 5;
  }

  static MetabolicStage stageFor(Duration elapsed) => stages[stageIndex(elapsed)];

  static Duration? countdownToNextStage(Duration elapsed) {
    final stage = stageFor(elapsed);
    if (stage.endHour == null) return null;
    final target = Duration(minutes: (stage.endHour! * 60).round());
    final left = target - elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  static String formatHms(Duration duration) {
    final total = duration.inSeconds.abs();
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(h)}:${two(m)}:${two(s)}';
  }

  static DateTime dayKey(DateTime value) => DateTime(value.year, value.month, value.day);

  static FastingStats stats(List<FastingSession> sessions, DateTime now) {
    if (sessions.isEmpty) {
      return const FastingStats(currentStreak: 0, longestStreak: 0, completedFasts: 0, totalHours: 0);
    }
    final days = sessions.map((s) => dayKey(s.end)).toSet().toList()..sort();
    var longest = 1;
    var run = 1;
    for (var i = 1; i < days.length; i++) {
      if (days[i].difference(days[i - 1]).inDays == 1) {
        run += 1;
        if (run > longest) longest = run;
      } else {
        run = 1;
      }
    }
    final today = dayKey(now);
    final yesterday = today.subtract(const Duration(days: 1));
    var current = 0;
    DateTime cursor;
    if (days.contains(today)) {
      cursor = today;
    } else if (days.contains(yesterday)) {
      cursor = yesterday;
    } else {
      cursor = DateTime(1970);
    }
    while (days.contains(cursor)) {
      current += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    final hours = sessions.fold<double>(0, (sum, s) => sum + s.hours);
    return FastingStats(
      currentStreak: current,
      longestStreak: longest,
      completedFasts: sessions.length,
      totalHours: hours,
    );
  }

  static List<FastingSession> visibleHistory(
    List<FastingSession> sessions, {
    required bool isPro,
    required DateTime now,
  }) {
    final sorted = [...sessions]..sort((a, b) => b.end.compareTo(a.end));
    if (isPro) return sorted;
    final cutoff = dayKey(now).subtract(const Duration(days: 6));
    return sorted.where((s) => !dayKey(s.end).isBefore(cutoff)).toList();
  }

  static Map<DateTime, int> heatmapCounts(List<FastingSession> sessions) {
    final map = <DateTime, int>{};
    for (final session in sessions) {
      final key = dayKey(session.end);
      map[key] = (map[key] ?? 0) + 1;
    }
    return map;
  }

  static double kgFromDisplay(double value, {required bool pounds}) => pounds ? value / 2.2046226218 : value;

  static double displayFromKg(double kg, {required bool pounds}) => pounds ? kg * 2.2046226218 : kg;

  static double? bmi(double? kg, double? heightCm) {
    if (kg == null || heightCm == null || heightCm <= 0) return null;
    final meters = heightCm / 100.0;
    return kg / (meters * meters);
  }

  static WeightStats weightStats({
    required List<WeightEntry> entries,
    required double? goalKg,
    required double? heightCm,
  }) {
    if (entries.isEmpty) {
      return WeightStats(
        latestKg: null,
        startKg: null,
        goalKg: goalKg,
        deltaKg: null,
        progress: 0,
        bmi: bmi(null, heightCm),
      );
    }
    final sorted = [...entries]..sort((a, b) => a.at.compareTo(b.at));
    final start = sorted.first.kg;
    final latest = sorted.last.kg;
    final delta = latest - start;
    var progress = 0.0;
    if (goalKg != null && (start - goalKg).abs() > 0.05) {
      progress = ((start - latest) / (start - goalKg)).clamp(0.0, 1.0);
    } else if (goalKg != null && (latest - goalKg).abs() <= 0.05) {
      progress = 1;
    }
    return WeightStats(
      latestKg: latest,
      startKg: start,
      goalKg: goalKg,
      deltaKg: delta,
      progress: progress,
      bmi: bmi(latest, heightCm),
    );
  }

  static String csv(List<FastingSession> sessions) {
    final buffer = StringBuffer('start,end,duration_hours,goal_hours,plan,mood,reached_goal\n');
    final sorted = [...sessions]..sort((a, b) => a.start.compareTo(b.start));
    for (final session in sorted) {
      buffer.writeln(
        '${session.start.toIso8601String()},${session.end.toIso8601String()},'
        '${session.hours.toStringAsFixed(2)},${session.goalHours.toStringAsFixed(1)},'
        '${session.planId},${session.mood ?? ''},${session.reachedGoal}',
      );
    }
    return buffer.toString();
  }

  static String weeklySummary(List<FastingSession> sessions, DateTime now) {
    final cutoff = dayKey(now).subtract(const Duration(days: 6));
    final week = sessions.where((s) => !dayKey(s.end).isBefore(cutoff)).toList();
    if (week.isEmpty) return '0|0.0|0';
    final hours = week.fold<double>(0, (sum, s) => sum + s.hours) / week.length;
    final days = week.map((s) => dayKey(s.end)).toSet().length;
    return '${week.length}|${hours.toStringAsFixed(1)}|$days';
  }

  static int tipIndex(DateTime now, int tipCount) {
    if (tipCount <= 0) return 0;
    final day = DateTime(now.year, now.month, now.day).difference(DateTime(now.year)).inDays;
    return day % tipCount;
  }

  static FastingPlan customPlan({required double fastHours, required double startHour}) {
    final hours = fastHours.clamp(12, 48).toDouble();
    return FastingPlan(
      id: 'custom',
      fastHours: hours,
      eatHours: hours >= 24 ? 0 : (24 - hours).clamp(0, 12).toDouble(),
      pro: true,
      custom: true,
    );
  }
}
