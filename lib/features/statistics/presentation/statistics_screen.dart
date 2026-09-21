import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/utils/date_format.dart';
import 'package:verengai/domain/models/stats_summary.dart';
import 'package:verengai/features/statistics/providers/statistics_providers.dart';

/// Reading statistics, per BRD section 24.
///
/// Deliberately four numbers and no charts. The BRD asks for statistics that stay focused on
/// reading rather than turning into a productivity system, and a graph invites a kind of attention
/// that the rest of this app is trying to avoid.
class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final week = ref.watch(statsProvider(StatsWindow.thisWeek)).value ?? StatsSummary.empty;
    final allTime = ref.watch(statsProvider(StatsWindow.allTime)).value ?? StatsSummary.empty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reading statistics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Reading history',
            onPressed: () => context.push('/history'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Section('This week', summary: week, showStreak: true),
          const SizedBox(height: 24),
          _Section('All time', summary: allTime, showStreak: false),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.label, {required this.summary, required this.showStreak});

  final String label;
  final StatsSummary summary;
  final bool showStreak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            label,
            style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary),
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.6,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _Stat(
              icon: Icons.schedule,
              label: 'Reading time',
              value: summary.activeSeconds == 0
                  ? 'None yet'
                  : DateFormatting.duration(summary.activeSeconds),
            ),
            _Stat(
              icon: Icons.auto_stories_outlined,
              label: 'Pages read',
              value: '${summary.pagesRead}',
            ),
            _Stat(
              icon: Icons.check_circle_outline,
              label: 'Documents completed',
              value: '${summary.documentsCompleted}',
            ),
            if (showStreak)
              _Stat(
                icon: Icons.local_fire_department_outlined,
                label: 'Reading streak',
                value: summary.streakDays == 1 ? '1 day' : '${summary.streakDays} days',
              ),
          ],
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall,
            ),
            Text(
              label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
