import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/pending_screen.dart';

class LibrarySearchScreen extends ConsumerWidget {
  const LibrarySearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => const PendingScreen(
        title: 'Search',
        note: 'Library search arrives in Phase 4.',
      );
}
