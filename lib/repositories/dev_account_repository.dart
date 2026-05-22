import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

const String _keyDevAccounts = 'dev_accounts_v1';
const String _keyDevActiveId = 'dev_active_account_id_v1';

class DevAccountRepository {
  DevAccountRepository({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _storage async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<List<UserProfile>> listAccounts() async {
    final raw = (await _storage).getString(_keyDevAccounts);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final out = <UserProfile>[];
      for (final e in list) {
        final p = UserProfile.tryFromJson(
          Map<String, dynamic>.from(e as Map),
        );
        if (p != null) out.add(p);
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  Future<UserProfile?> loadActiveProfile() async {
    final activeId = (await _storage).getString(_keyDevActiveId);
    if (activeId == null || activeId.isEmpty) return null;
    final accounts = await listAccounts();
    for (final a in accounts) {
      if (a.userId == activeId) return a;
    }
    return null;
  }

  Future<void> saveAccount(UserProfile profile) async {
    final accounts = await listAccounts();
    final next = <UserProfile>[
      for (final a in accounts)
        if (a.userId != profile.userId) a,
      profile,
    ];
    await (await _storage).setString(
      _keyDevAccounts,
      jsonEncode(next.map((e) => e.toJson()).toList()),
    );
    await (await _storage).setString(_keyDevActiveId, profile.userId);
  }

  Future<void> activateAccount(String userId) async {
    await (await _storage).setString(_keyDevActiveId, userId);
  }

  Future<void> removeAccount(String userId) async {
    final accounts = await listAccounts();
    final next = accounts.where((a) => a.userId != userId).toList();
    await (await _storage).setString(
      _keyDevAccounts,
      jsonEncode(next.map((e) => e.toJson()).toList()),
    );
    final active = (await _storage).getString(_keyDevActiveId);
    if (active == userId) {
      await (await _storage).remove(_keyDevActiveId);
    }
  }

  Future<void> clearActive() async {
    await (await _storage).remove(_keyDevActiveId);
  }

  Future<void> clearAll() async {
    final prefs = await _storage;
    await prefs.remove(_keyDevAccounts);
    await prefs.remove(_keyDevActiveId);
  }
}
