import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../core/theme/app_theme.dart';
import '../domain/models/enums.dart';
import '../features/settings/providers/settings_providers.dart';
import 'router.dart';

/// The application root.
///
/// Watches the platform brightness directly rather than handing `themeMode` to [MaterialApp],
/// because Sepia is a third theme rather than a variant of light or dark and has to be resolved
/// here, before the widget tree is built.
class VerengaiApp extends ConsumerStatefulWidget {
  const VerengaiApp({super.key});

  @override
  ConsumerState<VerengaiApp> createState() => _VerengaiAppState();
}

class _VerengaiAppState extends ConsumerState<VerengaiApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final preference =
        ref.watch(appThemeModeProvider).value ?? AppThemeMode.system;
    final systemIsDark =
        PlatformDispatcher.instance.platformBrightness == Brightness.dark;

    final mode = switch (preference) {
      AppThemeMode.light => ReaderThemeMode.light,
      AppThemeMode.dark => ReaderThemeMode.dark,
      AppThemeMode.sepia => ReaderThemeMode.sepia,
      AppThemeMode.system =>
        systemIsDark ? ReaderThemeMode.dark : ReaderThemeMode.light,
    };

    return MaterialApp.router(
      title: Verengai.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.of(mode),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
