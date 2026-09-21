import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/utils/date_format.dart';
import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/domain/models/stats_summary.dart';
import 'package:verengai/features/statistics/providers/statistics_providers.dart';

/// Reading history, per BRD section 23: what was read, when, grouped by day.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(readingHistoryProvider).value ?? const <HistoryEntry>[];
    final theme = Theme.of(context);

    if (entries.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reading history')),
        body: const EmptyState(
          icon: Icons.history,
          title: 'Nothing read yet',
          message: 'Once you start reading, your sessions show up here.',
        ),
      );
    }

    // Already ordered newest first, so runs of the same day are contiguous and grouping is one
    // pass with no sorting.
    final grouped = <String, List<HistoryEntry>>{};
    for (final entry in entries) {
      grouped.putIfAbsent(DateFormatting.dayHeading(entry.startedAt), () => []).add(entry);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Reading history')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          for (final day in grouped.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
              child: Text(
                day.key,
                style: theme.textTheme.labelLarge
                    ?.copyWith(color: theme.colorScheme.primary),
              ),
            ),
            for (final entry in day.value)
              ListTile(
                title: Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  [
                    DateFormatting.time(entry.startedAt),
                    if (entry.activeSeconds > 0)
                      DateFormatting.duration(entry.activeSeconds),
                    'page ${entry.endPage}',
                  ].join('  ·  '),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/reader/${entry.documentId}'),
              ),
          ],
        ],
      ),
    );
  }
}
