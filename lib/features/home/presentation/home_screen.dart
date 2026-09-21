import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/empty_state.dart';

/// The landing screen: Continue Reading, Recent, and the quick actions from BRD section 9.
///
/// Filled in during Phase 4, once there is a library to draw from.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Verengai',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600),
        ),
      ),
      body: const EmptyState(
        showLogo: true,
        title: 'Nothing on the go',
        message: 'Import a PDF and it will show up here, ready to carry on from wherever you stop.',
      ),
    );
  }
}
