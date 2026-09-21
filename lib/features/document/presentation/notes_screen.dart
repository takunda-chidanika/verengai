import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/pending_screen.dart';

class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key, required this.documentId});

  final int documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => const PendingScreen(
        title: 'Notes',
        note: 'Notes arrive in Phase 5.',
      );
}
