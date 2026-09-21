import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/pending_screen.dart';

class DocumentDetailsScreen extends ConsumerWidget {
  const DocumentDetailsScreen({super.key, required this.documentId});

  final int documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => const PendingScreen(
        title: 'Details',
        note: 'Document details arrive in Phase 4.',
      );
}
