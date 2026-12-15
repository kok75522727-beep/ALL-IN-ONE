import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UtilityAppState extends ChangeNotifier {
  bool _isDarkMode = false;
  bool _isVip = false;

  bool get isDarkMode => _isDarkMode;
  bool get isVip => _isVip;

  UtilityAppState() {
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('isDarkMode') ?? false;
    _isVip = prefs.getBool('isVip') ?? false;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', _isDarkMode);
    notifyListeners();
  }

  Future<void> setVip(bool value) async {
    _isVip = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isVip', value);
    notifyListeners();
  }
}
