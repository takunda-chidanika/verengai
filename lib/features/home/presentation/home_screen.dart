import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:verengai/core/widgets/empty_state.dart';
import 'package:verengai/features/import/providers/import_controller.dart';
import 'package:verengai/features/library/providers/library_providers.dart';
import 'package:verengai/features/library/widgets/document_actions_sheet.dart';
import 'package:verengai/features/library/widgets/document_list_tile.dart';
import 'package:verengai/features/statistics/providers/statistics_providers.dart';
import 'package:verengai/features/home/widgets/continue_reading_card.dart';

/// The landing screen described in BRD section 9: what you were reading, what you opened lately,
/// and the two or three things you might want to do next.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final continueReading = ref.watch(continueReadingProvider).value ?? const [];
    final recent = ref.watch(recentDocumentsProvider).value ?? const [];
    final importing = ref.watch(importControllerProvider);
    final streak = ref.watch(statsProvider(StatsWindow.thisWeek)).value?.streakDays ?? 0;

    final nothingYet = continueReading.isEmpty && recent.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Verengai',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (streak > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: ActionChip(
                avatar: const Icon(Icons.local_fire_department_outlined, size: 18),
                label: Text(streak == 1 ? '1 day' : '$streak days'),
                onPressed: () => context.push('/statistics'),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search your library',
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            icon: const Icon(Icons.insights_outlined),
            tooltip: 'Reading statistics',
            onPressed: () => context.push('/statistics'),
          ),
        ],
      ),
      body: nothingYet
          ? EmptyState(
              showLogo: true,
              title: 'Nothing on the go',
              message: 'Import a PDF and it will appear here, ready to carry on from wherever '
                  'you stop.',
              action: FilledButton.icon(
                onPressed: importing
                    ? null
                    : () => ref.read(importControllerProvider.notifier).pickAndImport(),
                icon: const Icon(Icons.add),
                label: const Text('Import PDF'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (continueReading.isNotEmpty) ...[
                  const _SectionHeading('Continue reading'),
                  SizedBox(
                    height: 168,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: continueReading.length,
                      separatorBuilder: (context, index) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final document = continueReading[index];
                        return ContinueReadingCard(
                          document: document,
                          onTap: () => context.push('/reader/${document.id}'),
                        );
                      },
                    ),
                  ),
                ],
                if (recent.isNotEmpty) ...[
                  _SectionHeading(
                    'Recent',
                    action: TextButton(
                      onPressed: () => context.push('/history'),
                      child: const Text('History'),
                    ),
                  ),
                  for (final document in recent)
                    DocumentListTile(
                      document: document,
                      onTap: () => context.push('/reader/${document.id}'),
                      onLongPress: () => DocumentActionsSheet.show(context, document),
                    ),
                ],
              ],
            ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.label, {this.action});

  final String label;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 20, action == null ? 16 : 4, 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
          ?action,
        ],
      ),
    );
  }
}
