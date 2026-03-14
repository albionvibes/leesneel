import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

const String _keyProfile = 'user_profile';

/// Сохранение и загрузка профиля пользователя (после онбординга).
class UserRepository {
  UserRepository({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _storage async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<UserProfile?> loadProfile() async {
    final json = (await _storage).getString(_keyProfile);
    if (json == null) return null;
    try {
      return UserProfile.fromJson(
        Map<String, dynamic>.from(jsonDecode(json) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    await (await _storage).setString(
      _keyProfile,
      jsonEncode(profile.toJson()),
    );
  }

  Future<void> clearProfile() async {
    await (await _storage).remove(_keyProfile);
  }
}
