import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/pending_screen.dart';

/// The reader - the core of the product, built in Phase 2 and made to remember its place in
/// Phase 3.
class ReaderScreen extends ConsumerWidget {
  const ReaderScreen({super.key, required this.documentId, this.initialPage});

  final int documentId;
  final int? initialPage;

  @override
  Widget build(BuildContext context, WidgetRef ref) => const PendingScreen(
        title: 'Reader',
        note: 'The PDF reader arrives in Phase 2.',
      );
}
