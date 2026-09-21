import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/pending_screen.dart';

class HighlightsScreen extends ConsumerWidget {
  const HighlightsScreen({super.key, required this.documentId});

  final int documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => const PendingScreen(
        title: 'Highlights',
        note: 'Highlights arrive in Phase 5.',
      );
}
