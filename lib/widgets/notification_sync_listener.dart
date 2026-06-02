import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../notifications/daily_summary_scheduler.dart';
import '../notifications/schedule_reminder_scheduler.dart';
import '../notifications/silence_reactivation_scheduler.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attachListeners();
      _maybeSync();
    });
  }

  void _attachListeners() {
    context.read<UserProvider>().addListener(_maybeSync);
    context.read<SafeProvider>().addListener(_maybeSync);
  }

  @override
  void dispose() {
    context.read<UserProvider>().removeListener(_maybeSync);
    context.read<SafeProvider>().removeListener(_maybeSync);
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
    final syncKey =
        '${profile.role.name}|${profile.companionId}|$scheduleKey|$summaryKey|$activityKey|$silencePushKey';

    if (syncKey == _lastSyncKey) return;
    _lastSyncKey = syncKey;
    _syncInFlight = true;

    final hasSchedule = safe.data.scheduleEvents.isNotEmpty;
    final companionId = profile.companionId;
    final isRegulator = profile.isRegulator;
    final user = context.read<UserProvider>();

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

      await safe.catchUpDailySummaryIfDue(
        companionId: companionId,
        isRegulator: isRegulator,
      );

      await user.catchUpSilenceReactivationIfDue(
        companionId: companionId,
        isRegulator: isRegulator,
      );
    }).whenComplete(() {
      if (mounted) _syncInFlight = false;
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
