/// Aggregated reading figures for one window of time, as shown on the statistics screen.
class StatsSummary {
  const StatsSummary({
    required this.activeSeconds,
    required this.pagesRead,
    required this.documentsCompleted,
    required this.streakDays,
  });

  static const empty = StatsSummary(
    activeSeconds: 0,
    pagesRead: 0,
    documentsCompleted: 0,
    streakDays: 0,
  );

  final int activeSeconds;
  final int pagesRead;
  final int documentsCompleted;
  final int streakDays;
}

/// One entry in the reading history, pairing a session with the book it belongs to.
class HistoryEntry {
  const HistoryEntry({
    required this.documentId,
    required this.title,
    required this.startedAt,
    required this.activeSeconds,
    required this.endPage,
  });

  final int documentId;
  final String title;
  final DateTime startedAt;
  final int activeSeconds;
  final int endPage;
}
