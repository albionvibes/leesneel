import 'package:shared_preferences/shared_preferences.dart';

const String _keyOnboardingComplete = 'onboarding_complete_v1';
const String _keyInitialNavIndex = 'initial_nav_index_v1';

/// Флаг завершённого онбординга — сессия сохраняется между запусками.
class SessionRepository {
  SessionRepository({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _storage async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<bool> isOnboardingComplete() async =>
      (await _storage).getBool(_keyOnboardingComplete) ?? false;

  Future<void> setOnboardingComplete(bool value) async {
    await (await _storage).setBool(_keyOnboardingComplete, value);
  }

  Future<int?> loadInitialNavIndex() async {
    final v = (await _storage).getInt(_keyInitialNavIndex);
    return v;
  }

  Future<void> saveInitialNavIndex(int? index) async {
    final prefs = await _storage;
    if (index == null) {
      await prefs.remove(_keyInitialNavIndex);
    } else {
      await prefs.setInt(_keyInitialNavIndex, index);
    }
  }

  Future<void> clearSession() async {
    final prefs = await _storage;
    await prefs.remove(_keyOnboardingComplete);
    await prefs.remove(_keyInitialNavIndex);
    await prefs.remove('logged_out_v1');
  }
}
