import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:verengai/core/platform/share_intent_channel.dart';
import 'package:verengai/domain/services/import_pdf_service.dart';
import 'package:verengai/features/import/providers/import_controller.dart';

/// Watches for PDFs sent in from other apps and brings them into the library.
///
/// Sits above the router rather than on any one screen, because a share can arrive whatever the
/// user is looking at - including nothing at all, on a cold start.
class ShareIntentListener extends ConsumerStatefulWidget {
  const ShareIntentListener({
    super.key,
    required this.child,
    required this.onImported,
    this.channel = const ShareIntentChannel(),
  });

  final Widget child;

  /// Called once per imported file, with the document id when there is one to open.
  final void Function(ImportResult result) onImported;

  final ShareIntentChannel channel;

  @override
  ConsumerState<ShareIntentListener> createState() => _ShareIntentListenerState();
}

class _ShareIntentListenerState extends ConsumerState<ShareIntentListener> {
  StreamSubscription<IncomingShare>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = widget.channel.shares().listen(_handle);
    // Deferred to after the first frame so the router is mounted and can be navigated.
    WidgetsBinding.instance.addPostFrameCallback((_) => _drainLaunchShares());
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _drainLaunchShares() async {
    for (final share in await widget.channel.initialShares()) {
      await _handle(share);
    }
  }

  Future<void> _handle(IncomingShare share) async {
    final result = await ref
        .read(importControllerProvider.notifier)
        .importIncoming(share.path, displayName: share.name);
    if (mounted) widget.onImported(result);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
