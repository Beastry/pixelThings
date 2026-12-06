import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/pixel/builtin_themes.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';

/// Browse built-in themes and adopt one into the session library.
class BuiltinThemesScreen extends ConsumerWidget {
  final VoidCallback onBack;

  const BuiltinThemesScreen({super.key, required this.onBack});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: PixelPalette.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: builtinThemes.length + 1,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return const Text(
                        builtinThemesIntro,
                        style: TextStyle(
                          color: PixelPalette.grayBright,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      );
                    }
                    final theme = builtinThemes[index - 1];
                    return _ThemeCard(
                      theme: theme,
                      onAdopt: () => _adopt(context, ref, theme),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          color: PixelPalette.accentRed,
          child: const Icon(
            Icons.celebration,
            color: PixelPalette.background,
            size: 16,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                builtinThemesEntryTitle,
                style: TextStyle(
                  color: PixelPalette.accentRed,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              Text(
                'Built-in themes',
                style: TextStyle(
                  color: PixelPalette.grayMedium,
                  fontSize: 11,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
        PixelButton(label: 'BACK', onTap: onBack, isSmall: true),
      ],
    );
  }

  void _adopt(BuildContext context, WidgetRef ref, BuiltinTheme theme) {
    ref.read(pixelArtLibraryProvider).adopt(theme.toSavedArt());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved ${theme.title} in this session.'),
        backgroundColor: PixelPalette.accentGreen,
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final BuiltinTheme theme;
  final VoidCallback onAdopt;

  const _ThemeCard({required this.theme, required this.onAdopt});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PixelPalette.grayDark,
        border: Border.all(color: PixelPalette.amberDark, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 96,
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: PixelPalette.background,
                border: Border.all(color: PixelPalette.amberDark, width: 2),
              ),
              child: CustomPaint(painter: _BuiltinThemePainter(theme: theme)),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      theme.title,
                      style: const TextStyle(
                        color: PixelPalette.amberBright,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${theme.group}  ${theme.summary}',
                      style: const TextStyle(
                        color: PixelPalette.grayBright,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${theme.width}x${theme.height}  16 colors',
                      style: const TextStyle(
                        color: PixelPalette.grayMedium,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PixelButton(
                key: Key('adopt-${theme.id}'),
                label: 'ADOPT',
                onTap: onAdopt,
                isSmall: true,
                color: PixelPalette.accentRed,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BuiltinThemePainter extends CustomPainter {
  final BuiltinTheme theme;

  _BuiltinThemePainter({required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || theme.width == 0 || theme.height == 0) return;

    final pixelW = size.width / theme.width;
    final pixelH = size.height / theme.height;
    final pixelSize = pixelW < pixelH ? pixelW : pixelH;
    if (pixelSize <= 0) return;

    final offsetX = (size.width - pixelSize * theme.width) / 2;
    final offsetY = (size.height - pixelSize * theme.height) / 2;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (var y = 0; y < theme.height; y++) {
      for (var x = 0; x < theme.width; x++) {
        paint.color = theme.pixels[y * theme.width + x];
        canvas.drawRect(
          Rect.fromLTWH(
            offsetX + x * pixelSize,
            offsetY + y * pixelSize,
            pixelSize,
            pixelSize,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BuiltinThemePainter oldDelegate) {
    return oldDelegate.theme.id != theme.id;
  }
}
