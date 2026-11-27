import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_palette.dart';
import '../data/services/ai_planner.dart';
import '../data/services/notification_service.dart';

/// 外观与偏好设置，落盘到 SharedPreferences。
class SettingsModel extends ChangeNotifier {
  static const _kAccent = 'pref_accent';
  static const _kMode = 'pref_theme_mode';
  static const _kFont = 'pref_font_scale';
  static const _kAiBase = 'pref_ai_base';
  static const _kAiKey = 'pref_ai_key';
  static const _kAiModel = 'pref_ai_model';
  static const _kUpdateUrl = 'pref_update_url';
  static const _kReminderOn = 'pref_reminder_on';
  static const _kReminderH = 'pref_reminder_h';
  static const _kReminderM = 'pref_reminder_m';
  static const _kWeeklyOn = 'pref_weekly_on';
  static const _kWeeklyH = 'pref_weekly_h';
  static const _kWeeklyM = 'pref_weekly_m';
  static const _kReviewOnLaunch = 'pref_review_on_launch';

  Accent _accent = AppPalette.coral;
  Accent get accent => _accent;

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  double _fontScale = 1.0;
  double get fontScale => _fontScale;

  // ── AI 排程 ──────────────────────────────────────────────────
  String _aiBaseUrl = '';
  String get aiBaseUrl => _aiBaseUrl;

  String _aiApiKey = '';
  String get aiApiKey => _aiApiKey;

  String _aiModel = '';
  String get aiModel => _aiModel;

  bool get aiReady => _aiApiKey.trim().isNotEmpty && _aiBaseUrl.trim().isNotEmpty;

  AiConfig get aiConfig => AiConfig(
        baseUrl: _aiBaseUrl,
        apiKey: _aiApiKey,
        model: _aiModel,
      );

  // ── 更新检查 ─────────────────────────────────────────────────
  String _updateUrl = '';
  String get updateUrl => _updateUrl;

  // ── 提醒与回顾 ───────────────────────────────────────────────
  bool _reminderEnabled = false;
  bool get reminderEnabled => _reminderEnabled;

  int _reminderHour = 20;
  int _reminderMinute = 30;
  int get reminderHour => _reminderHour;
  int get reminderMinute => _reminderMinute;

  bool _weeklyEnabled = false;
  bool get weeklyEnabled => _weeklyEnabled;

  int _weeklyHour = 21;
  int _weeklyMinute = 0;
  int get weeklyHour => _weeklyHour;
  int get weeklyMinute => _weeklyMinute;

  /// 启动时是否自动弹出「逾期回顾」
  bool _reviewOnLaunch = true;
  bool get reviewOnLaunch => _reviewOnLaunch;

  String get reminderLabel =>
      '${_reminderHour.toString().padLeft(2, '0')}:'
      '${_reminderMinute.toString().padLeft(2, '0')}';

  String get weeklyLabel =>
      '${_weeklyHour.toString().padLeft(2, '0')}:'
      '${_weeklyMinute.toString().padLeft(2, '0')}';

  SharedPreferences? _prefs;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final savedAccent = _prefs?.getString(_kAccent);
    if (savedAccent != null) {
      _accent = AppPalette.accentOf(savedAccent);
    }
    final modeIndex = _prefs?.getInt(_kMode);
    if (modeIndex != null && modeIndex >= 0 && modeIndex < ThemeMode.values.length) {
      _themeMode = ThemeMode.values[modeIndex];
    }
    _fontScale = _prefs?.getDouble(_kFont) ?? 1.0;
    _aiBaseUrl = _prefs?.getString(_kAiBase) ?? '';
    _aiApiKey = _prefs?.getString(_kAiKey) ?? '';
    _aiModel = _prefs?.getString(_kAiModel) ?? '';
    _updateUrl = _prefs?.getString(_kUpdateUrl) ?? '';
    _reminderEnabled = _prefs?.getBool(_kReminderOn) ?? false;
    _reminderHour = _prefs?.getInt(_kReminderH) ?? 20;
    _reminderMinute = _prefs?.getInt(_kReminderM) ?? 30;
    _weeklyEnabled = _prefs?.getBool(_kWeeklyOn) ?? false;
    _weeklyHour = _prefs?.getInt(_kWeeklyH) ?? 21;
    _weeklyMinute = _prefs?.getInt(_kWeeklyM) ?? 0;
    _reviewOnLaunch = _prefs?.getBool(_kReviewOnLaunch) ?? true;
    notifyListeners();
  }

  /// 把当前设置同步到系统通知（开关变化或时间变化后调用）
  Future<void> applyNotifications() async {
    await NotificationService.instance.scheduleDaily(
      enabled: _reminderEnabled,
      hour: _reminderHour,
      minute: _reminderMinute,
    );
    await NotificationService.instance.scheduleWeekly(
      enabled: _weeklyEnabled,
      hour: _weeklyHour,
      minute: _weeklyMinute,
    );
  }

  Future<void> setReminderEnabled(bool v) async {
    _reminderEnabled = v;
    notifyListeners();
    await _prefs?.setBool(_kReminderOn, v);
    if (v) {
      await NotificationService.instance.requestPermission();
    }
    await applyNotifications();
  }

  Future<void> setReminderTime(int hour, int minute) async {
    _reminderHour = hour;
    _reminderMinute = minute;
    notifyListeners();
    await _prefs?.setInt(_kReminderH, hour);
    await _prefs?.setInt(_kReminderM, minute);
    await applyNotifications();
  }

  Future<void> setWeeklyEnabled(bool v) async {
    _weeklyEnabled = v;
    notifyListeners();
    await _prefs?.setBool(_kWeeklyOn, v);
    if (v) {
      await NotificationService.instance.requestPermission();
    }
    await applyNotifications();
  }

  Future<void> setWeeklyTime(int hour, int minute) async {
    _weeklyHour = hour;
    _weeklyMinute = minute;
    notifyListeners();
    await _prefs?.setInt(_kWeeklyH, hour);
    await _prefs?.setInt(_kWeeklyM, minute);
    await applyNotifications();
  }

  Future<void> setReviewOnLaunch(bool v) async {
    _reviewOnLaunch = v;
    notifyListeners();
    await _prefs?.setBool(_kReviewOnLaunch, v);
  }

  Future<void> setAccent(Accent a) async {
    if (a.key == _accent.key) return;
    _accent = a;
    notifyListeners();
    await _prefs?.setString(_kAccent, a.key.name);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs?.setInt(_kMode, mode.index);
  }

  Future<void> setFontScale(double scale) async {
    if (scale == _fontScale) return;
    _fontScale = scale;
    notifyListeners();
    await _prefs?.setDouble(_kFont, scale);
  }

  Future<void> setAiConfig({
    String? baseUrl,
    String? apiKey,
    String? model,
  }) async {
    if (baseUrl != null) _aiBaseUrl = baseUrl.trim();
    if (apiKey != null) _aiApiKey = apiKey.trim();
    if (model != null) _aiModel = model.trim();
    notifyListeners();
    await _prefs?.setString(_kAiBase, _aiBaseUrl);
    await _prefs?.setString(_kAiKey, _aiApiKey);
    await _prefs?.setString(_kAiModel, _aiModel);
  }

  Future<void> setUpdateUrl(String url) async {
    _updateUrl = url.trim();
    notifyListeners();
    await _prefs?.setString(_kUpdateUrl, _updateUrl);
  }
}
