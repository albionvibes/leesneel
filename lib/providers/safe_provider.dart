import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' show join;
import 'package:path_provider/path_provider.dart';

import '../data/deposit_categories.dart';
import '../models/safe_dashboard_data.dart';
import '../notifications/audit_overdue_scheduler.dart';
import '../notifications/companion_notification_copy.dart';
import '../notifications/contract_activated_scheduler.dart';
import '../notifications/contract_request_rejected_scheduler.dart';
import '../notifications/contract_request_scheduler.dart';
import '../notifications/contribution_approved_scheduler.dart';
import '../notifications/contribution_rejected_scheduler.dart';
import '../notifications/daily_summary_scheduler.dart';
import '../notifications/new_audit_reminder_scheduler.dart';
import '../notifications/market_goal_reminder_scheduler.dart';
import '../notifications/pro_threshold_scheduler.dart';
import '../notifications/reward_claim_approved_scheduler.dart';
import '../notifications/reward_claim_rejected_scheduler.dart';
import '../notifications/reward_claim_request_scheduler.dart';
import '../notifications/streak_risk_scheduler.dart';
import '../notifications/yesterday_completion_stats.dart';
import '../repositories/safe_repository.dart';

/// Результат попытки Регулятора подтвердить заявку на получение награды.
enum RewardClaimConfirmOutcome {
  /// Подтверждено: баланс списан, контракт снят с рынка.
  approved,

  /// Заблокировано: баланс атлета упал ниже цены с момента заявки.
  /// Заявка остаётся pending - можно попробовать подтвердить снова позже.
  insufficientFunds,

  /// Заявка или контракт не найдены (например контракт уже удалён).
  notFound,
}

/// Данные вкладки «Сейф». Загружаются при старте; обновляются при действиях пользователя.
class SafeProvider with ChangeNotifier {
  SafeProvider({
    SafeRepository? repository,
    String? familyId,
    void Function()? onMeaningfulAction,
  }) : _repository = repository ?? SafeRepository(familyId: familyId),
       _onMeaningfulAction = onMeaningfulAction;

  final SafeRepository _repository;
  final void Function()? _onMeaningfulAction;

  SafeDashboardData _data = SafeDashboardData();
  bool _loading = true;

  SafeDashboardData get data => _data;
  bool get loading => _loading;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    final loaded = await _repository.load();
    final reconciled = _normalizeScheduleData(_reconcileDailyState(loaded));
    if (!_sameDashboardState(loaded, reconciled)) {
      _data = reconciled;
      await _repository.save(_data);
    } else {
      _data = reconciled;
    }
    _loading = false;
    notifyListeners();
  }

  /// Реально начислить вклад после аппрува регулятором.
  /// Возвращает начисленную сумму (с учетом бонуса PRO >= 90%).
  Future<int> approveContribution({
    required int baseRewardNc,
    bool decrementPending = true,
  }) async {
    final normalized = _reconcileDailyState(_data);
    final reward = effectiveRewardForContribution(
      baseRewardNc,
      data: normalized,
    );
    final now = DateTime.now();
    final today = _dateOnly(now);
    final lastApproved = _parseIsoDate(
      normalized.lastApprovedContributionDateIso,
    );
    final daysSince = lastApproved == null
        ? null
        : _daysBetween(lastApproved, today);
    final alreadyApprovedToday = daysSince == 0;
    final shouldContinueStreak = daysSince == null || daysSince <= 2;
    final nextStreak = alreadyApprovedToday
        ? normalized.streakDays
        : (shouldContinueStreak ? normalized.streakDays + 1 : 1);
    final nextPending = decrementPending
        ? math.max(0, normalized.pendingDepositsCount - 1)
        : normalized.pendingDepositsCount;
    _data = normalized.copyWith(
      balanceNc: normalized.balanceNc + reward,
      streakDays: nextStreak,
      proPercent: (normalized.proPercent + 0.02).clamp(0.0, 1.0),
      pendingDepositsCount: nextPending,
      lastApprovedContributionDateIso: _isoDate(today),
      lastTwoDayMissPenaltyAnchorDateIso: null,
    );
    await _repository.save(_data);
    notifyListeners();
    return reward;
  }

  /// Атлет: запросить получение уже одобренной награды с рынка. Баланс НЕ
  /// списывается и контракт НЕ убирается с рынка сразу - это происходит
  /// только после подтверждения Регулятора (см. [confirmRewardClaim]).
  /// Возвращает `false`, если контракт не найден/не одобрен, или баланса не
  /// хватает уже сейчас (в этом случае заявка не создаётся вовсе - действует
  /// прежнее сообщение о нехватке Монет Нила). Повторный вызов для уже
  /// запрошенной награды не создаёт дубликат заявки.
  Future<bool> requestRewardClaim(int index) async {
    final normalized = _reconcileDailyState(_data);
    final list = normalized.smartContracts;
    if (index < 0 || index >= list.length) return false;
    final contract = list[index];
    if (!contract.approvedOnMarket) return false;
    final cost = effectiveMarketCost(contract.targetCoins, data: normalized);
    if (normalized.balanceNc < cost) return false;

    final key = _activeContractKey(contract);
    final alreadyPending = normalized.rewardClaimRequests.any(
      (r) => r.isPending && r.contractKey == key,
    );
    if (alreadyPending) return true;

    final request = RewardClaimRequest(
      contractKey: key,
      contractTitle: contract.title,
      requestedAtIso: DateTime.now().toIso8601String(),
    );
    _data = normalized.copyWith(
      rewardClaimRequests: [...normalized.rewardClaimRequests, request],
      lastMarketGoalActionAtIso: DateTime.now().toIso8601String(),
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Есть ли уже заявка на получение этой награды, ожидающая решения Регулятора.
  bool hasPendingRewardClaim(SmartContractGoal contract) {
    final key = _activeContractKey(contract);
    return _data.rewardClaimRequests.any(
      (r) => r.isPending && r.contractKey == key,
    );
  }

  /// Регулятор: подтвердить заявку на получение награды. Списание баланса и
  /// снятие контракта с рынка происходят именно в этот момент, не раньше.
  /// Если баланс атлета упал ниже актуальной цены с момента заявки (успел
  /// потратить монеты на что-то другое) - подтверждение блокируется
  /// ([RewardClaimConfirmOutcome.insufficientFunds]), заявка остаётся pending
  /// для повторной попытки, когда баланс восстановится.
  Future<({RewardClaimConfirmOutcome outcome, int? spent})> confirmRewardClaim({
    required String contractKey,
  }) async {
    final normalized = _reconcileDailyState(_data);
    final requests = normalized.rewardClaimRequests;
    final requestIndex = requests.indexWhere(
      (r) => r.isPending && r.contractKey == contractKey,
    );
    if (requestIndex < 0) {
      return (outcome: RewardClaimConfirmOutcome.notFound, spent: null);
    }

    final contracts = normalized.smartContracts;
    final contractIndex = contracts.indexWhere(
      (c) => _activeContractKey(c) == contractKey,
    );
    if (contractIndex < 0) {
      return (outcome: RewardClaimConfirmOutcome.notFound, spent: null);
    }

    final contract = contracts[contractIndex];
    final cost = effectiveMarketCost(contract.targetCoins, data: normalized);
    if (normalized.balanceNc < cost) {
      return (outcome: RewardClaimConfirmOutcome.insufficientFunds, spent: null);
    }

    final nextContracts = [...contracts]..removeAt(contractIndex);
    final pendingRequest = requests[requestIndex];
    final nextRequests = [...requests];
    nextRequests[requestIndex] = RewardClaimRequest(
      contractKey: pendingRequest.contractKey,
      contractTitle: pendingRequest.contractTitle,
      requestedAtIso: pendingRequest.requestedAtIso,
      status: RewardClaimStatus.approved,
      decidedAtIso: DateTime.now().toIso8601String(),
      spentCoins: cost,
    );

    _data = normalized.copyWith(
      balanceNc: normalized.balanceNc - cost,
      smartContracts: nextContracts,
      contractsCount: nextContracts.length,
      rewardClaimRequests: nextRequests,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return (outcome: RewardClaimConfirmOutcome.approved, spent: cost);
  }

  /// Регулятор: отклонить заявку на получение награды. Ничего не списывается,
  /// контракт остаётся на рынке - атлет может запросить снова в любой момент.
  Future<bool> rejectRewardClaim({required String contractKey}) async {
    final normalized = _reconcileDailyState(_data);
    final requests = normalized.rewardClaimRequests;
    final requestIndex = requests.indexWhere(
      (r) => r.isPending && r.contractKey == contractKey,
    );
    if (requestIndex < 0) return false;

    final pendingRequest = requests[requestIndex];
    final nextRequests = [...requests];
    nextRequests[requestIndex] = RewardClaimRequest(
      contractKey: pendingRequest.contractKey,
      contractTitle: pendingRequest.contractTitle,
      requestedAtIso: pendingRequest.requestedAtIso,
      status: RewardClaimStatus.rejected,
      decidedAtIso: DateTime.now().toIso8601String(),
    );

    _data = normalized.copyWith(rewardClaimRequests: nextRequests);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Удалить контракт с рынка без покупки (доступно атлету и регулятору).
  /// Возвращает `true`, если контракт успешно удален.
  Future<bool> removeMarketContractAt(int index) async {
    final normalized = _reconcileDailyState(_data);
    final list = normalized.smartContracts;
    if (index < 0 || index >= list.length) return false;
    final next = [...list]..removeAt(index);
    _data = normalized.copyWith(smartContracts: next, contractsCount: next.length);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Отредактировать уже добавленный на рынок контракт (название/цена/медиа),
  /// сохраняя его текущий статус одобрения и накопленный прогресс.
  /// Возвращает `true`, если контракт найден и обновлён.
  Future<bool> updateSmartContractAt(
    int index, {
    required String title,
    required int targetCoins,
    String? imagePath,
    String? sportEmoji,
  }) async {
    final normalized = _reconcileDailyState(_data);
    final list = normalized.smartContracts;
    if (index < 0 || index >= list.length) return false;
    final contract = list[index];
    final next = [...list];
    next[index] = SmartContractGoal(
      title: title,
      currentCoins: contract.currentCoins,
      targetCoins: targetCoins,
      iconDataName: contract.iconDataName,
      imagePath: imagePath,
      sportEmoji: sportEmoji,
      approvedOnMarket: contract.approvedOnMarket,
    );
    _data = normalized.copyWith(smartContracts: next);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  int effectiveMarketCost(int baseCostNc, {SafeDashboardData? data}) {
    final source = data ?? _data;
    final discountMultiplier = source.proPercent >= 0.8 ? 0.75 : 1.0;
    return (baseCostNc * discountMultiplier).round();
  }

  int effectiveRewardForContribution(
    int baseRewardNc, {
    SafeDashboardData? data,
  }) {
    final source = data ?? _data;
    final bonusMultiplier = source.proPercent >= 0.9 ? 1.25 : 1.0;
    return (baseRewardNc * bonusMultiplier).round();
  }

  Future<void> setContributionCostConfigured(bool value) async {
    _data = _data.copyWith(contributionCostConfigured: value);
    await _repository.save(_data);
    notifyListeners();
  }

  /// Сохранить настройки стоимости вкладов (категории и подкатегории). Данные общие для родителя и ребёнка.
  Future<void> setDepositCategories(List<DepositCategory> categories) async {
    final normalizedCategories = _normalizeDepositCategories(categories);
    _data = _data.copyWith(
      depositCategories: normalizedCategories,
      contributionCostConfigured: true,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
  }

  Future<void> setScheduleConfigured(bool value) async {
    _data = _data.copyWith(scheduleConfigured: value);
    await _repository.save(_data);
    notifyListeners();
  }

  /// Сохранить события графика вкладов.
  Future<void> setScheduleEvents(List<SafeScheduleEvent> events) async {
    final categories = _data.depositCategories.isNotEmpty
        ? _data.depositCategories
        : defaultDepositCategories;
    final normalizedEvents = _normalizeScheduleEvents(events, categories);
    final validKeys = _validScheduleSlotKeys(normalizedEvents);
    final oldKeys = _data.scheduleSlotPhotoUploadedKeys.toSet();
    final pruned = _data.scheduleSlotPhotoUploadedKeys.where((key) {
      return _isValidPendingSlotKey(
        pendingKey: key,
        validScheduleKeys: validKeys,
        categories: categories,
      );
    }).toList();
    final dropped = oldKeys.difference(pruned.toSet());
    for (final k in dropped) {
      await _deleteProofFile(_data.scheduleSlotProofPhotoPaths[k]);
    }
    final nextPaths = Map<String, String>.from(
      _data.scheduleSlotProofPhotoPaths,
    );
    for (final k in dropped) {
      nextPaths.remove(k);
    }
    _data = _data.copyWith(
      scheduleEvents: normalizedEvents,
      scheduleConfigured: normalizedEvents.isNotEmpty,
      scheduleSlotPhotoUploadedKeys: pruned,
      scheduleSlotProofPhotoPaths: nextPaths,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
  }

  static Set<String> _validScheduleSlotKeys(List<SafeScheduleEvent> events) {
    final out = <String>{};
    for (final e in events) {
      for (final d in e.dayIndices) {
        if (d >= 0 && d <= 6) out.add(e.scheduleSlotKey(d));
      }
    }
    return out;
  }

  String? _firstPendingKeyForSlot(String slotBaseKey) {
    for (final pendingKey in _data.scheduleSlotPhotoUploadedKeys) {
      if (_pendingKeyMatchesSlot(pendingKey, slotBaseKey)) return pendingKey;
    }
    return null;
  }

  static String _buildPendingSlotKey(String slotBaseKey, DateTime submittedAt) {
    return '$slotBaseKey\x1f${submittedAt.microsecondsSinceEpoch}';
  }

  static bool _pendingKeyMatchesSlot(String pendingKey, String slotBaseKey) {
    return pendingKey == slotBaseKey ||
        _baseScheduleSlotKeyFromPendingKey(pendingKey) == slotBaseKey;
  }

  static String _baseScheduleSlotKeyFromPendingKey(String pendingKey) {
    final parts = pendingKey.split('\x1f');
    if (parts.length < 7) return pendingKey;
    if (_isoDayPattern.hasMatch(parts.last) ||
        int.tryParse(parts.last) != null) {
      return parts.sublist(0, parts.length - 1).join('\x1f');
    }
    return pendingKey;
  }

  static bool _isValidPendingSlotKey({
    required String pendingKey,
    required Set<String> validScheduleKeys,
    required List<DepositCategory> categories,
  }) {
    final baseKey = _baseScheduleSlotKeyFromPendingKey(pendingKey);
    if (validScheduleKeys.contains(baseKey)) return true;
    return _isAlwaysActiveSubcategorySlotKey(baseKey, categories);
  }

  static bool _isAlwaysActiveSubcategorySlotKey(
    String slotBaseKey,
    List<DepositCategory> categories,
  ) {
    final parts = slotBaseKey.split('\x1f');
    if (parts.length != 6) return false;
    final categoryId = resolveScheduleEventCategoryId(
      categories,
      rawCategoryId: parts[0],
      subcategoryTitle: parts[1],
    );
    final hour = int.tryParse(parts[2]);
    final minute = int.tryParse(parts[3]);
    final reward = int.tryParse(parts[4]);
    final day = int.tryParse(parts[5]);
    if (hour != 0 || minute != 0 || reward == null || day == null) return false;
    if (day < 0 || day > 6) return false;
    for (final category in categories) {
      if (category.id != categoryId) continue;
      return category.subcategories.any(
        (sub) =>
            sub.active &&
            sub.title.trim() == parts[1].trim() &&
            sub.costMH == reward,
      );
    }
    return false;
  }

  static String? _submittedAtIsoFromPendingKey(String pendingKey) {
    final parts = pendingKey.split('\x1f');
    if (parts.length < 7) return null;
    final suffix = parts.last;
    if (_isoDayPattern.hasMatch(suffix)) return suffix;
    final micros = int.tryParse(suffix);
    if (micros == null) return null;
    return DateTime.fromMicrosecondsSinceEpoch(micros).toIso8601String();
  }

  static final RegExp _isoDayPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Атлет отправил фото по слоту — регулятор видит слот в аудите.
  /// [proofImagePath] — выбранный файл; копируется в каталог приложения, путь хранится до решения аудита.
  /// Возвращает `true`, если вклад поставлен в очередь на подтверждение (новый ключ).
  Future<bool> markScheduleSlotPhotoUploaded(
    SafeScheduleEvent event,
    int dayIndex, {
    required String proofImagePath,
  }) async {
    final stored =
        _findScheduleEventForSlot(event, dayIndex) ??
        _buildAdHocSlotEvent(event, dayIndex);
    final baseKey = stored.scheduleSlotKey(dayIndex);
    final key = _buildPendingSlotKey(baseKey, DateTime.now());
    if (_data.scheduleSlotPhotoUploadedKeys.contains(key)) return false;
    final dest = await _persistProofPhotoCopy(
      slotKey: key,
      sourcePath: proofImagePath,
    );
    if (dest == null) return false;
    final nextPaths = Map<String, String>.from(
      _data.scheduleSlotProofPhotoPaths,
    )..[key] = dest;
    _data = _data.copyWith(
      scheduleSlotPhotoUploadedKeys: [
        ..._data.scheduleSlotPhotoUploadedKeys,
        key,
      ],
      scheduleSlotProofPhotoPaths: nextPaths,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Подтвердить вклад по конкретному слоту календаря:
  /// удалить его из очереди аудита и начислить награду.
  Future<int?> approveUploadedScheduleSlot(
    SafeScheduleEvent event,
    int dayIndex,
  ) async {
    final stored =
        _findScheduleEventForSlot(event, dayIndex) ??
        _buildAdHocSlotEvent(event, dayIndex);
    final baseKey = stored.scheduleSlotKey(dayIndex);
    final key = _firstPendingKeyForSlot(baseKey);
    if (key == null) return null;
    final proofPath = _data.scheduleSlotProofPhotoPaths[key];
    await _deleteProofFile(proofPath);
    final photoPaths = Map<String, String>.from(
      _data.scheduleSlotProofPhotoPaths,
    )..remove(key);
    final remaining = [..._data.scheduleSlotPhotoUploadedKeys]..remove(key);
    _data = _data.copyWith(
      scheduleSlotPhotoUploadedKeys: remaining,
      scheduleSlotProofPhotoPaths: photoPaths,
    );
    _appendAuditHistoryEntry(
      event: stored,
      dayIndex: dayIndex,
      submittedAtIso: _submittedAtIsoFromPendingKey(key),
      decision: AuditDecision.approved,
    );
    final rewarded = await approveContribution(
      baseRewardNc: stored.rewardMH,
      decrementPending: true,
    );
    _notifyMeaningfulAction();
    return rewarded;
  }

  /// Отклонить вклад по слоту: убрать из текущего аудита и вернуть атлету на доработку.
  Future<bool> rejectUploadedScheduleSlot(
    SafeScheduleEvent event,
    int dayIndex,
  ) async {
    final stored =
        _findScheduleEventForSlot(event, dayIndex) ??
        _buildAdHocSlotEvent(event, dayIndex);
    final baseKey = stored.scheduleSlotKey(dayIndex);
    final key = _firstPendingKeyForSlot(baseKey);
    if (key == null) return false;
    final proofPath = _data.scheduleSlotProofPhotoPaths[key];
    await _deleteProofFile(proofPath);
    final photoPaths = Map<String, String>.from(
      _data.scheduleSlotProofPhotoPaths,
    )..remove(key);
    final remaining = [..._data.scheduleSlotPhotoUploadedKeys]..remove(key);
    _data = _data.copyWith(
      scheduleSlotPhotoUploadedKeys: remaining,
      scheduleSlotProofPhotoPaths: photoPaths,
      pendingDepositsCount: math.max(0, _data.pendingDepositsCount - 1),
    );
    _appendAuditHistoryEntry(
      event: stored,
      dayIndex: dayIndex,
      submittedAtIso: _submittedAtIsoFromPendingKey(key),
      decision: AuditDecision.rejected,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Убрать один день из записи графика (родитель). Если дней не осталось — удалить запись.
  Future<void> removeScheduleDayFromEvent(
    SafeScheduleEvent event,
    int dayIndex,
  ) async {
    if (dayIndex < 0 || dayIndex > 6) return;
    final events = [..._data.scheduleEvents];
    final idx = events.indexWhere((e) => _sameScheduleEvent(e, event));
    if (idx < 0) return;
    final e = events[idx];
    if (!e.dayIndices.contains(dayIndex)) return;
    final newDays = [...e.dayIndices]..remove(dayIndex);
    if (newDays.isEmpty) {
      events.removeAt(idx);
    } else {
      events[idx] = SafeScheduleEvent(
        dayIndices: newDays,
        categoryId: e.categoryId,
        subcategoryTitle: e.subcategoryTitle,
        hour: e.hour,
        minute: e.minute,
        rewardMH: e.rewardMH,
      );
    }
    await setScheduleEvents(events);
  }

  static bool _sameScheduleEvent(SafeScheduleEvent a, SafeScheduleEvent b) {
    if (a.categoryId != b.categoryId ||
        a.subcategoryTitle != b.subcategoryTitle ||
        a.hour != b.hour ||
        a.minute != b.minute ||
        a.rewardMH != b.rewardMH) {
      return false;
    }
    if (a.dayIndices.length != b.dayIndices.length) return false;
    final sa = Set<int>.from(a.dayIndices);
    return sa.length == b.dayIndices.length &&
        b.dayIndices.every((d) => sa.contains(d));
  }

  /// Находит событие в сохранённом графике по слоту (день + время + подкатегория + награда),
  /// с учётом разных способов записи [categoryId] (индекс, legacy, канонический id).
  SafeScheduleEvent? _findScheduleEventForSlot(
    SafeScheduleEvent ref,
    int dayIndex,
  ) {
    if (dayIndex < 0 || dayIndex > 6) return null;
    final categories = _data.depositCategories.isNotEmpty
        ? _data.depositCategories
        : defaultDepositCategories;
    final refCat = resolveScheduleEventCategoryId(
      categories,
      rawCategoryId: ref.categoryId,
      subcategoryTitle: ref.subcategoryTitle,
    );
    final refTitle = ref.subcategoryTitle.trim();
    for (final e in _data.scheduleEvents) {
      if (!e.dayIndices.contains(dayIndex)) continue;
      final eCat = resolveScheduleEventCategoryId(
        categories,
        rawCategoryId: e.categoryId,
        subcategoryTitle: e.subcategoryTitle,
      );
      if (eCat != refCat) continue;
      if (e.subcategoryTitle.trim() != refTitle) continue;
      if (e.hour != ref.hour || e.minute != ref.minute) continue;
      if (e.rewardMH != ref.rewardMH) continue;
      return e;
    }
    return null;
  }

  SafeScheduleEvent _buildAdHocSlotEvent(SafeScheduleEvent ref, int dayIndex) {
    final categories = _data.depositCategories.isNotEmpty
        ? _data.depositCategories
        : defaultDepositCategories;
    final categoryId = resolveScheduleEventCategoryId(
      categories,
      rawCategoryId: ref.categoryId,
      subcategoryTitle: ref.subcategoryTitle,
    );
    return SafeScheduleEvent(
      dayIndices: [dayIndex],
      categoryId: categoryId,
      subcategoryTitle: ref.subcategoryTitle.trim(),
      hour: ref.hour,
      minute: ref.minute,
      rewardMH: ref.rewardMH,
    );
  }

  Future<void> updateDashboard(SafeDashboardData data) async {
    _data = _reconcileDailyState(data);
    await _repository.save(_data);
    notifyListeners();
  }

  /// Обновить баланс, серию и PRO (например после синка с бэкендом).
  Future<void> updateBalanceAndStreak({
    int? balanceNc,
    int? streakDays,
    double? proPercent,
  }) async {
    _data = _reconcileDailyState(_data).copyWith(
      balanceNc: balanceNc,
      streakDays: streakDays,
      proPercent: proPercent,
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Обновить счётчики контрактов и вкладов на проверке.
  Future<void> updateCounts({
    int? contractsCount,
    int? pendingDepositsCount,
  }) async {
    _data = _data.copyWith(
      contractsCount: contractsCount,
      pendingDepositsCount: pendingDepositsCount,
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Установить список смарт-контрактов (целей).
  Future<void> setSmartContracts(List<SmartContractGoal> list) async {
    _data = _data.copyWith(smartContracts: list);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
  }

  /// Отклонить запрос атлета без публикации на рынке.
  Future<bool> rejectContractRequest({required String requestedAtIso}) async {
    final pending = _data.pendingContractRequests;
    final index = pending.indexWhere((e) => e.requestedAtIso == requestedAtIso);
    if (index < 0) return false;
    final item = pending[index];
    if (!item.isPending) return false;
    final rejectedAtIso = DateTime.now().toIso8601String();
    final updated = ContractRequestItem(
      rewardName: item.rewardName,
      imagePath: item.imagePath,
      sportEmoji: item.sportEmoji,
      requestedAtIso: item.requestedAtIso,
      status: ContractRequestStatus.rejected,
      rejectedAtIso: rejectedAtIso,
    );
    final nextPending = [...pending]..[index] = updated;
    _data = _data.copyWith(pendingContractRequests: nextPending);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Повторно отправить отклонённый запрос атлета регулятору.
  Future<bool> resubmitContractRequest({required String requestedAtIso}) async {
    final pending = _data.pendingContractRequests;
    final index = pending.indexWhere((e) => e.requestedAtIso == requestedAtIso);
    if (index < 0) return false;
    final item = pending[index];
    if (!item.isRejected) return false;
    final updated = ContractRequestItem(
      rewardName: item.rewardName,
      imagePath: item.imagePath,
      sportEmoji: item.sportEmoji,
      requestedAtIso: DateTime.now().toIso8601String(),
      status: ContractRequestStatus.pending,
    );
    final nextPending = [...pending]..[index] = updated;
    _data = _data.copyWith(
      pendingContractRequests: nextPending,
      lastMarketGoalActionAtIso: DateTime.now().toIso8601String(),
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Удалить запрос контракта из списка (например, после отклонения).
  Future<bool> removeContractRequest({required String requestedAtIso}) async {
    final pending = _data.pendingContractRequests;
    final index = pending.indexWhere((e) => e.requestedAtIso == requestedAtIso);
    if (index < 0) return false;
    final nextPending = [...pending]..removeAt(index);
    _data = _data.copyWith(pendingContractRequests: nextPending);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Подтвердить запрос атлета: убрать из очереди и выложить контракт на рынок.
  Future<bool> confirmContractRequest({
    required String requestedAtIso,
    required int targetCoins,
  }) async {
    final pending = _data.pendingContractRequests;
    final requestIndex =
        pending.indexWhere((e) => e.requestedAtIso == requestedAtIso);
    if (requestIndex < 0) return false;
    if (targetCoins < 1) return false;
    final item = pending[requestIndex];
    if (!item.isPending) return false;
    final nextPending = [...pending]..removeAt(requestIndex);
    final goal = SmartContractGoal(
      title: item.rewardName,
      currentCoins: 0,
      targetCoins: targetCoins,
      imagePath: item.imagePath,
      sportEmoji: item.sportEmoji,
    );
    final nextContracts = [..._data.smartContracts, goal];
    _data = _data.copyWith(
      pendingContractRequests: nextPending,
      smartContracts: nextContracts,
      contractsCount: nextContracts.length,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Добавить новый запрос контракта от атлета для просмотра регулятором.
  Future<void> addContractRequest({
    required String rewardName,
    String? imagePath,
    String? sportEmoji,
  }) async {
    final trimmed = rewardName.trim();
    if (trimmed.isEmpty) return;
    final next = [
      ..._data.pendingContractRequests,
      ContractRequestItem(
        rewardName: trimmed,
        imagePath: imagePath,
        sportEmoji: sportEmoji,
        requestedAtIso: DateTime.now().toIso8601String(),
      ),
    ];
    _data = _data.copyWith(
      pendingContractRequests: next,
      lastMarketGoalActionAtIso: DateTime.now().toIso8601String(),
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
  }

  /// Полный сброс сейфа до дефолтных значений (NC, контракты, расписание, фото).
  Future<void> resetAllToDefaults() async {
    await _deleteAllAuditProofStorage();
    await _repository.clearAll(includeLegacy: true);
    _data = SafeDashboardData();
    await _repository.save(_data);
    notifyListeners();
  }

  Future<void> _deleteProofFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  static void _deleteProofFileSync(String? path) {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }

  Future<String?> _persistProofPhotoCopy({
    required String slotKey,
    required String sourcePath,
  }) async {
    try {
      final src = File(sourcePath);
      if (!await src.exists()) return null;
      final support = await getApplicationSupportDirectory();
      final dir = Directory(join(support.path, 'schedule_audit_proofs'));
      if (!await dir.exists()) await dir.create(recursive: true);
      final digest = sha256.convert(utf8.encode(slotKey)).toString();
      final destPath = join(dir.path, '$digest.jpg');
      await src.copy(destPath);
      return destPath;
    } catch (_) {
      return null;
    }
  }

  Future<void> _deleteAllAuditProofStorage() async {
    for (final p in _data.scheduleSlotProofPhotoPaths.values) {
      await _deleteProofFile(p);
    }
    try {
      final support = await getApplicationSupportDirectory();
      final dir = Directory(join(support.path, 'schedule_audit_proofs'));
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {}
  }

  /// Состояние серии и PRO при смене календарного дня относительно последнего вклада.
  ///
  /// Граница «дня» — локальная полночь (00:00): не сделал плановый (по графику)
  /// вклад в календарный день D → в 00:00 D+1 списывается 1% PRO за этот день.
  /// Дни без единого запланированного вклада по графику не штрафуются. При
  /// открытии приложения догоняем все пропущенные дни с [lastApproved+1] по
  /// [today−1] (якорь [lastTwoDayMissPenaltyAnchorDateIso] — последний учтённый
  /// день). Стрик сбрасывается после [daysSince] >= 3.
  static SafeDashboardData _reconcileDailyState(SafeDashboardData data) {
    final lastApproved = _parseIsoDate(data.lastApprovedContributionDateIso);
    if (lastApproved == null) return data;
    final today = _dateOnly(DateTime.now());
    final daysSince = _daysBetween(lastApproved, today);

    final resetStreak = daysSince >= 3 && data.streakDays > 0;

    var nextPro = data.proPercent;
    String? nextPenaltyAnchor = data.lastTwoDayMissPenaltyAnchorDateIso;

    if (daysSince >= 1) {
      final firstMissedDay = lastApproved.add(const Duration(days: 1));
      final lastMissedDayToPenalize = today.subtract(const Duration(days: 1));
      if (!firstMissedDay.isAfter(lastMissedDayToPenalize)) {
        final anchor = _parseIsoDate(data.lastTwoDayMissPenaltyAnchorDateIso);
        var firstToApply = firstMissedDay;
        if (anchor != null &&
            !anchor.isBefore(firstMissedDay) &&
            !anchor.isAfter(lastMissedDayToPenalize)) {
          firstToApply = anchor.add(const Duration(days: 1));
        }
        if (!firstToApply.isAfter(lastMissedDayToPenalize)) {
          var scheduledMissedDaysCount = 0;
          var cursor = firstToApply;
          while (!cursor.isAfter(lastMissedDayToPenalize)) {
            if (_hasScheduledEventOnDate(data.scheduleEvents, cursor)) {
              scheduledMissedDaysCount++;
            }
            cursor = cursor.add(const Duration(days: 1));
          }
          if (scheduledMissedDaysCount > 0) {
            nextPro = (data.proPercent - scheduledMissedDaysCount * 0.01)
                .clamp(0.0, 1.0);
          }
          nextPenaltyAnchor = _isoDate(lastMissedDayToPenalize);
        }
      }
    }

    if (!resetStreak &&
        nextPro == data.proPercent &&
        nextPenaltyAnchor == data.lastTwoDayMissPenaltyAnchorDateIso) {
      return data;
    }

    return data.copyWith(
      streakDays: resetStreak ? 0 : data.streakDays,
      proPercent: nextPro,
      lastTwoDayMissPenaltyAnchorDateIso: nextPenaltyAnchor,
    );
  }

  static bool _sameProgressState(SafeDashboardData a, SafeDashboardData b) {
    return a.streakDays == b.streakDays &&
        a.proPercent == b.proPercent &&
        a.lastTwoDayMissPenaltyAnchorDateIso ==
            b.lastTwoDayMissPenaltyAnchorDateIso;
  }

  static bool _sameDashboardState(SafeDashboardData a, SafeDashboardData b) {
    return jsonEncode(a.toJson()) == jsonEncode(b.toJson());
  }

  static SafeDashboardData _normalizeScheduleData(SafeDashboardData data) {
    final normalizedCategories = data.depositCategories.isNotEmpty
        ? _normalizeDepositCategories(data.depositCategories)
        : const <DepositCategory>[];
    final categories = normalizedCategories.isNotEmpty
        ? normalizedCategories
        : defaultDepositCategories;
    final normalizedEvents = _normalizeScheduleEvents(
      data.scheduleEvents,
      categories,
    );
    final validKeys = _validScheduleSlotKeys(normalizedEvents);
    final prunedKeys = data.scheduleSlotPhotoUploadedKeys.where((key) {
      return _isValidPendingSlotKey(
        pendingKey: key,
        validScheduleKeys: validKeys,
        categories: categories,
      );
    }).toList();
    final prunedKeySet = prunedKeys.toSet();
    for (final e in data.scheduleSlotProofPhotoPaths.entries) {
      if (!prunedKeySet.contains(e.key)) {
        _deleteProofFileSync(e.value);
      }
    }
    final prunedPaths = <String, String>{};
    for (final k in prunedKeys) {
      final p = data.scheduleSlotProofPhotoPaths[k];
      if (p != null) prunedPaths[k] = p;
    }
    return data.copyWith(
      depositCategories: normalizedCategories,
      scheduleEvents: normalizedEvents,
      scheduleConfigured: normalizedEvents.isNotEmpty,
      scheduleSlotPhotoUploadedKeys: prunedKeys,
      scheduleSlotProofPhotoPaths: prunedPaths,
      // Очередь аудита = ключи слотов с фото; счётчик не должен расходиться (миграция после багов).
      pendingDepositsCount: prunedKeys.length,
    );
  }

  static List<DepositCategory> _normalizeDepositCategories(
    List<DepositCategory> categories,
  ) {
    return categories.map((c) {
      final normalizedId = canonicalDepositCategoryIdForCategory(
        rawCategoryId: c.id,
        title: c.title,
      );
      return c.copyWith(id: normalizedId);
    }).toList();
  }

  static List<SafeScheduleEvent> _normalizeScheduleEvents(
    List<SafeScheduleEvent> events,
    List<DepositCategory> categories,
  ) {
    return events.map((e) {
      final normalizedDays =
          e.dayIndices.where((d) => d >= 0 && d <= 6).toSet().toList()..sort();
      final normalizedCategoryId = resolveScheduleEventCategoryId(
        categories,
        rawCategoryId: e.categoryId,
        subcategoryTitle: e.subcategoryTitle,
      );
      return SafeScheduleEvent(
        dayIndices: normalizedDays,
        categoryId: normalizedCategoryId,
        subcategoryTitle: e.subcategoryTitle.trim(),
        hour: e.hour,
        minute: e.minute,
        rewardMH: e.rewardMH,
      );
    }).toList();
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
  static int _daysBetween(DateTime from, DateTime to) {
    return to.difference(from).inDays;
  }

  static DateTime? _parseIsoDate(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final parts = iso.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  static String _isoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Есть ли хотя бы один плановый вклад по графику в календарный день [date].
  static bool _hasScheduledEventOnDate(
    List<SafeScheduleEvent> events,
    DateTime date,
  ) {
    final weekday = date.weekday;
    final dayIndex = weekday == DateTime.sunday ? 6 : weekday - 1;
    return events.any((e) => e.dayIndices.contains(dayIndex));
  }

  /// После 09:00: пересчёт за вчера, push и запись в историю пушей.
  Future<void> catchUpDailySummaryIfDue({
    required String companionId,
    required bool isRegulator,
  }) async {
    if (!DailySummaryScheduler.isPastTodaySummaryTime()) return;

    final yesterday = _dateOnly(DateTime.now().subtract(const Duration(days: 1)));
    final yesterdayIso = _isoDate(yesterday);
    if (_data.lastDailySummarySentForDateIso == yesterdayIso) return;

    final stats = YesterdayCompletionStats.compute(_data, forDate: yesterday);
    if (stats == null || stats.plannedCount == 0) return;

    final body = CompanionNotificationCopy.dailySummaryBody(
      companionId: companionId,
      completionPercent: stats.completionPercent,
      isRegulator: isRegulator,
    );

    await DailySummaryScheduler.showNow(
      companionId: companionId,
      isRegulator: isRegulator,
      completionPercent: stats.completionPercent,
    );

    final entry = DailySummaryPushEntry(
      summaryForDateIso: yesterdayIso,
      completionPercent: stats.completionPercent,
      plannedCount: stats.plannedCount,
      completedCount: stats.completedCount,
      sentAtIso: DateTime.now().toIso8601String(),
      companionId: companionId,
      notificationBody: body,
    );
    _data = _data.copyWith(
      dailySummaryHistory: [entry, ..._data.dailySummaryHistory],
      lastDailySummarySentForDateIso: yesterdayIso,
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Регулятор: push «нужно решение» при появлении новых вкладов в очереди аудита.
  /// Дедупликация по ключам слотов; уже подтверждённые/отклонённые не повторяются.
  Future<void> catchUpNewAuditPushIfDue({
    required String companionId,
    required bool isRegulator,
  }) async {
    if (!isRegulator) return;

    final pending = _data.scheduleSlotPhotoUploadedKeys.toSet();
    final notified = _data.regulatorAuditNotifiedKeys.toSet();
    final newKeys = pending.difference(notified);

    if (newKeys.isEmpty) {
      // Подчистить устаревшие ключи (вклады уже обработаны), чтобы они не копились.
      if (notified.length != pending.length ||
          !notified.containsAll(pending)) {
        _data = _data.copyWith(
          regulatorAuditNotifiedKeys: pending.toList(),
        );
        await _repository.save(_data);
      }
      return;
    }

    await NewAuditReminderScheduler.showNow(companionId: companionId);

    _data = _data.copyWith(regulatorAuditNotifiedKeys: pending.toList());
    await _repository.save(_data);
    notifyListeners();
  }

  /// Чемпион: push об успехе при появлении новых подтверждённых вкладов.
  /// Дедупликация по [AuditHistoryEntry.decidedAtIso].
  Future<void> catchUpApprovalPushIfDue({
    required String companionId,
    required bool isAthlete,
  }) async {
    if (!isAthlete) return;

    final approvedKeys = _data.auditHistory
        .where((e) => e.decision == AuditDecision.approved)
        .map((e) => e.decidedAtIso)
        .where((iso) => iso.isNotEmpty)
        .toSet();
    final notified = _data.athleteApprovalNotifiedKeys.toSet();
    final newKeys = approvedKeys.difference(notified);

    if (newKeys.isEmpty) {
      if (notified.length != approvedKeys.length ||
          !notified.containsAll(approvedKeys)) {
        _data = _data.copyWith(
          athleteApprovalNotifiedKeys: approvedKeys.toList(),
        );
        await _repository.save(_data);
      }
      return;
    }

    await ContributionApprovedScheduler.showNow(companionId: companionId);

    _data = _data.copyWith(
      athleteApprovalNotifiedKeys: approvedKeys.toList(),
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Чемпион: мягкий push о доработке при появлении новых отклонённых вкладов.
  /// Дедупликация по [AuditHistoryEntry.decidedAtIso].
  Future<void> catchUpRejectionPushIfDue({
    required String companionId,
    required bool isAthlete,
  }) async {
    if (!isAthlete) return;

    final rejectedKeys = _data.auditHistory
        .where((e) => e.decision == AuditDecision.rejected)
        .map((e) => e.decidedAtIso)
        .where((iso) => iso.isNotEmpty)
        .toSet();
    final notified = _data.athleteRejectionNotifiedKeys.toSet();
    final newKeys = rejectedKeys.difference(notified);

    if (newKeys.isEmpty) {
      if (notified.length != rejectedKeys.length ||
          !notified.containsAll(rejectedKeys)) {
        _data = _data.copyWith(
          athleteRejectionNotifiedKeys: rejectedKeys.toList(),
        );
        await _repository.save(_data);
      }
      return;
    }

    await ContributionRejectedScheduler.showNow(companionId: companionId);

    _data = _data.copyWith(
      athleteRejectionNotifiedKeys: rejectedKeys.toList(),
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Чемпион: антикризисный push при 2+ днях без подтверждённых вкладов.
  /// Один push на период простоя (якорь — дата последнего подтверждённого вклада).
  Future<void> catchUpStreakRiskPushIfDue({
    required String companionId,
    required bool isAthlete,
  }) async {
    if (!isAthlete) return;

    final lastApprovedIso = _data.lastApprovedContributionDateIso;
    final lastApproved = _parseIsoDate(lastApprovedIso);
    if (lastApproved == null) return;

    final today = _dateOnly(DateTime.now());
    final daysSince = _daysBetween(lastApproved, today);
    if (daysSince < StreakRiskScheduler.idleDaysThreshold) return;

    if (_data.lastStreakRiskPushAnchorIso == lastApprovedIso) return;

    await StreakRiskScheduler.showNow(companionId: companionId);

    _data = _data.copyWith(lastStreakRiskPushAnchorIso: lastApprovedIso);
    await _repository.save(_data);
    notifyListeners();
  }

  /// Время отправки самого старого вклада в очереди аудита (для планирования reminder).
  DateTime? earliestPendingAuditSubmittedAt() {
    DateTime? earliest;
    for (final key in _data.scheduleSlotPhotoUploadedKeys) {
      final submittedAt = _submittedAtFromPendingKey(key);
      if (submittedAt == null) continue;
      if (earliest == null || submittedAt.isBefore(earliest)) {
        earliest = submittedAt;
      }
    }
    return earliest;
  }

  /// Регулятор: reminder по вкладам, висящим в аудите дольше 12 ч без решения.
  /// Дедупликация по ключам слотов; повтор только для новых «просроченных» вкладов.
  Future<void> catchUpAuditOverduePushIfDue({
    required String companionId,
    required bool isRegulator,
  }) async {
    if (!isRegulator) return;

    final now = DateTime.now();
    final overdueKeys = <String>{};
    for (final key in _data.scheduleSlotPhotoUploadedKeys) {
      final submittedAt = _submittedAtFromPendingKey(key);
      if (submittedAt == null) continue;
      if (now.difference(submittedAt) >= AuditOverdueScheduler.overdueAfter) {
        overdueKeys.add(key);
      }
    }

    final notified = _data.regulatorAuditOverdueNotifiedKeys.toSet();
    final newOverdue = overdueKeys.difference(notified);

    if (newOverdue.isEmpty) {
      // Подчистить устаревшие ключи (вклады обработаны / ещё не просрочены).
      if (notified.length != overdueKeys.length ||
          !notified.containsAll(overdueKeys)) {
        _data = _data.copyWith(
          regulatorAuditOverdueNotifiedKeys: overdueKeys.toList(),
        );
        await _repository.save(_data);
      }
      return;
    }

    await AuditOverdueScheduler.showNow(companionId: companionId);

    _data = _data.copyWith(
      regulatorAuditOverdueNotifiedKeys: overdueKeys.toList(),
    );
    await _repository.save(_data);
    notifyListeners();
  }

  static DateTime? _submittedAtFromPendingKey(String pendingKey) {
    final iso = _submittedAtIsoFromPendingKey(pendingKey);
    if (iso == null) return null;
    return DateTime.tryParse(iso);
  }

  /// Регулятор: push при появлении новых запросов контрактов от чемпиона.
  /// Дедупликация по [ContractRequestItem.requestedAtIso].
  Future<void> catchUpContractRequestPushIfDue({
    required String companionId,
    required bool isRegulator,
  }) async {
    if (!isRegulator) return;

    final requestKeys = _data.pendingContractRequests
        .where((e) => e.isPending)
        .map((e) => e.requestedAtIso)
        .where((iso) => iso.isNotEmpty)
        .toSet();
    final notified = _data.regulatorContractRequestNotifiedKeys.toSet();
    final newKeys = requestKeys.difference(notified);

    if (newKeys.isEmpty) {
      if (notified.length != requestKeys.length ||
          !notified.containsAll(requestKeys)) {
        _data = _data.copyWith(
          regulatorContractRequestNotifiedKeys: requestKeys.toList(),
        );
        await _repository.save(_data);
      }
      return;
    }

    await ContractRequestScheduler.showNow(companionId: companionId);

    _data = _data.copyWith(
      regulatorContractRequestNotifiedKeys: requestKeys.toList(),
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Чемпион: push при отклонении запроса контракта регулятором.
  /// Дедупликация по [ContractRequestItem.rejectedAtIso].
  Future<void> catchUpContractRequestRejectedPushIfDue({
    required String companionId,
    required bool isAthlete,
  }) async {
    if (!isAthlete) return;

    final rejectedKeys = _data.pendingContractRequests
        .where((e) => e.isRejected)
        .map((e) => e.rejectedAtIso)
        .whereType<String>()
        .where((iso) => iso.isNotEmpty)
        .toSet();
    final notified = _data.athleteContractRequestRejectedNotifiedKeys.toSet();
    final newKeys = rejectedKeys.difference(notified);

    if (newKeys.isEmpty) {
      if (notified.length != rejectedKeys.length ||
          !notified.containsAll(rejectedKeys)) {
        _data = _data.copyWith(
          athleteContractRequestRejectedNotifiedKeys: rejectedKeys.toList(),
        );
        await _repository.save(_data);
      }
      return;
    }

    await ContractRequestRejectedScheduler.showNow(companionId: companionId);

    _data = _data.copyWith(
      athleteContractRequestRejectedNotifiedKeys: rejectedKeys.toList(),
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Чемпион: push при появлении новых активных контрактов на рынке.
  /// Дедупликация по стабильному ключу контракта (название + цена + медиа).
  Future<void> catchUpContractActivatedPushIfDue({
    required String companionId,
    required bool isAthlete,
  }) async {
    if (!isAthlete) return;

    final activeKeys = _data.smartContracts
        .where((c) => c.approvedOnMarket)
        .map(_activeContractKey)
        .toSet();
    final notified = _data.athleteContractActivatedNotifiedKeys.toSet();
    final newKeys = activeKeys.difference(notified);

    if (newKeys.isEmpty) {
      if (notified.length != activeKeys.length ||
          !notified.containsAll(activeKeys)) {
        _data = _data.copyWith(
          athleteContractActivatedNotifiedKeys: activeKeys.toList(),
        );
        await _repository.save(_data);
      }
      return;
    }

    await ContractActivatedScheduler.showNow(companionId: companionId);

    _data = _data.copyWith(
      athleteContractActivatedNotifiedKeys: activeKeys.toList(),
    );
    await _repository.save(_data);
    notifyListeners();
  }

  static String _activeContractKey(SmartContractGoal contract) {
    return '${contract.title.trim()}\x1f${contract.targetCoins}\x1f'
        '${contract.imagePath ?? ''}\x1f${contract.sportEmoji ?? ''}';
  }

  /// Регулятор: push при появлении новой заявки на получение награды.
  /// Дедупликация по [RewardClaimRequest.requestedAtIso] среди pending заявок.
  Future<void> catchUpNewRewardClaimPushIfDue({
    required String companionId,
    required bool isRegulator,
  }) async {
    if (!isRegulator) return;

    final pendingKeys = _data.rewardClaimRequests
        .where((r) => r.isPending)
        .map((r) => r.requestedAtIso)
        .where((iso) => iso.isNotEmpty)
        .toSet();
    final notified = _data.regulatorRewardClaimNotifiedKeys.toSet();
    final newKeys = pendingKeys.difference(notified);

    if (newKeys.isEmpty) {
      if (notified.length != pendingKeys.length ||
          !notified.containsAll(pendingKeys)) {
        _data = _data.copyWith(
          regulatorRewardClaimNotifiedKeys: pendingKeys.toList(),
        );
        await _repository.save(_data);
      }
      return;
    }

    await RewardClaimRequestScheduler.showNow(companionId: companionId);

    _data = _data.copyWith(
      regulatorRewardClaimNotifiedKeys: pendingKeys.toList(),
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Чемпион: push при решении Регулятора по заявке на получение награды
  /// (approved/rejected). Дедупликация по [RewardClaimRequest.decidedAtIso].
  /// После доставки push решённые заявки убираются из списка, чтобы не копились
  /// бесконечно (в отличие от [auditHistory], который хранится как архив).
  Future<void> catchUpRewardClaimDecisionPushIfDue({
    required String companionId,
    required bool isAthlete,
  }) async {
    if (!isAthlete) return;

    final approvedEntries = _data.rewardClaimRequests
        .where((r) => r.isApproved)
        .toList();
    final rejectedEntries = _data.rewardClaimRequests
        .where((r) => r.isRejected)
        .toList();

    final approvedKeys = approvedEntries
        .map((e) => e.decidedAtIso ?? '')
        .where((k) => k.isNotEmpty)
        .toSet();
    final rejectedKeys = rejectedEntries
        .map((e) => e.decidedAtIso ?? '')
        .where((k) => k.isNotEmpty)
        .toSet();

    final notifiedApproved = _data.athleteRewardClaimApprovedNotifiedKeys.toSet();
    final notifiedRejected = _data.athleteRewardClaimRejectedNotifiedKeys.toSet();

    final newApproved = approvedKeys.difference(notifiedApproved);
    final newRejected = rejectedKeys.difference(notifiedRejected);

    if (newApproved.isEmpty && newRejected.isEmpty) return;

    if (newApproved.isNotEmpty) {
      final latest = approvedEntries.lastWhere(
        (e) => newApproved.contains(e.decidedAtIso),
      );
      await RewardClaimApprovedScheduler.showNow(
        companionId: companionId,
        spentCoins: latest.spentCoins ?? 0,
      );
    }
    if (newRejected.isNotEmpty) {
      await RewardClaimRejectedScheduler.showNow(companionId: companionId);
    }

    final nextNotifiedApproved = notifiedApproved.union(newApproved);
    final nextNotifiedRejected = notifiedRejected.union(newRejected);
    final remaining = _data.rewardClaimRequests.where((r) {
      if (r.isPending) return true;
      final key = r.decidedAtIso ?? '';
      if (r.isApproved) return !nextNotifiedApproved.contains(key);
      if (r.isRejected) return !nextNotifiedRejected.contains(key);
      return true;
    }).toList();

    _data = _data.copyWith(
      rewardClaimRequests: remaining,
      athleteRewardClaimApprovedNotifiedKeys: nextNotifiedApproved.toList(),
      athleteRewardClaimRejectedNotifiedKeys: nextNotifiedRejected.toList(),
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Чемпион: milestone-push при переходе через порог PRO (80% / 90%).
  Future<void> catchUpProThresholdPushIfDue({
    required String companionId,
    required bool isAthlete,
  }) async {
    if (!isAthlete) return;

    final percentDisplay = (_data.proPercent * 100).round();
    final reached = ProThresholdScheduler.milestoneThresholds
        .where((t) => percentDisplay >= t)
        .map((t) => t.toString())
        .toSet();
    final notified = _data.athleteProThresholdNotifiedKeys.toSet();
    final newMilestones = reached.difference(notified);

    if (newMilestones.isEmpty) {
      if (notified.length != reached.length ||
          !notified.containsAll(reached)) {
        _data = _data.copyWith(
          athleteProThresholdNotifiedKeys: reached.toList(),
        );
        await _repository.save(_data);
      }
      return;
    }

    await ProThresholdScheduler.showNow(
      companionId: companionId,
      proPercent: percentDisplay,
    );

    _data = _data.copyWith(athleteProThresholdNotifiedKeys: reached.toList());
    await _repository.save(_data);
    notifyListeners();
  }

  /// Есть накопления и активные цели на рынке — условие для «тихого напоминания».
  bool hasMarketGoalProgress() {
    if (_data.balanceNc <= 0) return false;
    return _data.smartContracts.any((c) => c.approvedOnMarket);
  }

  DateTime? lastMarketGoalActionAt() {
    final iso = _data.lastMarketGoalActionAtIso;
    if (iso == null || iso.isEmpty) return null;
    return DateTime.tryParse(iso);
  }

  /// Базовая отметка: отсчёт бездействия на рынке с текущего момента.
  Future<void> ensureMarketGoalActionBaseline() async {
    if (!hasMarketGoalProgress()) return;
    if (_data.lastMarketGoalActionAtIso?.isNotEmpty == true) return;
    _data = _data.copyWith(
      lastMarketGoalActionAtIso: DateTime.now().toIso8601String(),
    );
    await _repository.save(_data);
    notifyListeners();
  }

  /// Чемпион: тихое напоминание о рынке при накоплениях без действий 3+ дня.
  Future<void> catchUpMarketGoalReminderIfDue({
    required String companionId,
    required bool isAthlete,
  }) async {
    if (!isAthlete) return;
    if (!hasMarketGoalProgress()) return;

    await ensureMarketGoalActionBaseline();

    final lastActionIso = _data.lastMarketGoalActionAtIso;
    if (lastActionIso == null || lastActionIso.isEmpty) return;
    final lastAction = DateTime.tryParse(lastActionIso);
    if (lastAction == null) return;

    if (!MarketGoalReminderScheduler.isIdlePeriodOver(
      lastMarketGoalActionAt: lastAction,
    )) {
      return;
    }

    if (_data.lastMarketGoalReminderAnchorIso == lastActionIso) return;

    await MarketGoalReminderScheduler.showNow(companionId: companionId);

    _data = _data.copyWith(lastMarketGoalReminderAnchorIso: lastActionIso);
    await _repository.save(_data);
    notifyListeners();
  }

  void _appendAuditHistoryEntry({
    required SafeScheduleEvent event,
    required int dayIndex,
    String? submittedAtIso,
    required AuditDecision decision,
  }) {
    final entry = AuditHistoryEntry(
      categoryId: event.categoryId,
      subcategoryTitle: event.subcategoryTitle,
      dayIndex: dayIndex,
      hour: event.hour,
      minute: event.minute,
      rewardMH: event.rewardMH,
      submittedAtIso: submittedAtIso,
      decidedAtIso: DateTime.now().toIso8601String(),
      decision: decision,
    );
    _data = _data.copyWith(auditHistory: [entry, ..._data.auditHistory]);
  }

  void _notifyMeaningfulAction() {
    _onMeaningfulAction?.call();
  }
}
