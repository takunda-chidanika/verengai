import 'package:verengai/data/db/app_database.dart';
import 'package:verengai/domain/models/enums.dart';

/// Derived views of a document row.
///
/// Progress is computed rather than stored so there is exactly one source of truth: a stored
/// percentage would need updating in lockstep with the page and would drift the moment one write
/// succeeded and the other did not.
extension DocumentX on Document {
  /// 0.0 to 1.0. Zero for a document whose page count is not yet known.
  double get progress {
    if (totalPages <= 0) return 0;
    final value = currentPage / totalPages;
    return value.clamp(0.0, 1.0);
  }

  int get progressPercent => (progress * 100).round();

  /// "47 / 73"
  String get pageLabel => totalPages > 0 ? '$currentPage / $totalPages' : '$currentPage';

  /// "Page 47 of 73"
  String get pageSentence =>
      totalPages > 0 ? 'Page $currentPage of $totalPages' : 'Page $currentPage';

  bool get isStarted => status != DocumentStatus.unread;
  bool get isFinished => status == DocumentStatus.completed;
}
