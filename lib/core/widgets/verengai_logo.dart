import 'package:flutter/material.dart';

/// The Verengai mark and wordmark.
///
/// Two assets rather than one: the full logo carries its own dark rounded square, which looks wrong
/// on a light surface, so anywhere inside the app that needs the brand on the page uses the cut-out
/// mark instead.
class VerengaiLogo extends StatelessWidget {
  const VerengaiLogo.mark({super.key, this.size = 96, this.muted = false}) : _full = false;

  const VerengaiLogo.full({super.key, this.size = 160})
      : muted = false,
        _full = true;

  final double size;

  /// Dims the mark, for empty states where it is decoration rather than the subject.
  final bool muted;

  final bool _full;

  @override
  Widget build(BuildContext context) {
    if (_full) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.22),
        child: Image.asset(
          'assets/branding/logo_512.png',
          width: size,
          height: size,
          filterQuality: FilterQuality.medium,
        ),
      );
    }

    final image = Image.asset(
      'assets/branding/mark_512.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
    );

    if (!muted) return image;
    return Opacity(opacity: 0.45, child: image);
  }
}
