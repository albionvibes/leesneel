import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../companion_copy.dart';
import '../models/kpi_models.dart';
import '../models/user_profile.dart';
import '../providers/safe_provider.dart';
import '../widgets/glass_card.dart';
import '../widgets/kpi_progress_chart.dart';
import 'kpi_goal_change_sheet.dart';

const _green = Color(0xFF16FF76);

/// Полноэкранный дневник KPI для атлета.
class KpiDiaryScreen extends StatelessWidget {
  const KpiDiaryScreen({
    super.key,
    required this.safe,
    required this.profile,
  });

  final SafeProvider safe;
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SafeProvider>.value(
      value: safe,
      child: _KpiDiaryView(profile: profile),
    );
  }
}

class _KpiDiaryView extends StatefulWidget {
  const _KpiDiaryView({required this.profile});

  final UserProfile profile;

  @override
  State<_KpiDiaryView> createState() => _KpiDiaryViewState();
}

class _KpiDiaryViewState extends State<_KpiDiaryView>
    with SingleTickerProviderStateMixin {
  TabController? _tabCtrl;
  int _tabIndex = 0;

  @override
  void dispose() {
    _tabCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safe = context.watch<SafeProvider>();
    final data = safe.data;
    final skills = data.kpiSkills;

    if (skills.isEmpty) {
      return _buildEmpty(context);
    }

    if (skills.length > 1 && _tabCtrl == null) {
      _tabCtrl = TabController(length: skills.length, vsync: this);
      _tabCtrl!.addListener(() {
        if (!_tabCtrl!.indexIsChanging) {
          setState(() => _tabIndex = _tabCtrl!.index);
        }
      });
    }

    final currentSkill = skills[_tabIndex.clamp(0, skills.length - 1)];
    final skillEntries = data.kpiEntries
        .where((e) => e.skillId == currentSkill.id)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final skillGoals = data.kpiGoals
        .where((g) => g.skillId == currentSkill.id)
        .toList();
    final activeGoal = skillGoals
        .where((g) => g.isActive)
        .firstOrNull;
    final streak = data.kpiStreaks
        .where((s) => s.skillId == currentSkill.id)
        .firstOrNull;
    final pendingRequest = data.kpiGoalChangeRequests
        .where((r) =>
            r.skillId == currentSkill.id && r.status == KpiGoalChangeStatus.pending)
        .firstOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFF080D2A),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, skills),
            if (skills.length > 1)
              _buildTabBar(context, skills),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (pendingRequest != null)
                      _buildPendingBanner(context, safe, currentSkill, activeGoal, pendingRequest),
                    const SizedBox(height: 16),
                    if (activeGoal != null)
                      _buildStreakSection(context, streak, activeGoal),
                    const SizedBox(height: 20),
                    _buildChart(currentSkill, skillEntries, skillGoals),
                    const SizedBox(height: 24),
                    _buildRecentEntries(context, currentSkill, skillEntries.take(5).toList()),
                    const SizedBox(height: 20),
                    if (activeGoal != null)
                      _buildProposeGoalButton(context, safe, currentSkill, activeGoal),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, List<KpiSkill> skills) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Text(
              'KPI-Дневник',
              style: theme.textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(BuildContext context, List<KpiSkill> skills) {
    return TabBar(
      controller: _tabCtrl,
      isScrollable: true,
      labelColor: _green,
      unselectedLabelColor: Colors.white.withValues(alpha: 0.4),
      indicatorColor: _green,
      tabs: skills.map((s) => Tab(text: s.name)).toList(),
    );
  }

  Widget _buildPendingBanner(
    BuildContext context,
    SafeProvider safe,
    KpiSkill skill,
    KpiGoal? activeGoal,
    KpiGoalChangeRequest request,
  ) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: activeGoal == null
          ? null
          : () => showKpiGoalChangeSheet(
                context: context,
                safe: safe,
                skill: skill,
                currentGoal: activeGoal,
                proposedBy: request.proposedBy,
                proposerName: widget.profile.displayName,
                companionId: widget.profile.companionId,
                pendingRequest: request,
              ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF4A90D9).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: const Color(0xFF4A90D9).withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.swap_horiz_rounded,
                color: Color(0xFF4A90D9), size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Есть запрос на смену цели — нажми чтобы ответить',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF4A90D9),
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Color(0xFF4A90D9), size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakSection(
      BuildContext context, KpiStreak? streak, KpiGoal goal) {
    final theme = Theme.of(context);
    final count = streak?.currentCount ?? 0;
    final length = goal.streakLength;
    final progress = length > 0 ? (count / length).clamp(0.0, 1.0) : 0.0;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.local_fire_department_rounded,
                  color: count > 0 ? _green : Colors.white.withValues(alpha: 0.25),
                  size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Стрик: $count / $length',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '+${goal.streakRewardNc} NC',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: _green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              valueColor: const AlwaysStoppedAnimation<Color>(_green),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(
    KpiSkill skill,
    List<KpiEntry> entries,
    List<KpiGoal> goals,
  ) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: KpiProgressChart(
        skill: skill,
        entries: entries,
        goals: goals,
      ),
    );
  }

  Widget _buildRecentEntries(
    BuildContext context,
    KpiSkill skill,
    List<KpiEntry> entries,
  ) {
    final theme = Theme.of(context);
    if (entries.isEmpty) {
      return Center(
        child: Text(
          'Ещё нет записей. Начни после следующей тренировки!',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: Colors.white.withValues(alpha: 0.35)),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Последние записи',
          style: theme.textTheme.titleSmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.6),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: entries.asMap().entries.map((me) {
              final i = me.key;
              final e = me.value;
              final vStr = e.value % 1 == 0
                  ? e.value.toInt().toString()
                  : e.value.toStringAsFixed(1);
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Icon(
                          e.achievedGoal
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          color:
                              e.achievedGoal ? _green : Colors.grey,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$vStr ${skill.unit}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (e.parentComment != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    '💬 ${e.parentComment}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: Colors.white
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          _formatDate(e.createdAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color:
                                Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < entries.length - 1)
                    Divider(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildProposeGoalButton(
    BuildContext context,
    SafeProvider safe,
    KpiSkill skill,
    KpiGoal activeGoal,
  ) {
    final theme = Theme.of(context);
    return OutlinedButton.icon(
      onPressed: () => showKpiGoalChangeSheet(
        context: context,
        safe: safe,
        skill: skill,
        currentGoal: activeGoal,
        proposedBy: 'athlete',
        proposerName: widget.profile.displayName,
        companionId: widget.profile.companionId,
      ),
      icon: const Icon(Icons.edit_rounded, color: _green, size: 16),
      label: Text(
        'Предложить новую цель',
        style: theme.textTheme.labelLarge?.copyWith(color: _green),
      ),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: _green.withValues(alpha: 0.4)),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF080D2A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('KPI-Дневник'),
      ),
      body: Center(
        child: Text(
          'KPI-Дневник не активирован.\nРодитель настроит его из вкладки «Практики».',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: Colors.white.withValues(alpha: 0.45)),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  static String _formatDate(DateTime dt) {
    return '${dt.day}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
  }
}
