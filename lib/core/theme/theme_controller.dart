import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

/// 主题控制器（持久化到本地）
///
/// 管理明暗模式、纯黑深色（AMOLED）、主题色系及浅色纸感背景。
/// 任一维度变化后由根 [home] 的 KeyedSubtree key 变化强制整树重建，
/// 让所有直接读 [AppTheme] 取色 getter 的组件拿到新配色。
class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  static const String _kMode = 'theme_mode';
  static const String _kPalette = 'theme_palette';
  static const String _kPaper = 'theme_paper';
  static const String _kAmoled = 'theme_amoled';

  ThemeMode _mode = ThemeMode.system;
  ThemePalette _palette = ThemePalette.indigo;
  PaperTone _paper = PaperTone.pure;
  bool _amoled = false;

  ThemeMode get mode => _mode;
  ThemePalette get palette => _palette;
  PaperTone get paper => _paper;
  bool get amoled => _amoled;

  String get cacheKey =>
      'theme-${_mode.name}-${_palette.name}-${_paper.name}-${_amoled ? 1 : 0}';

  void _syncAppTheme() {
    AppTheme.mode = _mode;
    AppTheme.palette = _palette;
    AppTheme.paper = _paper;
    AppTheme.amoled = _amoled;
  }

  Future<void> load() async {
    final sp = await SharedPreferences.getInstance();
    final v = sp.getString(_kMode);
    _mode = switch (v) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _palette = ThemePalette.fromName(sp.getString(_kPalette));
    _paper = PaperTone.fromName(sp.getString(_kPaper));
    _amoled = sp.getBool(_kAmoled) ?? false;
    _syncAppTheme();
  }

  Future<void> setMode(ThemeMode m) async {
    if (_mode == m) return;
    _mode = m;
    _syncAppTheme();
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kMode, m.name);
  }

  Future<void> setPalette(ThemePalette p) async {
    if (_palette == p) return;
    _palette = p;
    _syncAppTheme();
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kPalette, p.name);
  }

  Future<void> setPaper(PaperTone tone) async {
    if (_paper == tone) return;
    _paper = tone;
    _syncAppTheme();
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kPaper, tone.name);
  }

  Future<void> setAmoled(bool value) async {
    if (_amoled == value) return;
    _amoled = value;
    _syncAppTheme();
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_kAmoled, value);
  }
}
