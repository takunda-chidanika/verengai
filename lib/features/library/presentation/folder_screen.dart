import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/pending_screen.dart';

class FolderScreen extends ConsumerWidget {
  const FolderScreen({super.key, required this.folderId});

  final int folderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => const PendingScreen(
        title: 'Folder',
        note: 'Folders arrive in Phase 4.',
      );
}
