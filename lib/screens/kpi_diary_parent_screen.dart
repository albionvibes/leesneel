import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../companion_copy.dart';
import '../models/kpi_models.dart';
import '../models/user_profile.dart';
import '../providers/safe_provider.dart';
import '../widgets/glass_card.dart';
import '../widgets/kpi_progress_chart.dart';
import 'kpi_goal_change_sheet.dart';

const _parentGreen = Color(0xFF16FF76);

/// Экран KPI-дневника для родителя: график, тап-комментарий, смена цели.
class KpiDiaryParentScreen extends StatelessWidget {
  const KpiDiaryParentScreen({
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
      child: _KpiParentView(profile: profile),
    );
  }
}

class _KpiParentView extends StatefulWidget {
  const _KpiParentView({required this.profile});

  final UserProfile profile;

  @override
  State<_KpiParentView> createState() => _KpiParentViewState();
}

class _KpiParentViewState extends State<_KpiParentView>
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
    final skillGoals =
        data.kpiGoals.where((g) => g.skillId == currentSkill.id).toList();
    final activeGoal =
        skillGoals.where((g) => g.isActive).firstOrNull;
    final streak = data.kpiStreaks
        .where((s) => s.skillId == currentSkill.id)
        .firstOrNull;
    final pendingRequest = data.kpiGoalChangeRequests
        .where((r) =>
            r.skillId == currentSkill.id &&
            r.status == KpiGoalChangeStatus.pending)
        .firstOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFF080D2A),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            if (skills.length > 1) _buildTabBar(context, skills),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (pendingRequest != null)
                      _buildPendingBanner(
                          context, safe, currentSkill, activeGoal, pendingRequest),
                    const SizedBox(height: 16),
                    if (activeGoal != null)
                      _buildGoalRow(context, streak, activeGoal),
                    const SizedBox(height: 20),
                    _buildChart(currentSkill, skillEntries, skillGoals),
                    const SizedBox(height: 24),
                    _buildEntries(context, safe, currentSkill, skillEntries.take(10).toList()),
                    const SizedBox(height: 20),
                    if (activeGoal != null)
                      _buildChangeGoalButton(
                          context, safe, currentSkill, activeGoal),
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

  Widget _buildHeader(BuildContext context) {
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
      labelColor: _parentGreen,
      unselectedLabelColor: Colors.white.withValues(alpha: 0.4),
      indicatorColor: _parentGreen,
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
                'Атлет предлагает изменить цель — нажми чтобы ответить',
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

  Widget _buildGoalRow(
      BuildContext context, KpiStreak? streak, KpiGoal goal) {
    final theme = Theme.of(context);
    final count = streak?.currentCount ?? 0;
    final length = goal.streakLength;
    final tStr = goal.targetValue % 1 == 0
        ? goal.targetValue.toInt().toString()
        : goal.targetValue.toStringAsFixed(1);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Цель',
                  style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.5)),
                ),
                Text(
                  '$tStr',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.white.withValues(alpha: 0.08),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Стрик',
                  style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.5)),
                ),
                Row(
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      color: count > 0
                          ? _parentGreen
                          : Colors.white.withValues(alpha: 0.2),
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$count / $length',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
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

  Widget _buildEntries(
    BuildContext context,
    SafeProvider safe,
    KpiSkill skill,
    List<KpiEntry> entries,
  ) {
    final theme = Theme.of(context);
    if (entries.isEmpty) {
      return Center(
        child: Text(
          'Атлет ещё не добавил записей',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: Colors.white.withValues(alpha: 0.35)),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Записи атлета',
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
                  GestureDetector(
                    onTap: () => _showCommentSheet(context, safe, skill, e),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Icon(
                            e.achievedGoal
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            color: e.achievedGoal
                                ? _parentGreen
                                : Colors.grey,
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
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: Colors.white
                                            .withValues(alpha: 0.5),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _formatDate(e.createdAt),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Icon(
                                Icons.chat_bubble_outline_rounded,
                                color: Colors.white.withValues(alpha: 0.25),
                                size: 14,
                              ),
                            ],
                          ),
                        ],
                      ),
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

  void _showCommentSheet(
    BuildContext context,
    SafeProvider safe,
    KpiSkill skill,
    KpiEntry entry,
  ) {
    final theme = Theme.of(context);
    final ctrl = TextEditingController(text: entry.parentComment ?? '');
    final companionId = widget.profile.companionId;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0D1016),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final bottomPad = MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom + bottomPad),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        companionId == 'nilli'
                            ? 'assets/img/companion_nilli.jpg'
                            : 'assets/img/companion_neil.jpg',
                        width: 28,
                        height: 28,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: _parentGreen.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Center(
                              child: Text('🦊',
                                  style: TextStyle(fontSize: 14))),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${CompanionCopy.firstName(companionId)}: '
                      'Оставь заметку для атлета',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Например: отличная работа, но в следующий раз...',
                    hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.3),
                        fontSize: 14),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.15)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.15)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _parentGreen),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    final comment = ctrl.text.trim();
                    if (comment.isNotEmpty) {
                      await safe.addKpiParentComment(
                        entryId: entry.id,
                        comment: comment,
                        athleteCompanionId: companionId,
                      );
                    }
                    if (!ctx.mounted) return;
                    Navigator.of(ctx).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _parentGreen,
                    foregroundColor: const Color(0xFF0D1016),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: Text(
                    'Сохранить',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: const Color(0xFF0D1016),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildChangeGoalButton(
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
        proposedBy: 'regulator',
        proposerName: widget.profile.displayName,
        companionId: widget.profile.companionId,
      ),
      icon: const Icon(Icons.edit_rounded, color: _parentGreen, size: 16),
      label: Text(
        'Изменить цель',
        style: theme.textTheme.labelLarge?.copyWith(color: _parentGreen),
      ),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: _parentGreen.withValues(alpha: 0.4)),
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
          'KPI-Дневник не настроен.\nПерейди во вкладку «Практики» чтобы активировать.',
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
