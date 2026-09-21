import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/pending_screen.dart';

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key, required this.documentId});

  final int documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => const PendingScreen(
        title: 'Bookmarks',
        note: 'Bookmarks arrive in Phase 5.',
      );
}
