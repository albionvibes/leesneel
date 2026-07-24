import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_environment.dart';
import '../notifications/daily_summary_scheduler.dart';
import '../notifications/audit_overdue_scheduler.dart';
import '../notifications/contract_activated_scheduler.dart';
import '../notifications/contract_request_scheduler.dart';
import '../notifications/contribution_approved_scheduler.dart';
import '../notifications/contribution_rejected_scheduler.dart';
import '../notifications/new_audit_reminder_scheduler.dart';
import '../notifications/market_goal_reminder_scheduler.dart';
import '../notifications/pro_threshold_scheduler.dart';
import '../notifications/reward_claim_approved_scheduler.dart';
import '../notifications/reward_claim_rejected_scheduler.dart';
import '../notifications/reward_claim_request_scheduler.dart';
import '../notifications/schedule_reminder_scheduler.dart';
import '../notifications/streak_risk_scheduler.dart';
import '../notifications/silence_reactivation_scheduler.dart';
import '../providers/safe_provider.dart';
import '../providers/user_provider.dart';
import '../repositories/dev_account_repository.dart';

Future<void> showDevToolsSheet(BuildContext context) async {
  if (!AppConfig.isDev) return;

  final devRepo = DevAccountRepository();
  final accounts = await devRepo.listAccounts();
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0D1016),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      final user = context.read<UserProvider>();
      final activeId = user.profile?.userId;

      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.9,
        builder: (_, scrollController) {
          return SafeArea(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Text(
                  'Dev: тестовые аккаунты',
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Каждый онбординг = новый userId и familyId. '
                  '«Выйти» — выход без удаления; удаление — иконка корзины.',
                  style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                        color: Colors.white54,
                      ),
                ),
                const SizedBox(height: 16),
                if (accounts.isEmpty)
                  const Text(
                    'Нет сохранённых аккаунтов.',
                    style: TextStyle(color: Colors.white70),
                  )
                else
                  ...accounts.map((a) {
                    final isActive = a.userId == activeId;
                    final shortUser = a.userId.length > 12
                        ? '…${a.userId.substring(a.userId.length - 8)}'
                        : a.userId;
                    final shortFamily = a.familyId.length > 16
                        ? '…${a.familyId.substring(a.familyId.length - 10)}'
                        : a.familyId;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${a.roleTitle}: ${a.displayName}',
                        style: TextStyle(
                          color:
                              isActive ? const Color(0xFF16FF76) : Colors.white,
                          fontWeight:
                              isActive ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      subtitle: Text(
                        'user $shortUser · family $shortFamily',
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 11,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isActive)
                            const Icon(
                              Icons.check,
                              color: Color(0xFF16FF76),
                              size: 20,
                            ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.white38,
                              size: 20,
                            ),
                            onPressed: () async {
                              await user.deleteDevAccount(a.userId);
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                                showDevToolsSheet(context);
                              }
                            },
                          ),
                        ],
                      ),
                      onTap: isActive
                          ? null
                          : () async {
                              await user.activateDevAccount(a.userId);
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                            },
                    );
                  }),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await ScheduleReminderScheduler.scheduleTestReminder(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Тестовый пуш от '
                            '${companionId == 'nilli' ? 'Нилли' : 'Нила'} '
                            'через ~5 сек. Сверните приложение.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF16FF76),
                    side: BorderSide(
                      color: const Color(0xFF16FF76).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: за 3 ч (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await ScheduleReminderScheduler.scheduleTestLastCall(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Тест last call от '
                            '${companionId == 'nilli' ? 'Нилли' : 'Нила'} '
                            'через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFCA5A5),
                    side: BorderSide(
                      color: const Color(0xFFFCA5A5).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: last call (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final profile = user.profile;
                    final companionId = profile?.companionId ?? 'neil';
                    final safe = context.read<SafeProvider>();
                    await DailySummaryScheduler.scheduleTestSummary(
                      companionId: companionId,
                      isRegulator: profile?.isRegulator ?? false,
                      data: safe.data,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест отчёта за вчера через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF93C5FD),
                    side: BorderSide(
                      color: const Color(0xFF93C5FD).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: отчёт за вчера (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final profile = user.profile;
                    final companionId = profile?.companionId ?? 'neil';
                    await SilenceReactivationScheduler.scheduleTestSilencePush(
                      companionId: companionId,
                      isRegulator: profile?.isRegulator ?? false,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «24 ч молчания» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE9D5FF),
                    side: BorderSide(
                      color: const Color(0xFFE9D5FF).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: 24 ч молчания (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await NewAuditReminderScheduler.scheduleTestNewAudit(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «новый вклад на проверке» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFCD34D),
                    side: BorderSide(
                      color: const Color(0xFFFCD34D).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: новый вклад в аудите (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await ContributionApprovedScheduler.scheduleTestApproved(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «вклад подтверждён» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF6EE7B7),
                    side: BorderSide(
                      color: const Color(0xFF6EE7B7).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: вклад подтверждён (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await ContributionRejectedScheduler.scheduleTestRejected(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «вклад отклонён» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFCA5A5),
                    side: BorderSide(
                      color: const Color(0xFFFCA5A5).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: вклад отклонён (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await StreakRiskScheduler.scheduleTestStreakRisk(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «2+ дня без вкладов» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFDBA74),
                    side: BorderSide(
                      color: const Color(0xFFFDBA74).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: риск потери стрика (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await AuditOverdueScheduler.scheduleTestAuditOverdue(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «аудит висит > 12 ч» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFC4B5FD),
                    side: BorderSide(
                      color: const Color(0xFFC4B5FD).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: аудит висит > 12 ч (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await ContractRequestScheduler.scheduleTestContractRequest(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «запрос контракта» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF7DD3FC),
                    side: BorderSide(
                      color: const Color(0xFF7DD3FC).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: запрос контракта (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await ContractActivatedScheduler.scheduleTestContractActivated(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «контракт активирован» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF86EFAC),
                    side: BorderSide(
                      color: const Color(0xFF86EFAC).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: контракт активирован (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await RewardClaimRequestScheduler.scheduleTestRewardClaimRequest(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «заявка на награду» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFDE68A),
                    side: BorderSide(
                      color: const Color(0xFFFDE68A).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: заявка на награду (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await RewardClaimApprovedScheduler.scheduleTestApproved(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «награда получена» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF86EFAC),
                    side: BorderSide(
                      color: const Color(0xFF86EFAC).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: награда получена (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await RewardClaimRejectedScheduler.scheduleTestRejected(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «заявка на награду отклонена» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFCA5A5),
                    side: BorderSide(
                      color: const Color(0xFFFCA5A5).withOpacity(0.5),
                    ),
                  ),
                  child: const Text(
                    'Тест push: заявка на награду отклонена (5 сек)',
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await ProThresholdScheduler.scheduleTestProThreshold(
                      companionId: companionId,
                      proPercent: 90,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «PRO 90%» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFDE047),
                    side: BorderSide(
                      color: const Color(0xFFFDE047).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: порог PRO (5 сек)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final companionId =
                        user.profile?.companionId ?? 'neil';
                    await MarketGoalReminderScheduler
                        .scheduleTestMarketGoalReminder(
                      companionId: companionId,
                    );
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Тест «тихое напоминание о рынке» через ~5 сек.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFA5B4FC),
                    side: BorderSide(
                      color: const Color(0xFFA5B4FC).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Тест push: рынок/цель (5 сек)'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () async {
                    final familyId = user.profile?.familyId ?? '';
                    final shortFamily = familyId.length > 16
                        ? '…${familyId.substring(familyId.length - 10)}'
                        : familyId;
                    final ok = await showDialog<bool>(
                      context: sheetContext,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: const Color(0xFF0D1016),
                        title: const Text(
                          'Сбросить сейф?',
                          style: TextStyle(color: Colors.white),
                        ),
                        content: Text(
                          familyId.isNotEmpty
                              ? 'Семья $shortFamily: Монеты Нила, стрик, PRO, '
                                  'контракты, расписание и локальные фото вкладов — '
                                  'как после первого входа.'
                              : 'Монеты Нила, контракты и прочие данные сейфа — '
                                  'как после первого входа.',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Отмена'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFEF4444),
                            ),
                            child: const Text('Сбросить'),
                          ),
                        ],
                      ),
                    );
                    if (ok != true || !context.mounted) return;
                    await context.read<SafeProvider>().resetAllToDefaults();
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Сейф сброшен до дефолта'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFCA5A5),
                    side: BorderSide(
                      color: const Color(0xFFEF4444).withOpacity(0.5),
                    ),
                  ),
                  child: const Text('Сбросить сейф (NC, контракты…)'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () async {
                    await user.startNewDevOnboarding();
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                    }
                  },
                  child: const Text('Новый онбординг'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
