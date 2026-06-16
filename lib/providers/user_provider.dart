import 'package:flutter/foundation.dart';

import '../config/app_environment.dart';
import '../models/user_profile.dart';
import '../repositories/dev_account_repository.dart';
import '../repositories/family_repository.dart';
import '../repositories/session_repository.dart';
import '../repositories/user_repository.dart';
import '../notifications/silence_reactivation_scheduler.dart';
import '../services/sync/remote_sync_client.dart';

class UserProvider with ChangeNotifier {
  UserProvider({
    UserRepository? repository,
    SessionRepository? sessionRepository,
    DevAccountRepository? devAccountRepository,
    FamilyRepository? familyRepository,
  })  : _repository = repository ?? UserRepository(),
        _session = sessionRepository ?? SessionRepository(),
        _devAccounts = devAccountRepository ?? DevAccountRepository(),
        _families = familyRepository ?? FamilyRepository();

  final UserRepository _repository;
  final SessionRepository _session;
  final DevAccountRepository _devAccounts;
  final FamilyRepository _families;

  UserProfile? _profile;
  bool _loading = true;
  bool _sessionComplete = false;
  int? _initialNavIndex;

  UserProfile? get profile => _profile;
  bool get loading => _loading;
  int? get initialNavIndex => _initialNavIndex;

  bool get isOnboarded => _sessionComplete && _profile != null;

  Future<void> load() async {
    _loading = true;
    notifyListeners();

    _sessionComplete = await _session.isOnboardingComplete();
    _initialNavIndex = await _session.loadInitialNavIndex();

    if (!_sessionComplete) {
      _profile = null;
    } else {
      _profile = await _loadSavedProfile();
      if (_profile == null) {
        await _session.setOnboardingComplete(false);
        _sessionComplete = false;
      }
    }

    _loading = false;
    notifyListeners();
  }

  Future<void> completeOnboarding(
    UserProfile profile, {
    bool openScheduleTab = false,
  }) async {
    if (!profile.isLinkedToFamily || profile.userId.isEmpty) {
      throw StateError(
        'Нельзя завершить онбординг без связки семьи (familyId + userId).',
      );
    }

    final resolved = await _syncInviteCodeFromFamily(profile);
    final withActivity = _ensureMeaningfulActionBaseline(resolved);
    await _persistProfile(withActivity);
    try {
      await NoopRemoteSyncClient().pushUserProfile(
        userId: withActivity.userId,
        profileJson: withActivity.toJson(),
      );
    } catch (_) {}

    await _session.setOnboardingComplete(true);
    await _session.saveInitialNavIndex(openScheduleTab ? 1 : null);

    _profile = withActivity;
    _sessionComplete = true;
    _initialNavIndex = openScheduleTab ? 1 : null;
    notifyListeners();
  }

  /// Целевое действие: сброс таймера «24 часа молчания».
  Future<void> recordMeaningfulAction() async {
    if (_profile == null) return;
    final nowIso = DateTime.now().toIso8601String();
    final updated = _profile!.copyWith(lastMeaningfulActionAtIso: nowIso);
    _profile = updated;
    notifyListeners();
    await _persistProfile(updated);
  }

  /// Базовая отметка активности для уже онбордившихся пользователей.
  Future<void> ensureMeaningfulActionBaseline() async {
    if (_profile == null) return;
    final updated = _ensureMeaningfulActionBaseline(_profile!);
    if (updated.lastMeaningfulActionAtIso == _profile!.lastMeaningfulActionAtIso) {
      return;
    }
    await _persistProfile(updated);
    _profile = updated;
    notifyListeners();
  }

  /// Catch-up: один push за период бездействия, если прошло ≥ 24 ч.
  Future<void> catchUpSilenceReactivationIfDue({
    required String companionId,
    required bool isRegulator,
  }) async {
    if (_profile == null) return;
    final lastAction = _profile!.lastMeaningfulActionAt;
    if (lastAction == null) return;

    final shouldSend = SilenceReactivationScheduler.shouldSendCatchUp(
      lastMeaningfulActionAt: lastAction,
      lastSilenceReactivationPushAt: _profile!.lastSilenceReactivationPushAt,
    );
    if (!shouldSend) return;

    await SilenceReactivationScheduler.showNow(
      companionId: companionId,
      isRegulator: isRegulator,
    );

    final updated = _profile!.copyWith(
      lastSilenceReactivationPushAtIso: DateTime.now().toIso8601String(),
    );
    await _persistProfile(updated);
    _profile = updated;
    notifyListeners();
  }

  Future<void> updateProfile(UserProfile profile) async {
    if (!profile.isLinkedToFamily) return;
    await _persistProfile(profile);
    if (_profile?.userId == profile.userId) {
      _profile = profile;
      notifyListeners();
    }
  }

  Future<void> activateDevAccount(String userId) async {
    if (!AppConfig.isDev) return;
    final accounts = await _devAccounts.listAccounts();
    UserProfile? match;
    for (final a in accounts) {
      if (a.userId == userId) {
        match = a;
        break;
      }
    }
    if (match == null) return;
    await _devAccounts.activateAccount(userId);
    final synced = await _syncInviteCodeFromFamily(match);
    await _persistProfile(synced);
    await _session.setOnboardingComplete(true);
    _profile = synced;
    _sessionComplete = true;
    _initialNavIndex = await _session.loadInitialNavIndex();
    notifyListeners();
  }

  Future<void> startNewDevOnboarding() async {
    if (!AppConfig.isDev) return;
    await _session.setOnboardingComplete(false);
    await _devAccounts.clearActive();
    _profile = null;
    _sessionComplete = false;
    _initialNavIndex = null;
    notifyListeners();
  }

  Future<void> signOut({bool clearLocalSafe = false}) async {
    await _session.setOnboardingComplete(false);
    await _session.saveInitialNavIndex(null);
    _profile = null;
    _sessionComplete = false;
    _initialNavIndex = null;
    notifyListeners();
    await load();
  }

  Future<void> deleteDevAccount(String userId) async {
    if (!AppConfig.isDev) return;
    final wasActive = _profile?.userId == userId;
    await _devAccounts.removeAccount(userId);
    if (!wasActive) {
      notifyListeners();
      return;
    }
    final remaining = await _devAccounts.listAccounts();
    if (remaining.isEmpty) {
      await _repository.clearProfile();
      await _session.setOnboardingComplete(false);
      await _devAccounts.clearActive();
      _profile = null;
      _sessionComplete = false;
      notifyListeners();
      return;
    }
    await activateDevAccount(remaining.first.userId);
  }

  /// Текущий аккаунт всегда в [user_profile]. Dev-список — только для переключения в dev.
  Future<void> _persistProfile(UserProfile profile) async {
    await _repository.saveProfile(profile);
    if (AppConfig.isDev) {
      await _devAccounts.saveAccount(profile);
    }
  }

  Future<UserProfile?> _loadSavedProfile() async {
    var profile = await _repository.loadProfile();

    if (profile == null || !profile.isLinkedToFamily) {
      profile = await _recoverProfileFromDevStore();
      if (profile != null) {
        await _repository.saveProfile(profile);
      }
    }

    if (profile == null || !profile.isLinkedToFamily) return null;
    return _syncInviteCodeFromFamily(profile);
  }

  /// Старые dev-аккаунты или смена APP_ENV: подтянуть в единый [user_profile].
  Future<UserProfile?> _recoverProfileFromDevStore() async {
    final active = await _devAccounts.loadActiveProfile();
    if (active != null && active.isLinkedToFamily) return active;

    final accounts = await _devAccounts.listAccounts();
    for (final a in accounts) {
      if (a.isLinkedToFamily) {
        if (AppConfig.isDev) {
          await _devAccounts.activateAccount(a.userId);
        }
        return a;
      }
    }
    return null;
  }

  Future<UserProfile> _syncInviteCodeFromFamily(UserProfile profile) async {
    final stored = await _families.getStoredInviteCode(profile.familyId);
    if (stored == null) return profile;
    final current = profile.lastInviteCode?.trim() ?? '';
    if (current == stored) return profile;
    if (current.isEmpty || stored.isNotEmpty) {
      final updated = profile.copyWith(lastInviteCode: stored);
      await _persistProfile(updated);
      return updated;
    }
    return profile;
  }

  UserProfile _ensureMeaningfulActionBaseline(UserProfile profile) {
    if (profile.lastMeaningfulActionAtIso != null &&
        profile.lastMeaningfulActionAtIso!.isNotEmpty) {
      return profile;
    }
    return profile.copyWith(
      lastMeaningfulActionAtIso: DateTime.now().toIso8601String(),
    );
  }
}
