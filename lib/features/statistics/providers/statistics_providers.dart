import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/data/providers.dart';
import 'package:verengai/domain/models/stats_summary.dart';
import 'package:verengai/domain/services/streak_calculator.dart';

/// The window a statistics card covers.
enum StatsWindow { thisWeek, allTime }

/// Monday of the current week, at midnight.
///
/// Weeks start on Monday because the users are students and that is how a teaching week runs.
DateTime startOfWeek(DateTime now) {
  final today = StreakCalculator.dateOnly(now);
  return DateTime(today.year, today.month, today.day - (today.weekday - 1));
}

final statsProvider = FutureProvider.autoDispose.family<StatsSummary, StatsWindow>(
  (ref, window) async {
    final sessions = ref.watch(sessionRepositoryProvider);
    final documents = ref.watch(documentRepositoryProvider);

    final now = DateTime.now();
    final from = switch (window) {
      StatsWindow.thisWeek => startOfWeek(now),
      // Comfortably before any reading this app could have recorded.
      StatsWindow.allTime => DateTime(2000),
    };

    final (seconds, pages, completed, days) = await (
      sessions.activeSecondsBetween(from, now),
      sessions.pagesReadBetween(from, now),
      documents.countCompletedBetween(from, now),
      sessions.readingDays(),
    ).wait;

    return StatsSummary(
      activeSeconds: seconds,
      pagesRead: pages,
      documentsCompleted: completed,
      // The streak is always counted over the whole history - a run of reading days does not
      // restart because the week did.
      streakDays: StreakCalculator.streak(days, now: now),
    );
  },
);

final readingHistoryProvider = StreamProvider.autoDispose<List<HistoryEntry>>(
  (ref) => ref.watch(sessionRepositoryProvider).watchHistory(),
);
