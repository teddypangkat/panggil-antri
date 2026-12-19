import 'package:flutter/material.dart';

import 'controllers/queue_controller.dart';
import 'screens/start_screen.dart';
import 'theme/app_colors.dart';

class AntriApp extends StatefulWidget {
  const AntriApp({required this.controller, super.key});

  final QueueController controller;

  @override
  State<AntriApp> createState() => _AntriAppState();
}

class _AntriAppState extends State<AntriApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.checkVoice();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the TTS settings screen: the voice may be installed now.
    if (state == AppLifecycleState.resumed) widget.controller.checkVoice();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const ink = AppColors.onSurface;
    const paper = AppColors.background;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primaryContainer,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: AppColors.onPrimary,
          primaryContainer: AppColors.secondaryContainer,
          onPrimaryContainer: AppColors.onSecondaryContainer,
          secondary: AppColors.secondary,
          error: AppColors.error,
          errorContainer: AppColors.errorContainer,
          onErrorContainer: AppColors.onErrorContainer,
          surface: AppColors.background,
          onSurface: AppColors.onSurface,
          onSurfaceVariant: AppColors.onSurfaceVariant,
          outline: AppColors.outline,
          outlineVariant: AppColors.outlineVariant,
        );

    return MaterialApp(
      title: 'Antri Warga',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: paper,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: paper,
          foregroundColor: ink,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
        ),
        segmentedButtonTheme: SegmentedButtonThemeData(
          style: ButtonStyle(
            visualDensity: VisualDensity.standard,
            textStyle: WidgetStateProperty.all(
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
      home: StartScreen(controller: widget.controller),
    );
  }
}
