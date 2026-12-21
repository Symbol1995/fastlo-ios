import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/models.dart';

class AppStore {
  AppStore(this._prefs);

  final SharedPreferences _prefs;

  static const _kOnboarded = 'onboarded';
  static const _kLocale = 'locale';
  static const _kPounds = 'pounds';
  static const _kWaterGoal = 'waterGoal';
  static const _kWaterMl = 'waterMl';
  static const _kWaterDay = 'waterDay';
  static const _kPlanId = 'planId';
  static const _kCustom = 'customPlan';
  static const _kPreferredStart = 'preferredStartHour';
  static const _kActive = 'activeFast';
  static const _kSessions = 'sessions';
  static const _kWeights = 'weights';
  static const _kGoalKg = 'goalKg';
  static const _kHeight = 'heightCm';
  static const _kPro = 'proUnlocked';
  static const _kRecommended = 'recommendedPlanId';
  static const _kAdsHasLaunched = 'adsHasLaunched';
  static const _kLastInterstitialMs = 'lastInterstitialMs';

  bool get onboarded => _prefs.getBool(_kOnboarded) ?? false;
  String get localeCode => _prefs.getString(_kLocale) ?? 'en';
  bool get pounds => _prefs.getBool(_kPounds) ?? false;
  int get waterGoalMl => _prefs.getInt(_kWaterGoal) ?? AppConfig.defaultWaterGoalMl;
  String get planId => _prefs.getString(_kPlanId) ?? AppConfig.defaultPlanId;
  double get preferredStartHour => _prefs.getDouble(_kPreferredStart) ?? 20;
  bool get proUnlocked => _prefs.getBool(_kPro) ?? false;
  bool get adsHasLaunched => _prefs.getBool(_kAdsHasLaunched) ?? false;
  DateTime? get lastInterstitialAt {
    final ms = _prefs.getInt(_kLastInterstitialMs);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }
  double? get goalKg => _prefs.getDouble(_kGoalKg);
  double? get heightCm => _prefs.getDouble(_kHeight);
  String? get recommendedPlanId => _prefs.getString(_kRecommended);

  FastingPlan? get customPlan {
    final raw = _prefs.getString(_kCustom);
    if (raw == null) return null;
    return FastingPlan.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  ActiveFast? get activeFast {
    final raw = _prefs.getString(_kActive);
    if (raw == null) return null;
    return ActiveFast.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  List<FastingSession> get sessions {
    final raw = _prefs.getString(_kSessions);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => FastingSession.fromJson(e as Map<String, dynamic>)).toList();
  }

  List<WeightEntry> get weights {
    final raw = _prefs.getString(_kWeights);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => WeightEntry.fromJson(e as Map<String, dynamic>)).toList();
  }

  int waterMlFor(DateTime now) {
    final day = _dayStamp(now);
    if (_prefs.getString(_kWaterDay) != day) return 0;
    return _prefs.getInt(_kWaterMl) ?? 0;
  }

  Future<void> setOnboarded(bool value) => _prefs.setBool(_kOnboarded, value);
  Future<void> setLocale(String code) => _prefs.setString(_kLocale, code);
  Future<void> setPounds(bool value) => _prefs.setBool(_kPounds, value);
  Future<void> setWaterGoal(int ml) => _prefs.setInt(_kWaterGoal, ml);
  Future<void> setPlanId(String id) => _prefs.setString(_kPlanId, id);
  Future<void> setPreferredStartHour(double hour) => _prefs.setDouble(_kPreferredStart, hour);
  Future<void> setPro(bool value) => _prefs.setBool(_kPro, value);
  Future<void> setAdsHasLaunched(bool value) => _prefs.setBool(_kAdsHasLaunched, value);
  Future<void> setLastInterstitialAt(DateTime at) =>
      _prefs.setInt(_kLastInterstitialMs, at.millisecondsSinceEpoch);
  Future<void> setGoalKg(double? kg) => kg == null ? _prefs.remove(_kGoalKg) : _prefs.setDouble(_kGoalKg, kg);
  Future<void> setHeightCm(double? cm) => cm == null ? _prefs.remove(_kHeight) : _prefs.setDouble(_kHeight, cm);
  Future<void> setRecommended(String id) => _prefs.setString(_kRecommended, id);

  Future<void> setCustomPlan(FastingPlan plan) => _prefs.setString(_kCustom, jsonEncode(plan.toJson()));

  Future<void> setActiveFast(ActiveFast? fast) {
    if (fast == null) return _prefs.remove(_kActive);
    return _prefs.setString(_kActive, jsonEncode(fast.toJson()));
  }

  Future<void> setSessions(List<FastingSession> sessions) =>
      _prefs.setString(_kSessions, jsonEncode(sessions.map((s) => s.toJson()).toList()));

  Future<void> setWeights(List<WeightEntry> weights) =>
      _prefs.setString(_kWeights, jsonEncode(weights.map((w) => w.toJson()).toList()));

  Future<void> setWaterMl(int ml, DateTime now) async {
    await _prefs.setString(_kWaterDay, _dayStamp(now));
    await _prefs.setInt(_kWaterMl, ml);
  }

  Future<void> reset() => _prefs.clear();

  String _dayStamp(DateTime now) =>
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
}
