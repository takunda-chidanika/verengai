import 'dart:math' as math;
import 'dart:ui';

/// A clamped view: how far in, and what point sits at the centre of the screen.
typedef ClampedView = ({double zoom, Offset position});

/// Keeps reading to a single axis.
///
/// Two rules, and they are the same rule seen from different sides:
///
///  1. **Never zoom out past fit-width.** If the page were allowed to become narrower than the
///     screen there would be empty space either side, and empty space is something to drift into.
///  2. **Pin the horizontal position while the content fits.** With nothing off-screen horizontally
///     there is nothing to scroll to, so a sideways gesture should move nothing at all.
///
/// The pin lifts by itself once the reader zooms in: the content is then genuinely wider than the
/// viewport, so panning sideways is how you reach the rest of a line. That is why this is a clamp
/// rather than locking the pan axis outright - locking it would make the right-hand side of every
/// zoomed page permanently unreachable.
///
/// Pure arithmetic, with no viewer involved, so the awkward cases can actually be tested.
ClampedView clampToVertical({
  required double zoom,
  required Offset position,
  required Size viewSize,
  required Size documentSize,
}) {
  if (documentSize.width <= 0 || documentSize.height <= 0 || viewSize.width <= 0) {
    return (zoom: zoom, position: position);
  }

  // The scale at which the document exactly spans the screen. Anything less leaves slack.
  final fitWidth = viewSize.width / documentSize.width;
  final clampedZoom = math.max(zoom, fitWidth);

  // Half the viewport, measured in document coordinates.
  final halfWidth = viewSize.width / 2 / clampedZoom;
  final halfHeight = viewSize.height / 2 / clampedZoom;

  // A hair of tolerance: at exactly fit-width, floating point can make the content a fraction
  // wider than the viewport and reintroduce a pixel of travel.
  final fits = documentSize.width * clampedZoom <= viewSize.width + 0.5;

  final x = fits
      ? documentSize.width / 2
      : position.dx
          .clamp(halfWidth, math.max(halfWidth, documentSize.width - halfWidth))
          .toDouble();

  final y = position.dy
      .clamp(halfHeight, math.max(halfHeight, documentSize.height - halfHeight))
      .toDouble();

  return (zoom: clampedZoom, position: Offset(x, y));
}
