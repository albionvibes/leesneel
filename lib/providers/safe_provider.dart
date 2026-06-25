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
import '../notifications/streak_risk_scheduler.dart';
import '../notifications/yesterday_completion_stats.dart';
import '../notifications/kpi_activated_scheduler.dart';
import '../notifications/kpi_streak_reward_scheduler.dart';
import '../notifications/kpi_margin_call_scheduler.dart';
import '../notifications/kpi_goal_change_proposal_scheduler.dart';
import '../notifications/kpi_goal_accepted_scheduler.dart';
import '../notifications/kpi_parent_comment_scheduler.dart';
import '../models/kpi_models.dart';
import '../repositories/safe_repository.dart';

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

  /// Одобрить выставление контракта на рынок (регулятор): без списания МН.
  Future<bool> approveMarketListingAt(int index) async {
    final normalized = _reconcileDailyState(_data);
    final list = normalized.smartContracts;
    if (index < 0 || index >= list.length) return false;
    final contract = list[index];
    if (contract.approvedOnMarket) return true;
    final next = [...list];
    next[index] = SmartContractGoal(
      title: contract.title,
      currentCoins: contract.currentCoins,
      targetCoins: contract.targetCoins,
      iconDataName: contract.iconDataName,
      imagePath: contract.imagePath,
      sportEmoji: contract.sportEmoji,
      approvedOnMarket: true,
    );
    _data = normalized.copyWith(smartContracts: next);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Атлет получает награду по одобренному контракту на Рынке: списание МН и снятие контракта с рынка.
  /// Возвращает итоговую стоимость (с учётом скидки PRO >= 80%) или null, если индекс
  /// неверен, контракт ещё не одобрен регулятором или не хватает баланса.
  Future<int?> claimMarketContractAt(int index) async {
    final normalized = _reconcileDailyState(_data);
    final list = normalized.smartContracts;
    if (index < 0 || index >= list.length) return null;
    final contract = list[index];
    if (!contract.approvedOnMarket) return null;
    final discounted = effectiveMarketCost(
      contract.targetCoins,
      data: normalized,
    );
    if (normalized.balanceNc < discounted) return null;
    final next = [...list]..removeAt(index);
    _data = normalized.copyWith(
      balanceNc: normalized.balanceNc - discounted,
      smartContracts: next,
      contractsCount: next.length,
      lastMarketGoalActionAtIso: DateTime.now().toIso8601String(),
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return discounted;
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

  // ─── KPI-Дневник ────────────────────────────────────────────────────────────

  /// Активирует KPI-Дневник: сохраняет навыки + цели, отправляет push атлету.
  Future<void> activateKpiDiary({
    required List<KpiSkill> skills,
    required List<KpiGoal> goals,
    required String athleteName,
    required String athleteCompanionId,
  }) async {
    final now = DateTime.now();
    final nextSkills = [..._data.kpiSkills, ...skills];
    final nextGoals = [..._data.kpiGoals, ...goals];
    final nextStreaks = [..._data.kpiStreaks];
    for (final skill in skills) {
      if (!nextStreaks.any((s) => s.skillId == skill.id)) {
        nextStreaks.add(KpiStreak(skillId: skill.id, lastUpdatedAt: now));
      }
    }
    _data = _data.copyWith(
      kpiSkills: nextSkills,
      kpiGoals: nextGoals,
      kpiStreaks: nextStreaks,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();

    for (final i in List.generate(skills.length, (i) => i)) {
      final skill = skills[i];
      final goal = goals[i];
      await KpiActivatedScheduler.showNow(
        companionId: athleteCompanionId,
        parentName: athleteName,
        skillName: skill.name,
        targetValue: goal.targetValue,
        unit: skill.unit,
        streakLength: goal.streakLength,
        rewardNc: goal.streakRewardNc,
      );
    }
  }

  /// Активные навыки KPI (максимум 2).
  List<KpiSkill> get activeKpiSkills => _data.kpiSkills;

  /// Активная цель для данного навыка.
  KpiGoal? activeKpiGoalFor(String skillId) => _data.kpiGoals
      .where((g) => g.skillId == skillId && g.isActive)
      .firstOrNull;

  /// Текущий стрик для данного навыка.
  KpiStreak? kpiStreakFor(String skillId) =>
      _data.kpiStreaks.where((s) => s.skillId == skillId).firstOrNull;

  /// Записывает результат тренировки по навыку.
  ///
  /// Возвращает количество начисленных NC (0 если стрик не завершён).
  Future<int> saveKpiEntry({
    required String skillId,
    required double value,
    String? contributionId,
    required String companionId,
  }) async {
    final goal = activeKpiGoalFor(skillId);
    if (goal == null) return 0;
    final skill = _data.kpiSkills.firstWhere((s) => s.id == skillId);

    final achievedGoal = skill.isDescending
        ? value <= goal.targetValue
        : value >= goal.targetValue;

    final now = DateTime.now();
    final entry = KpiEntry(
      id: '${skillId}_${now.millisecondsSinceEpoch}',
      skillId: skillId,
      contributionId: contributionId,
      value: value,
      achievedGoal: achievedGoal,
      createdAt: now,
    );

    final streaks = [..._data.kpiStreaks];
    final streakIdx = streaks.indexWhere((s) => s.skillId == skillId);
    var currentStreak = streakIdx >= 0
        ? streaks[streakIdx]
        : KpiStreak(skillId: skillId, lastUpdatedAt: now);

    int awardedNc = 0;

    if (achievedGoal) {
      final newCount = currentStreak.currentCount + 1;
      if (newCount >= goal.streakLength) {
        awardedNc = goal.streakRewardNc;
        currentStreak = currentStreak.copyWith(currentCount: 0, lastUpdatedAt: now);
      } else {
        currentStreak = currentStreak.copyWith(currentCount: newCount, lastUpdatedAt: now);
      }
    } else {
      currentStreak = currentStreak.copyWith(currentCount: 0, lastUpdatedAt: now);
    }

    if (streakIdx >= 0) {
      streaks[streakIdx] = currentStreak;
    } else {
      streaks.add(currentStreak);
    }

    final nextSkipCounters = Map<String, int>.from(_data.kpiSkipCounters)
      ..[skillId] = 0;

    var nextData = _data.copyWith(
      kpiEntries: [..._data.kpiEntries, entry],
      kpiStreaks: streaks,
      kpiSkipCounters: nextSkipCounters,
      balanceNc: _data.balanceNc + awardedNc,
    );

    if (awardedNc > 0) {
      final key = '${skillId}_${now.toIso8601String()}';
      if (!nextData.kpiStreakRewardNotifiedKeys.contains(key)) {
        nextData = nextData.copyWith(
          kpiStreakRewardNotifiedKeys: [
            ...nextData.kpiStreakRewardNotifiedKeys,
            key,
          ],
        );
        await KpiStreakRewardScheduler.showNow(
          companionId: companionId,
          streakLength: goal.streakLength,
          rewardNc: awardedNc,
        );
      }
    }

    _data = nextData;
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return awardedNc;
  }

  /// Пропустить KPI-запись для навыка.
  ///
  /// Возвращает true если сработал Margin Call (3 пропуска подряд).
  Future<bool> skipKpiEntry({
    required String skillId,
    required String companionId,
  }) async {
    final counters = Map<String, int>.from(_data.kpiSkipCounters);
    final prev = counters[skillId] ?? 0;
    final next = prev + 1;
    counters[skillId] = next;

    _data = _data.copyWith(kpiSkipCounters: counters);
    await _repository.save(_data);
    notifyListeners();

    if (next >= 3) {
      counters[skillId] = 0;
      _data = _data.copyWith(kpiSkipCounters: counters);
      await _repository.save(_data);
      notifyListeners();
      await KpiMarginCallScheduler.showNow(companionId: companionId);
      return true;
    }
    return false;
  }

  /// Предложить смену цели KPI.
  Future<void> proposeKpiGoalChange({
    required String skillId,
    required double newTargetValue,
    required String proposedBy,
    required String proposerName,
    required String otherCompanionId,
    required String unit,
  }) async {
    final currentGoal = activeKpiGoalFor(skillId);
    if (currentGoal == null) return;

    final request = KpiGoalChangeRequest(
      id: '${skillId}_${DateTime.now().millisecondsSinceEpoch}',
      skillId: skillId,
      proposedBy: proposedBy,
      oldTargetValue: currentGoal.targetValue,
      newTargetValue: newTargetValue,
      createdAt: DateTime.now(),
    );

    _data = _data.copyWith(
      kpiGoalChangeRequests: [..._data.kpiGoalChangeRequests, request],
    );
    await _repository.save(_data);
    notifyListeners();

    await KpiGoalChangeProposalScheduler.showNow(
      companionId: otherCompanionId,
      proposerName: proposerName,
      oldTarget: currentGoal.targetValue,
      newTarget: newTargetValue,
      unit: unit,
    );
  }

  /// Принять запрос смены цели KPI.
  Future<void> acceptKpiGoalChange({
    required String requestId,
    required String companionId,
    required String unit,
  }) async {
    final requests = [..._data.kpiGoalChangeRequests];
    final idx = requests.indexWhere((r) => r.id == requestId);
    if (idx < 0) return;

    final request = requests[idx];
    requests[idx] = request.copyWith(status: KpiGoalChangeStatus.accepted);

    final goals = _data.kpiGoals.map((g) {
      if (g.skillId == request.skillId && g.isActive) {
        return g.copyWith(status: KpiGoalStatus.archived);
      }
      return g;
    }).toList();

    final oldGoal = _data.kpiGoals.firstWhere(
      (g) => g.skillId == request.skillId && g.isActive,
    );
    final newGoal = KpiGoal(
      id: '${request.skillId}_${DateTime.now().millisecondsSinceEpoch}',
      skillId: request.skillId,
      targetValue: request.newTargetValue,
      streakLength: oldGoal.streakLength,
      streakRewardNc: oldGoal.streakRewardNc,
      createdAt: DateTime.now(),
    );
    goals.add(newGoal);

    final streaks = _data.kpiStreaks.map((s) {
      if (s.skillId == request.skillId) {
        return s.copyWith(currentCount: 0, lastUpdatedAt: DateTime.now());
      }
      return s;
    }).toList();

    _data = _data.copyWith(
      kpiGoals: goals,
      kpiStreaks: streaks,
      kpiGoalChangeRequests: requests,
    );
    await _repository.save(_data);
    notifyListeners();

    await KpiGoalAcceptedScheduler.showNow(
      companionId: companionId,
      newTarget: request.newTargetValue,
      unit: unit,
    );
  }

  /// Отклонить запрос смены цели KPI.
  Future<void> rejectKpiGoalChange({required String requestId}) async {
    final requests = [..._data.kpiGoalChangeRequests];
    final idx = requests.indexWhere((r) => r.id == requestId);
    if (idx < 0) return;
    requests[idx] = requests[idx].copyWith(status: KpiGoalChangeStatus.rejected);
    _data = _data.copyWith(kpiGoalChangeRequests: requests);
    await _repository.save(_data);
    notifyListeners();
  }

  /// Добавить или обновить комментарий родителя к записи KPI.
  Future<void> addKpiParentComment({
    required String entryId,
    required String comment,
    required String athleteCompanionId,
  }) async {
    final entries = _data.kpiEntries.map((e) {
      if (e.id == entryId) return e.copyWith(parentComment: comment.trim());
      return e;
    }).toList();
    _data = _data.copyWith(kpiEntries: entries);
    await _repository.save(_data);
    notifyListeners();

    if (comment.trim().isNotEmpty) {
      await KpiParentCommentScheduler.showNow(companionId: athleteCompanionId);
    }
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
  /// Граница «дня» — локальная полночь (00:00): не сделал вклад в календарный
  /// день D → в 00:00 D+1 списывается 1% PRO. При открытии приложения догоняем
  /// все пропущенные дни с [lastApproved+1] по [today−1] (якорь
  /// [lastTwoDayMissPenaltyAnchorDateIso] — последний учтённый пропущенный день).
  /// Стрик сбрасывается после [daysSince] >= 3.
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
          final missedDaysCount =
              _daysBetween(firstToApply, lastMissedDayToPenalize) + 1;
          nextPro = (data.proPercent - missedDaysCount * 0.01).clamp(0.0, 1.0);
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

  // ─── Детектор транзакций ──────────────────────────────────────────────────

  /// Родитель: активировать Детектор и сохранить настройки.
  Future<void> activateDetector(AttentionConfig config) async {
    _data = _data.copyWith(attentionConfig: config);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
  }

  /// Родитель: деактивировать Детектор (история записей сохраняется).
  Future<void> deactivateDetector() async {
    if (_data.attentionConfig == null) return;
    _data = _data.copyWith(attentionConfig: null);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
  }

  /// Родитель: обновить настройки активного Детектора.
  Future<void> updateDetectorConfig(AttentionConfig config) async {
    _data = _data.copyWith(attentionConfig: config);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
  }

  /// Атлет: зафиксировать транзакции внимания за сегодня.
  ///
  /// Сумма [awesomeness] + [dreams] + [nonsense] должна равняться 10.
  /// Возвращает начисленные NC (ежедневный + бонус за стрик, если выполнен),
  /// или null если Детектор не активен или чекин на сегодня уже есть.
  Future<int?> submitAttentionEntry({
    required int awesomeness,
    required int dreams,
    required int nonsense,
    required String companionId,
  }) async {
    assert(awesomeness + dreams + nonsense == 10,
        'Детектор: сумма монет должна равняться 10');

    final config = _data.attentionConfig;
    if (config == null) return null;

    final todayIso = _isoDate(_dateOnly(DateTime.now()));
    final alreadySubmitted =
        _data.attentionEntries.any((e) => e.dateIso == todayIso);
    if (alreadySubmitted) return null;

    final entry = AttentionEntry(
      awesomenessCoins: awesomeness,
      dreamsCoins: dreams,
      nonsenseCoins: nonsense,
      dateIso: todayIso,
      createdAtIso: DateTime.now().toIso8601String(),
    );

    final nextEntries = [entry, ..._data.attentionEntries];
    final newStreak = _computeAttentionStreak(nextEntries, todayIso);
    final streakComplete =
        newStreak > 0 && newStreak % config.streakLength == 0;

    int earned = config.dailyNc;
    if (streakComplete) earned += config.streakRewardNc;

    // Ключ стрика для дедупликации push-уведомления.
    List<String> nextStreakKeys = _data.attentionStreakNotifiedKeys;
    if (streakComplete) {
      final streakKey = '${todayIso}_s$newStreak';
      if (!nextStreakKeys.contains(streakKey)) {
        nextStreakKeys = [...nextStreakKeys, streakKey];
      }
    }

    _data = _data.copyWith(
      attentionEntries: nextEntries,
      balanceNc: _data.balanceNc + earned,
      attentionStreakNotifiedKeys: nextStreakKeys,
    );
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return earned;
  }

  /// Родитель: добавить или обновить комментарий к записи за [dateIso].
  Future<bool> addAttentionParentComment(String dateIso, String comment) async {
    final trimmed = comment.trim();
    if (trimmed.isEmpty) return false;
    final entries = _data.attentionEntries.toList();
    final idx = entries.indexWhere((e) => e.dateIso == dateIso);
    if (idx < 0) return false;
    final old = entries[idx];
    entries[idx] = AttentionEntry(
      awesomenessCoins: old.awesomenessCoins,
      dreamsCoins: old.dreamsCoins,
      nonsenseCoins: old.nonsenseCoins,
      dateIso: old.dateIso,
      createdAtIso: old.createdAtIso,
      parentComment: trimmed,
    );
    _data = _data.copyWith(attentionEntries: entries);
    await _repository.save(_data);
    notifyListeners();
    _notifyMeaningfulAction();
    return true;
  }

  /// Текущий стрик атлета по Детектору (количество дней подряд до сегодня включительно).
  int currentAttentionStreak() {
    final todayIso = _isoDate(_dateOnly(DateTime.now()));
    return _computeAttentionStreak(_data.attentionEntries, todayIso);
  }

  static int _computeAttentionStreak(
    List<AttentionEntry> entries,
    String todayIso,
  ) {
    if (entries.isEmpty) return 0;
    final entryDates = entries.map((e) => e.dateIso).toSet();
    final parsed = _parseIsoDate(todayIso);
    if (parsed == null) return 0;
    int streak = 0;
    var checkDate = parsed;
    while (true) {
      if (!entryDates.contains(_isoDate(checkDate))) break;
      streak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }
    return streak;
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
