class FastingPlan {
  const FastingPlan({
    required this.id,
    required this.fastHours,
    required this.eatHours,
    required this.pro,
    this.custom = false,
  });

  final String id;
  final double fastHours;
  final double eatHours;
  final bool pro;
  final bool custom;

  Duration get fastDuration => Duration(minutes: (fastHours * 60).round());

  Map<String, Object?> toJson() => {
        'id': id,
        'fastHours': fastHours,
        'eatHours': eatHours,
        'pro': pro,
        'custom': custom,
      };

  factory FastingPlan.fromJson(Map<String, dynamic> json) => FastingPlan(
        id: json['id'] as String,
        fastHours: (json['fastHours'] as num).toDouble(),
        eatHours: (json['eatHours'] as num).toDouble(),
        pro: json['pro'] as bool? ?? false,
        custom: json['custom'] as bool? ?? false,
      );
}

class FastingSession {
  const FastingSession({
    required this.id,
    required this.start,
    required this.end,
    required this.goalHours,
    required this.planId,
    this.mood,
  });

  final String id;
  final DateTime start;
  final DateTime end;
  final double goalHours;
  final String planId;
  final String? mood;

  Duration get duration => end.difference(start);
  double get hours => duration.inSeconds / 3600.0;
  bool get reachedGoal => hours + 1e-6 >= goalHours;

  Map<String, Object?> toJson() => {
        'id': id,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'goalHours': goalHours,
        'planId': planId,
        'mood': mood,
      };

  factory FastingSession.fromJson(Map<String, dynamic> json) => FastingSession(
        id: json['id'] as String,
        start: DateTime.parse(json['start'] as String),
        end: DateTime.parse(json['end'] as String),
        goalHours: (json['goalHours'] as num).toDouble(),
        planId: json['planId'] as String,
        mood: json['mood'] as String?,
      );
}

class WeightEntry {
  const WeightEntry({required this.at, required this.kg});

  final DateTime at;
  final double kg;

  Map<String, Object?> toJson() => {
        'at': at.toIso8601String(),
        'kg': kg,
      };

  factory WeightEntry.fromJson(Map<String, dynamic> json) => WeightEntry(
        at: DateTime.parse(json['at'] as String),
        kg: (json['kg'] as num).toDouble(),
      );
}

class MetabolicStage {
  const MetabolicStage({
    required this.index,
    required this.id,
    required this.startHour,
    required this.endHour,
  });

  final int index;
  final String id;
  final double startHour;
  final double? endHour;
}

class ActiveFast {
  const ActiveFast({
    required this.start,
    required this.goalHours,
    required this.planId,
  });

  final DateTime start;
  final double goalHours;
  final String planId;

  DateTime get goalTime => start.add(Duration(minutes: (goalHours * 60).round()));

  Map<String, Object?> toJson() => {
        'start': start.toIso8601String(),
        'goalHours': goalHours,
        'planId': planId,
      };

  factory ActiveFast.fromJson(Map<String, dynamic> json) => ActiveFast(
        start: DateTime.parse(json['start'] as String),
        goalHours: (json['goalHours'] as num).toDouble(),
        planId: json['planId'] as String,
      );

  ActiveFast copyWith({DateTime? start, double? goalHours, String? planId}) => ActiveFast(
        start: start ?? this.start,
        goalHours: goalHours ?? this.goalHours,
        planId: planId ?? this.planId,
      );
}

class OnboardingAnswers {
  const OnboardingAnswers({
    required this.goal,
    required this.experience,
    required this.eatHours,
  });

  final String goal;
  final String experience;
  final int eatHours;
}

class WeightStats {
  const WeightStats({
    required this.latestKg,
    required this.startKg,
    required this.goalKg,
    required this.deltaKg,
    required this.progress,
    required this.bmi,
  });

  final double? latestKg;
  final double? startKg;
  final double? goalKg;
  final double? deltaKg;
  final double progress;
  final double? bmi;
}

class FastingStats {
  const FastingStats({
    required this.currentStreak,
    required this.longestStreak,
    required this.completedFasts,
    required this.totalHours,
  });

  final int currentStreak;
  final int longestStreak;
  final int completedFasts;
  final double totalHours;
}
