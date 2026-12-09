// Default Storage implementation (TASK-MOB-001).
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

class SharedPrefsStorage implements Storage {
  SharedPrefsStorage(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<String?> read(String key) async => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) async {
    await _prefs.setString(key, value);
  }
}
