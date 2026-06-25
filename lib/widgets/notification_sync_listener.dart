import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/safe_dashboard_data.dart';
import '../notifications/audit_overdue_scheduler.dart';
import '../notifications/daily_summary_scheduler.dart';
import '../notifications/detector_reminder_scheduler.dart';
import '../notifications/market_goal_reminder_scheduler.dart';
import '../notifications/schedule_reminder_scheduler.dart';
import '../notifications/silence_reactivation_scheduler.dart';
import '../notifications/streak_risk_scheduler.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';

/// Синхронизирует локальные напоминания с графиком и утренний отчёт (атлет + регулятор).
class NotificationSyncListener extends StatefulWidget {
  const NotificationSyncListener({super.key, required this.child});

  final Widget child;

  @override
  State<NotificationSyncListener> createState() =>
      _NotificationSyncListenerState();
}

class _NotificationSyncListenerState extends State<NotificationSyncListener> {
  String? _lastSyncKey;
  bool _syncInFlight = false;
  UserProvider? _userProvider;
  SafeProvider? _safeProvider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _attachListeners();
      _maybeSync();
    });
  }

  void _attachListeners() {
    _userProvider = context.read<UserProvider>();
    _safeProvider = context.read<SafeProvider>();
    _userProvider!.addListener(_maybeSync);
    _safeProvider!.addListener(_maybeSync);
  }

  @override
  void dispose() {
    _userProvider?.removeListener(_maybeSync);
    _safeProvider?.removeListener(_maybeSync);
    super.dispose();
  }

  void _maybeSync() {
    if (!mounted || _syncInFlight) return;

    final profile = context.read<UserProvider>().profile;
    final safe = context.read<SafeProvider>();
    if (profile == null || safe.loading) return;

    final scheduleKey = jsonEncode(
      safe.data.scheduleEvents.map((e) => e.toJson()).toList(),
    );
    final summaryKey = safe.data.lastDailySummarySentForDateIso ?? '';
    final activityKey = profile.lastMeaningfulActionAtIso ?? '';
    final silencePushKey = profile.lastSilenceReactivationPushAtIso ?? '';
    final auditKey = safe.data.scheduleSlotPhotoUploadedKeys.join(',');
    final approvalKey = safe.data.auditHistory
        .where((e) => e.decision == AuditDecision.approved)
        .map((e) => e.decidedAtIso)
        .join(',');
    final rejectionKey = safe.data.auditHistory
        .where((e) => e.decision == AuditDecision.rejected)
        .map((e) => e.decidedAtIso)
        .join(',');
    final streakRiskKey =
        '${safe.data.lastApprovedContributionDateIso ?? ''}|${safe.data.lastStreakRiskPushAnchorIso ?? ''}';
    final overdueKey =
        safe.data.regulatorAuditOverdueNotifiedKeys.join(',');
    final contractRequestKey = safe.data.pendingContractRequests
        .where((e) => e.isPending)
        .map((e) => e.requestedAtIso)
        .join(',');
    final contractRequestRejectedKey = safe.data.pendingContractRequests
        .where((e) => e.isRejected)
        .map((e) => e.rejectedAtIso ?? '')
        .join(',');
    final contractActivatedKey = safe.data.smartContracts
        .where((c) => c.approvedOnMarket)
        .map((c) =>
            '${c.title}\x1f${c.targetCoins}\x1f${c.imagePath ?? ''}\x1f${c.sportEmoji ?? ''}')
        .join(',');
    final proKey =
        '${(safe.data.proPercent * 100).round()}|${safe.data.athleteProThresholdNotifiedKeys.join(',')}';
    final marketGoalKey =
        '${safe.data.lastMarketGoalActionAtIso ?? ''}|${safe.data.lastMarketGoalReminderAnchorIso ?? ''}|${safe.data.balanceNc}';
    final detectorKey =
        '${safe.data.attentionConfig?.notificationHour ?? 'off'}|${safe.data.attentionConfig?.notificationMinute ?? ''}|${safe.data.attentionEntries.length}';
    final syncKey =
        '${profile.role.name}|${profile.companionId}|$scheduleKey|$summaryKey|$activityKey|$silencePushKey|$auditKey|$approvalKey|$rejectionKey|$streakRiskKey|$overdueKey|$contractRequestKey|$contractRequestRejectedKey|$contractActivatedKey|$proKey|$marketGoalKey|$detectorKey';

    if (syncKey == _lastSyncKey) return;
    _lastSyncKey = syncKey;
    _syncInFlight = true;

    final hasSchedule = safe.data.scheduleEvents.isNotEmpty;
    final companionId = profile.companionId;
    final isRegulator = profile.isRegulator;
    final user = context.read<UserProvider>();

    final detectorConfig = safe.data.attentionConfig;
    Future.wait([
      user.ensureMeaningfulActionBaseline(),
      ScheduleReminderScheduler.sync(
        events: safe.data.scheduleEvents,
        categories: safe.data.depositCategories,
        companionId: companionId,
        enabled: profile.isAthlete && hasSchedule,
      ),
      DailySummaryScheduler.sync(
        data: safe.data,
        companionId: companionId,
        isRegulator: isRegulator,
        enabled: hasSchedule,
      ),
      DetectorReminderScheduler.sync(
        companionId: companionId,
        hour: detectorConfig?.notificationHour ?? 20,
        minute: detectorConfig?.notificationMinute ?? 0,
        enabled: profile.isAthlete && detectorConfig != null,
      ),
    ]).then((_) async {
      if (!mounted) return;

      final refreshed = user.profile ?? profile;
      final lastAction = refreshed.lastMeaningfulActionAt;

      await SilenceReactivationScheduler.sync(
        lastMeaningfulActionAt: lastAction,
        companionId: companionId,
        isRegulator: isRegulator,
        enabled: true,
      );

      await StreakRiskScheduler.sync(
        lastApprovedContributionDateIso:
            safe.data.lastApprovedContributionDateIso,
        companionId: companionId,
        enabled: profile.isAthlete,
      );

      await AuditOverdueScheduler.sync(
        earliestPendingSubmittedAt: safe.earliestPendingAuditSubmittedAt(),
        companionId: companionId,
        enabled: isRegulator,
      );

      await safe.catchUpDailySummaryIfDue(
        companionId: companionId,
        isRegulator: isRegulator,
      );

      await user.catchUpSilenceReactivationIfDue(
        companionId: companionId,
        isRegulator: isRegulator,
      );

      await safe.catchUpNewAuditPushIfDue(
        companionId: companionId,
        isRegulator: isRegulator,
      );

      await safe.catchUpApprovalPushIfDue(
        companionId: companionId,
        isAthlete: profile.isAthlete,
      );

      await safe.catchUpRejectionPushIfDue(
        companionId: companionId,
        isAthlete: profile.isAthlete,
      );

      await safe.catchUpStreakRiskPushIfDue(
        companionId: companionId,
        isAthlete: profile.isAthlete,
      );

      await safe.catchUpAuditOverduePushIfDue(
        companionId: companionId,
        isRegulator: isRegulator,
      );

      await safe.catchUpContractRequestPushIfDue(
        companionId: companionId,
        isRegulator: isRegulator,
      );

      await safe.catchUpContractRequestRejectedPushIfDue(
        companionId: companionId,
        isAthlete: profile.isAthlete,
      );

      await safe.catchUpContractActivatedPushIfDue(
        companionId: companionId,
        isAthlete: profile.isAthlete,
      );

      await safe.catchUpProThresholdPushIfDue(
        companionId: companionId,
        isAthlete: profile.isAthlete,
      );

      if (profile.isAthlete) {
        await safe.ensureMarketGoalActionBaseline();
      }

      await MarketGoalReminderScheduler.sync(
        lastMarketGoalActionAt: safe.lastMarketGoalActionAt(),
        companionId: companionId,
        enabled: profile.isAthlete && safe.hasMarketGoalProgress(),
      );

      await safe.catchUpMarketGoalReminderIfDue(
        companionId: companionId,
        isAthlete: profile.isAthlete,
      );
    }).whenComplete(() {
      if (mounted) _syncInFlight = false;
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
