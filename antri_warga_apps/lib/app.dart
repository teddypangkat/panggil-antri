import 'package:flutter/material.dart';

import 'controllers/queue_controller.dart';
import 'screens/queue_screen.dart';

class AntriApp extends StatefulWidget {
  const AntriApp({required this.controller, super.key});

  final QueueController controller;

  @override
  State<AntriApp> createState() => _AntriAppState();
}

class _AntriAppState extends State<AntriApp> {
  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF2A211C);
    const paper = Color(0xFFF6F3EE);
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFC45C26),
      brightness: Brightness.light,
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
      home: QueueScreen(controller: widget.controller),
    );
  }
}
