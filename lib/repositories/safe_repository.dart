import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';

const String _legacyKeySafeDashboard = 'safe_dashboard';
const String _legacyKeyDepositCategories = 'safe_deposit_categories';

/// Загрузка и сохранение данных сейфа, привязанных к [familyId].
class SafeRepository {
  SafeRepository({SharedPreferences? prefs, this.familyId})
      : _prefs = prefs;

  final String? familyId;
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _storage async =>
      _prefs ??= await SharedPreferences.getInstance();

  String get _dashboardKey =>
      familyId != null && familyId!.isNotEmpty
          ? 'safe_dashboard_$familyId'
          : _legacyKeySafeDashboard;

  String get _categoriesKey =>
      familyId != null && familyId!.isNotEmpty
          ? 'safe_deposit_categories_$familyId'
          : _legacyKeyDepositCategories;

  Future<SafeDashboardData> load() async {
    final prefs = await _storage;
    SafeDashboardData data = SafeDashboardData();

    var dashboardJson = prefs.getString(_dashboardKey);
    var categoriesJson = prefs.getString(_categoriesKey);

    // Миграция: перенос legacy-ключей в семейные при первом load с familyId.
    if (familyId != null &&
        familyId!.isNotEmpty &&
        dashboardJson == null &&
        categoriesJson == null) {
      final legacyDash = prefs.getString(_legacyKeySafeDashboard);
      final legacyCats = prefs.getString(_legacyKeyDepositCategories);
      if (legacyDash != null || legacyCats != null) {
        if (legacyDash != null) {
          await prefs.setString(_dashboardKey, legacyDash);
          dashboardJson = legacyDash;
        }
        if (legacyCats != null) {
          await prefs.setString(_categoriesKey, legacyCats);
          categoriesJson = legacyCats;
        }
      }
    }

    if (dashboardJson != null) {
      try {
        data = SafeDashboardData.fromJson(
          Map<String, dynamic>.from(jsonDecode(dashboardJson) as Map),
        );
      } catch (_) {}
    }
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
    await prefs.setString(_dashboardKey, jsonEncode(data.toJson()));
    await prefs.setString(
      _categoriesKey,
      jsonEncode(data.depositCategories.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearAll({bool includeLegacy = false}) async {
    final prefs = await _storage;
    await prefs.remove(_dashboardKey);
    await prefs.remove(_categoriesKey);
    if (includeLegacy) {
      await prefs.remove(_legacyKeySafeDashboard);
      await prefs.remove(_legacyKeyDepositCategories);
    }
  }
}
