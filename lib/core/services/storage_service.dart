import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  StorageService._();
  static final instance = StorageService._();
  late SharedPreferences _prefs;
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<void> saveData(String key, Map<String, dynamic> value) async {
    if (!await _prefs.setString(key, jsonEncode(value))) {
      throw StateError('Could not save settings');
    }
  }

  Future<Map<String, dynamic>?> getData(String key) async {
    final raw = _prefs.getString(key);
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }
}
