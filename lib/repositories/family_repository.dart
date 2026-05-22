import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/family_models.dart';
import '../services/invite_code_service.dart';

const String _keyFamiliesRegistry = 'families_registry_v1';
const String _keyDeviceUserId = 'device_user_id_v1';

/// Локальный реестр семей и приглашений (MVP без облака).
class FamilyRepository {
  FamilyRepository({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _storage async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<String> getOrCreateDeviceUserId() async {
    final prefs = await _storage;
    final existing = prefs.getString(_keyDeviceUserId);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = _newId('user');
    await prefs.setString(_keyDeviceUserId, id);
    return id;
  }

  Future<FamilyRecord?> getFamily(String familyId) async {
    final registry = await _loadRegistry();
    return registry.families[familyId];
  }

  /// Код приглашения, сохранённый в семье (дубль для восстановления в профиле).
  Future<String?> getStoredInviteCode(String familyId) async {
    final family = await getFamily(familyId);
    final code = family?.storedInviteCode;
    if (code == null || code.trim().isEmpty) return null;
    return code.trim();
  }

  /// Регулятор создаёт семью и код для атлета.
  Future<CreateFamilyWithInviteResult> createFamilyWithAthleteInvite({
    required String regulatorDisplayName,
  }) =>
      _createFamilyWithInvite(
        creatorUserId: _newId('user'),
        creatorDisplayName: regulatorDisplayName,
        createdBy: InviteTargetRole.regulator,
        inviteTarget: InviteTargetRole.athlete,
        fillRegulator: true,
      );

  /// Атлет создаёт семью и код для регулятора.
  Future<CreateFamilyWithInviteResult> createFamilyWithRegulatorInvite({
    required String athleteDisplayName,
  }) =>
      _createFamilyWithInvite(
        creatorUserId: _newId('user'),
        creatorDisplayName: athleteDisplayName,
        createdBy: InviteTargetRole.athlete,
        inviteTarget: InviteTargetRole.regulator,
        fillRegulator: false,
      );

  Future<CreateFamilyWithInviteResult> _createFamilyWithInvite({
    required String creatorUserId,
    required String creatorDisplayName,
    required InviteTargetRole createdBy,
    required InviteTargetRole inviteTarget,
    required bool fillRegulator,
  }) async {
    final familyId = _newId('family');
    final now = DateTime.now();
    final trimmed = creatorDisplayName.trim();

    final family = fillRegulator
        ? FamilyRecord(
            id: familyId,
            createdAtIso: now.toIso8601String(),
            regulatorUserId: creatorUserId,
            regulatorDisplayName: trimmed,
            createdBy: createdBy,
          )
        : FamilyRecord(
            id: familyId,
            createdAtIso: now.toIso8601String(),
            athleteUserId: creatorUserId,
            athleteDisplayName: trimmed,
            createdBy: createdBy,
          );

    final code = InviteCodeService.generate();
    await _saveInviteForFamily(
      family: family,
      plaintextCode: code,
      createdByUserId: creatorUserId,
      targetRole: inviteTarget,
      createdAt: now,
    );

    return CreateFamilyWithInviteResult(
      familyId: familyId,
      inviteCode: code,
      userId: creatorUserId,
      inviteTargetRole: inviteTarget,
    );
  }

  /// Активация кода (роль вводящего должна совпадать с [targetRole] приглашения).
  Future<RedeemInviteResult> redeemInvite({
    required String plaintextCode,
    required InviteTargetRole redeemerRole,
    required String displayName,
  }) async {
    if (!InviteCodeService.isValidFormat(plaintextCode)) {
      return RedeemInviteResult.fail(RedeemInviteFailure.invalidFormat);
    }
    final hash = InviteCodeService.hash(plaintextCode);
    final registry = await _loadRegistry();
    final invite = registry.invitesByHash[hash];
    if (invite == null) {
      return RedeemInviteResult.fail(RedeemInviteFailure.notFound);
    }
    final now = DateTime.now();
    if (invite.isUsed) {
      return RedeemInviteResult.fail(RedeemInviteFailure.alreadyUsed);
    }
    if (invite.targetRole != redeemerRole) {
      return RedeemInviteResult.fail(RedeemInviteFailure.wrongRole);
    }

    final family = registry.families[invite.familyId];
    if (family == null) {
      return RedeemInviteResult.fail(RedeemInviteFailure.notFound);
    }

    if (redeemerRole == InviteTargetRole.athlete && family.hasAthlete) {
      return RedeemInviteResult.fail(RedeemInviteFailure.familyFull);
    }
    if (redeemerRole == InviteTargetRole.regulator && family.hasRegulator) {
      return RedeemInviteResult.fail(RedeemInviteFailure.familyFull);
    }

    final memberUserId = _newId('user');
    final trimmed = displayName.trim();
    FamilyRecord updatedFamily;
    if (redeemerRole == InviteTargetRole.athlete) {
      updatedFamily = family.copyWith(
        athleteUserId: memberUserId,
        athleteDisplayName: trimmed,
      );
    } else {
      updatedFamily = family.copyWith(
        regulatorUserId: memberUserId,
        regulatorDisplayName: trimmed,
      );
    }
    if (updatedFamily.isComplete) {
      updatedFamily = updatedFamily.copyWith(
        storedInviteCode: null,
        pendingInviteTarget: null,
      );
    }

    final usedInvite = invite.markUsed(
      usedAtIso: now.toIso8601String(),
      usedByUserId: memberUserId,
    );

    final nextFamilies = Map<String, FamilyRecord>.from(registry.families)
      ..[family.id] = updatedFamily;
    final nextInvites = Map<String, FamilyInviteRecord>.from(registry.invitesByHash)
      ..[hash] = usedInvite;

    await _persistRegistry(
      _FamiliesRegistry(
        families: nextFamilies,
        invitesByHash: nextInvites,
      ),
    );

    return RedeemInviteResult.success(
      familyId: family.id,
      userId: memberUserId,
    );
  }

  /// @deprecated Используйте [redeemInvite].
  Future<RedeemInviteResult> redeemAthleteInvite({
    required String plaintextCode,
    required String athleteDisplayName,
  }) =>
      redeemInvite(
        plaintextCode: plaintextCode,
        redeemerRole: InviteTargetRole.athlete,
        displayName: athleteDisplayName,
      );

  /// @deprecated Используйте [redeemInvite].
  Future<RedeemInviteResult> redeemRegulatorInvite({
    required String plaintextCode,
    required String regulatorDisplayName,
  }) =>
      redeemInvite(
        plaintextCode: plaintextCode,
        redeemerRole: InviteTargetRole.regulator,
        displayName: regulatorDisplayName,
      );

  /// Новый код, пока вторая роль ещё не подключена.
  Future<String?> refreshInvite({
    required String familyId,
    required String memberUserId,
    required InviteTargetRole waitingForRole,
  }) async {
    final registry = await _loadRegistry();
    final family = registry.families[familyId];
    if (family == null) return null;

    if (waitingForRole == InviteTargetRole.athlete) {
      if (family.regulatorUserId != memberUserId || family.hasAthlete) {
        return null;
      }
    } else {
      if (family.athleteUserId != memberUserId || family.hasRegulator) {
        return null;
      }
    }

    final code = InviteCodeService.generate();
    await _saveInviteForFamily(
      family: family,
      plaintextCode: code,
      createdByUserId: memberUserId,
      targetRole: waitingForRole,
      createdAt: DateTime.now(),
      existingRegistry: registry,
    );
    return code;
  }

  /// @deprecated Используйте [refreshInvite].
  Future<String?> refreshAthleteInvite({
    required String familyId,
    required String regulatorUserId,
  }) =>
      refreshInvite(
        familyId: familyId,
        memberUserId: regulatorUserId,
        waitingForRole: InviteTargetRole.athlete,
      );

  Future<void> _saveInviteForFamily({
    required FamilyRecord family,
    required String plaintextCode,
    required String createdByUserId,
    required InviteTargetRole targetRole,
    required DateTime createdAt,
    _FamiliesRegistry? existingRegistry,
  }) async {
    final registry = existingRegistry ?? await _loadRegistry();
    final invite = FamilyInviteRecord(
      codeHash: InviteCodeService.hash(plaintextCode),
      familyId: family.id,
      createdAtIso: createdAt.toIso8601String(),
      expiresAtIso: '',
      createdByUserId: createdByUserId,
      targetRole: targetRole,
    );

    final familyWithCode = family.copyWith(
      storedInviteCode: plaintextCode,
      pendingInviteTarget: targetRole,
    );

    final nextFamilies = Map<String, FamilyRecord>.from(registry.families)
      ..[family.id] = familyWithCode;
    final nextInvites = Map<String, FamilyInviteRecord>.from(registry.invitesByHash)
      ..[invite.codeHash] = invite;

    await _persistRegistry(
      _FamiliesRegistry(
        families: nextFamilies,
        invitesByHash: nextInvites,
      ),
    );
  }

  Future<_FamiliesRegistry> _loadRegistry() async {
    final raw = (await _storage).getString(_keyFamiliesRegistry);
    if (raw == null || raw.isEmpty) {
      return const _FamiliesRegistry(families: {}, invitesByHash: {});
    }
    try {
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final familiesRaw = map['families'] as Map<String, dynamic>? ?? {};
      final invitesRaw = map['invitesByHash'] as Map<String, dynamic>? ?? {};
      final families = <String, FamilyRecord>{};
      for (final e in familiesRaw.entries) {
        families[e.key] = FamilyRecord.fromJson(
          Map<String, dynamic>.from(e.value as Map),
        );
      }
      final invites = <String, FamilyInviteRecord>{};
      for (final e in invitesRaw.entries) {
        invites[e.key] = FamilyInviteRecord.fromJson(
          Map<String, dynamic>.from(e.value as Map),
        );
      }
      return _FamiliesRegistry(families: families, invitesByHash: invites);
    } catch (_) {
      return const _FamiliesRegistry(families: {}, invitesByHash: {});
    }
  }

  Future<void> _persistRegistry(_FamiliesRegistry registry) async {
    await (await _storage).setString(
      _keyFamiliesRegistry,
      jsonEncode({
        'families': {
          for (final e in registry.families.entries) e.key: e.value.toJson(),
        },
        'invitesByHash': {
          for (final e in registry.invitesByHash.entries)
            e.key: e.value.toJson(),
        },
      }),
    );
  }

  static String _newId(String prefix) {
    final micros = DateTime.now().microsecondsSinceEpoch;
    return '${prefix}_$micros';
  }
}

class _FamiliesRegistry {
  const _FamiliesRegistry({
    required this.families,
    required this.invitesByHash,
  });

  final Map<String, FamilyRecord> families;
  final Map<String, FamilyInviteRecord> invitesByHash;
}
