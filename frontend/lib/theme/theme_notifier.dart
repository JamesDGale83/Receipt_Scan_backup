import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeNotifier extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.system;

  ThemeNotifier() {
    _load();
  }

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;

  void toggle() {
    _mode = (_mode == ThemeMode.dark) ? ThemeMode.light : ThemeMode.dark;
    _save();
    notifyListeners();
  }

  void setMode(bool isDark) {
    ThemeMode targetMode = isDark ? ThemeMode.dark : ThemeMode.light;
    if (_mode != targetMode) {
      _mode = targetMode;
      _save();
      notifyListeners();
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString('themeMode') ?? 'system';
    if (s == 'dark') {
      _mode = ThemeMode.dark;
    } else if (s == 'light') {
      _mode = ThemeMode.light;
    } else {
      _mode = ThemeMode.system;
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'themeMode',
      _mode == ThemeMode.dark ? 'dark' : _mode == ThemeMode.light ? 'light' : 'system',
    );
  }
}
