import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';

/// Ключи для key-value хранилища на устройстве.
const String _keySafeDashboard = 'safe_dashboard';
const String _keyDepositCategories = 'safe_deposit_categories';

/// Загрузка и сохранение данных дашборда сейфа в формате ключ-значение на диске.
class SafeRepository {
  SafeRepository({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _storage async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<SafeDashboardData> load() async {
    final prefs = await _storage;
    SafeDashboardData data = const SafeDashboardData();
    final dashboardJson = prefs.getString(_keySafeDashboard);
    if (dashboardJson != null) {
      try {
        data = SafeDashboardData.fromJson(
          Map<String, dynamic>.from(jsonDecode(dashboardJson) as Map),
        );
      } catch (_) {}
    }
    final categoriesJson = prefs.getString(_keyDepositCategories);
    if (categoriesJson != null && categoriesJson.isNotEmpty) {
      try {
        final list = jsonDecode(categoriesJson) as List<dynamic>?;
        if (list != null && list.isNotEmpty) {
          final categories = list
              .map(
                (e) => DepositCategory.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList();
          data = data.copyWith(
            depositCategories: categories,
            contributionCostConfigured: true,
          );
        }
      } catch (_) {}
    }
    return data;
  }

  Future<void> save(SafeDashboardData data) async {
    final prefs = await _storage;
    await prefs.setString(_keySafeDashboard, jsonEncode(data.toJson()));
    await prefs.setString(
      _keyDepositCategories,
      jsonEncode(data.depositCategories.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearAll() async {
    final prefs = await _storage;
    await prefs.remove(_keySafeDashboard);
    await prefs.remove(_keyDepositCategories);
  }
}
