import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/empty_state.dart';

/// The library: shelves, sorting, folders and search, per BRD sections 10 and 11.
///
/// Filled in during Phase 4.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Library')),
      body: const EmptyState(
        showLogo: true,
        title: 'Your library is empty',
        message: 'Import a PDF to get started.',
      ),
    );
  }
}
