import 'package:fasting/logic/fasting_math.dart';
import 'package:fasting/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('timer logic', () {
    test('elapsed never goes negative and formats HH:MM:SS', () {
      final start = DateTime(2026, 12, 21, 20);
      expect(FastingMath.elapsed(start, start.subtract(const Duration(minutes: 5))), Duration.zero);
      expect(FastingMath.elapsed(start, start.add(const Duration(hours: 16, minutes: 2, seconds: 3))), const Duration(hours: 16, minutes: 2, seconds: 3));
      expect(FastingMath.formatHms(const Duration(hours: 16, minutes: 2, seconds: 3)), '16:02:03');
    });

    test('remaining and ring progress follow the goal', () {
      final start = DateTime(2026, 12, 21, 20);
      final now = start.add(const Duration(hours: 8));
      expect(FastingMath.remaining(start, 16, now), const Duration(hours: 8));
      expect(FastingMath.progress(const Duration(hours: 8), 16), 0.5);
      expect(FastingMath.progress(const Duration(hours: 20), 16), 1);
    });
  });

  group('metabolic stages', () {
    test('maps elapsed hours onto the six-stage timeline', () {
      expect(FastingMath.stageIndex(Duration.zero), 0);
      expect(FastingMath.stageIndex(const Duration(hours: 3, minutes: 59)), 0);
      expect(FastingMath.stageIndex(const Duration(hours: 4)), 1);
      expect(FastingMath.stageIndex(const Duration(hours: 12)), 2);
      expect(FastingMath.stageIndex(const Duration(hours: 16)), 3);
      expect(FastingMath.stageIndex(const Duration(hours: 18)), 4);
      expect(FastingMath.stageIndex(const Duration(hours: 24)), 5);
      expect(FastingMath.stageFor(const Duration(hours: 13)).id, 'ketosis');
    });

    test('countdown reaches the next stage boundary', () {
      expect(FastingMath.countdownToNextStage(const Duration(hours: 3)), const Duration(hours: 1));
      expect(FastingMath.countdownToNextStage(const Duration(hours: 25)), isNull);
    });
  });

  group('weight trend stats', () {
    test('computes delta, progress to goal, and BMI', () {
      final entries = [
        WeightEntry(at: DateTime(2026, 12, 1), kg: 80),
        WeightEntry(at: DateTime(2026, 12, 10), kg: 78),
        WeightEntry(at: DateTime(2026, 12, 20), kg: 76),
      ];
      final stats = FastingMath.weightStats(entries: entries, goalKg: 72, heightCm: 180);
      expect(stats.latestKg, 76);
      expect(stats.startKg, 80);
      expect(stats.deltaKg, -4);
      expect(stats.progress, closeTo(0.5, 0.001));
      expect(stats.bmi, closeTo(23.456, 0.01));
    });

    test('converts pounds and kilograms', () {
      expect(FastingMath.kgFromDisplay(220.46226218, pounds: true), closeTo(100, 0.001));
      expect(FastingMath.displayFromKg(100, pounds: true), closeTo(220.462, 0.01));
    });
  });

  group('plan gating and onboarding', () {
    test('free users can open 16:8 and 14:10 only', () {
      expect(FastingMath.isUnlocked(FastingMath.planById('lean168'), isPro: false), isTrue);
      expect(FastingMath.isUnlocked(FastingMath.planById('gentle1410'), isPro: false), isTrue);
      expect(FastingMath.isUnlocked(FastingMath.planById('fatburn186'), isPro: false), isFalse);
      expect(FastingMath.isUnlocked(FastingMath.planById('warrior204'), isPro: true), isTrue);
    });

    test('quiz recommends a plan and never starts a locked plan', () {
      expect(
        FastingMath.recommendPlan(const OnboardingAnswers(goal: 'routine', experience: 'beginner', eatHours: 10)),
        'gentle1410',
      );
      expect(
        FastingMath.recommendPlan(const OnboardingAnswers(goal: 'lose', experience: 'beginner', eatHours: 8)),
        'lean168',
      );
      final experienced = FastingMath.recommendPlan(
        const OnboardingAnswers(goal: 'lose', experience: 'experienced', eatHours: 4),
      );
      expect(experienced, 'warrior204');
      expect(FastingMath.startingPlanId(experienced, isPro: false), 'lean168');
      expect(FastingMath.startingPlanId(experienced, isPro: true), 'warrior204');
    });
  });

  group('history and streaks', () {
    test('free history keeps the last 7 days', () {
      final now = DateTime(2026, 12, 21, 12);
      final sessions = [
        FastingSession(id: '1', start: DateTime(2026, 12, 1, 20), end: DateTime(2026, 12, 2, 12), goalHours: 16, planId: 'lean168'),
        FastingSession(id: '2', start: DateTime(2026, 12, 20, 20), end: DateTime(2026, 12, 21, 12), goalHours: 16, planId: 'lean168'),
      ];
      expect(FastingMath.visibleHistory(sessions, isPro: false, now: now).map((s) => s.id), ['2']);
      expect(FastingMath.visibleHistory(sessions, isPro: true, now: now).length, 2);
    });

    test('streaks count consecutive completed days', () {
      final now = DateTime(2026, 12, 21, 18);
      final sessions = [
        FastingSession(id: 'a', start: DateTime(2026, 12, 19, 20), end: DateTime(2026, 12, 20, 12), goalHours: 16, planId: 'lean168'),
        FastingSession(id: 'b', start: DateTime(2026, 12, 20, 20), end: DateTime(2026, 12, 21, 12), goalHours: 16, planId: 'lean168'),
      ];
      final stats = FastingMath.stats(sessions, now);
      expect(stats.currentStreak, 2);
      expect(stats.longestStreak, 2);
      expect(stats.completedFasts, 2);
      expect(stats.totalHours, closeTo(32, 0.01));
    });
  });
}
