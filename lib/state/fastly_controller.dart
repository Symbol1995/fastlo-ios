import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../data/app_store.dart';
import '../logic/fasting_math.dart';
import '../models/models.dart';
import '../services/ad_service.dart';
import '../services/purchase_service.dart';

class FastlyController extends ChangeNotifier {
  FastlyController({
    required this.store,
    required this.purchases,
    AdService? ads,
    DateTime Function()? clock,
  })  : ads = ads ?? AdService(store: store, clock: clock),
        _clock = clock ?? DateTime.now;

  final AppStore store;
  final PurchaseService purchases;
  final AdService ads;
  final DateTime Function() _clock;

  DateTime get now => _clock();

  bool get onboarded => store.onboarded;
  String get localeCode => store.localeCode;
  bool get pounds => store.pounds;
  int get waterGoalMl => store.waterGoalMl;
  int get waterMl => store.waterMlFor(now);
  bool get isPro => store.proUnlocked;
  String get planId => store.planId;
  double get preferredStartHour => store.preferredStartHour;
  ActiveFast? get activeFast => store.activeFast;
  List<FastingSession> get sessions => store.sessions;
  List<WeightEntry> get weights => store.weights;
  double? get goalKg => store.goalKg;
  double? get heightCm => store.heightCm;
  String? get recommendedPlanId => store.recommendedPlanId;
  FastingPlan? get customPlan => store.customPlan;

  FastingPlan get currentPlan => FastingMath.planById(planId, custom: customPlan);

  bool get isFasting => activeFast != null;

  Duration get elapsed {
    final fast = activeFast;
    if (fast == null) return Duration.zero;
    return FastingMath.elapsed(fast.start, now);
  }

  Duration get remaining {
    final fast = activeFast;
    if (fast == null) return currentPlan.fastDuration;
    return FastingMath.remaining(fast.start, fast.goalHours, now);
  }

  double get ringProgress {
    final fast = activeFast;
    if (fast == null) return 0;
    return FastingMath.progress(elapsed, fast.goalHours);
  }

  int get stageIndex => FastingMath.stageIndex(elapsed);
  MetabolicStage get stage => FastingMath.stageFor(elapsed);

  FastingStats get fastingStats => FastingMath.stats(sessions, now);
  WeightStats get weightStats => FastingMath.weightStats(entries: weights, goalKg: goalKg, heightCm: heightCm);

  List<FastingSession> get visibleHistory =>
      FastingMath.visibleHistory(sessions, isPro: isPro, now: now);

  Future<void> completeOnboarding({
    required OnboardingAnswers? answers,
    required bool skipped,
  }) async {
    var recommended = AppConfig.defaultPlanId;
    if (!skipped && answers != null) {
      recommended = FastingMath.recommendPlan(answers);
    }
    await store.setRecommended(recommended);
    await store.setPlanId(FastingMath.startingPlanId(recommended, isPro: isPro));
    await store.setOnboarded(true);
    notifyListeners();
  }

  Future<void> setLocale(String code) async {
    await store.setLocale(code);
    notifyListeners();
  }

  Future<void> setPounds(bool value) async {
    await store.setPounds(value);
    notifyListeners();
  }

  Future<void> setWaterGoal(int ml) async {
    await store.setWaterGoal(ml.clamp(1000, 5000));
    notifyListeners();
  }

  Future<void> addWater() async {
    await store.setWaterMl(waterMl + AppConfig.waterSipMl, now);
    notifyListeners();
  }

  Future<bool> selectPlan(FastingPlan plan) async {
    if (!FastingMath.isUnlocked(plan, isPro: isPro)) return false;
    if (plan.custom) await store.setCustomPlan(plan);
    await store.setPlanId(plan.id);
    notifyListeners();
    return true;
  }

  Future<void> saveCustomPlan({required double fastHours, required double startHour}) async {
    final plan = FastingMath.customPlan(fastHours: fastHours, startHour: startHour);
    await store.setCustomPlan(plan);
    await store.setPreferredStartHour(startHour);
    if (isPro) {
      await store.setPlanId('custom');
    }
    notifyListeners();
  }

  Future<void> startFast({DateTime? start}) async {
    final plan = currentPlan;
    final started = start ?? now;
    await store.setActiveFast(ActiveFast(start: started, goalHours: plan.fastHours, planId: plan.id));
    notifyListeners();
  }

  Future<void> updateStart(DateTime start) async {
    final fast = activeFast;
    if (fast == null) return;
    await store.setActiveFast(fast.copyWith(start: start));
    notifyListeners();
  }

  Future<void> updateGoalTime(DateTime goal) async {
    final fast = activeFast;
    if (fast == null) return;
    final hours = goal.difference(fast.start).inMinutes / 60.0;
    if (hours < 1) return;
    await store.setActiveFast(fast.copyWith(goalHours: hours.clamp(1, 72).toDouble()));
    notifyListeners();
  }

  Future<FastingSession> endFast({String? mood}) async {
    final fast = activeFast!;
    final session = FastingSession(
      id: now.microsecondsSinceEpoch.toString(),
      start: fast.start,
      end: now.isBefore(fast.start) ? fast.start : now,
      goalHours: fast.goalHours,
      planId: fast.planId,
      mood: mood,
    );
    final next = [...sessions, session];
    await store.setSessions(next);
    await store.setActiveFast(null);
    notifyListeners();
    return session;
  }

  Future<void> logWeight(double displayValue) async {
    final kg = FastingMath.kgFromDisplay(displayValue, pounds: pounds);
    final next = [...weights, WeightEntry(at: now, kg: kg)];
    await store.setWeights(next);
    notifyListeners();
  }

  Future<void> setGoalWeight(double displayValue) async {
    await store.setGoalKg(FastingMath.kgFromDisplay(displayValue, pounds: pounds));
    notifyListeners();
  }

  Future<void> setHeightCm(double cm) async {
    await store.setHeightCm(cm);
    notifyListeners();
  }

  Future<void> unlockPro() async {
    await store.setPro(true);
    await ads.hideForPro();
    notifyListeners();
  }

  Future<void> resetAll() async {
    await store.reset();
    notifyListeners();
  }

  void tick() => notifyListeners();
}
