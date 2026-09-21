/// Where the reader was, in a form that survives a change of screen, orientation or page mode.
///
/// See `ReadingStateRecorder` for how this is captured and restored. The offsets are fractions of
/// the current page's own width and height, and the zoom is a multiple of fit-width, so nothing
/// here depends on the device it was recorded on.
class ReadingSnapshot {
  const ReadingSnapshot({
    required this.documentId,
    required this.pageNumber,
    required this.pageOffsetX,
    required this.pageOffsetY,
    required this.zoomRelative,
  });

  final int documentId;
  final int pageNumber;
  final double pageOffsetX;
  final double pageOffsetY;
  final double zoomRelative;

  /// Zoom as the percentage the settings sheet displays, e.g. 125 for 1.25x fit-width.
  int get zoomPercent => (zoomRelative * 100).round();

  @override
  bool operator ==(Object other) =>
      other is ReadingSnapshot &&
      other.documentId == documentId &&
      other.pageNumber == pageNumber &&
      _close(other.pageOffsetX, pageOffsetX) &&
      _close(other.pageOffsetY, pageOffsetY) &&
      _close(other.zoomRelative, zoomRelative);

  /// Sub-pixel jitter is not a change worth writing to disk.
  static bool _close(double a, double b) => (a - b).abs() < 0.0005;

  @override
  int get hashCode => Object.hash(
        documentId,
        pageNumber,
        (pageOffsetX * 2000).round(),
        (pageOffsetY * 2000).round(),
        (zoomRelative * 2000).round(),
      );

  @override
  String toString() => 'ReadingSnapshot(doc $documentId, page $pageNumber, '
      'offset ${pageOffsetX.toStringAsFixed(3)}/${pageOffsetY.toStringAsFixed(3)}, '
      'zoom ${zoomRelative.toStringAsFixed(3)})';
}
