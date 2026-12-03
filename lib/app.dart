import 'package:flutter/material.dart';
import 'package:pixel_things/screens/main_screen.dart';
import 'package:pixel_things/core/utils/color_utils.dart';

class PixelThingsApp extends StatelessWidget {
  /// Plugin ID to activate on startup (from random startup mode selection).
  /// If null, displays clock-only mode.
  final String? initialPluginId;

  const PixelThingsApp({super.key, this.initialPluginId});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pixel Things',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: PixelColors.background,
        colorScheme: ColorScheme.dark(
          primary: PixelColors.timeColor,
          surface: PixelColors.background,
        ),
      ),
      home: MainScreen(initialPluginId: initialPluginId),
    );
  }
}
