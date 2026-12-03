import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/pixel/image_pixelizer.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';
import 'package:pixel_things/screens/pixel_editor_screen.dart';
import 'package:pixel_things/screens/pixel_import_screen.dart';

/// Main entry point for all pixel art creation features.
/// Provides access to all six pixelization sources.
class PixelArtStudio extends ConsumerWidget {
  final VoidCallback onBack;
  
  const PixelArtStudio({super.key, required this.onBack});
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: PixelPalette.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PixelSectionHeader(title: 'Create'),
                      const SizedBox(height: 12),
                      _buildSourceGrid(context, ref),
                      const SizedBox(height: 24),
                      const PixelSectionHeader(title: 'My Pixel Art'),
                      const SizedBox(height: 12),
                      _buildMyArtSection(ref),
                      const SizedBox(height: 24),
                      const PixelSectionHeader(title: 'About Pixel Art'),
                      const SizedBox(height: 12),
                      _buildInfoSection(),
                    ],
                  ),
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
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              color: PixelPalette.amberBright,
              child: const Center(
                child: Icon(Icons.grid_3x3, color: PixelPalette.background, size: 16),
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'PIXEL ART STUDIO',
              style: TextStyle(
                color: PixelPalette.amberBright,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
        PixelButton(
          label: 'BACK',
          onTap: onBack,
          isSmall: true,
        ),
      ],
    );
  }
  
  Widget _buildSourceGrid(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _SourceCard(
              icon: Icons.brush,
              title: 'HAND DRAW',
              description: 'Draw pixel art directly on the grid',
              onTap: () => _navigateToEditor(context),
              color: PixelPalette.amberBright,
            )),
            const SizedBox(width: 12),
            Expanded(child: _SourceCard(
              icon: Icons.image,
              title: 'UPLOAD IMAGE',
              description: 'Convert any image to pixel art',
              onTap: () => _navigateToImport(context),
              color: PixelPalette.accentBlue,
            )),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _SourceCard(
              icon: Icons.auto_awesome,
              title: 'AI GENERATE',
              description: 'Generate patterns with AI, then pixelize',
              onTap: () => _showAIGenerateInfo(context, ref),
              color: PixelPalette.accentGreen,
            )),
            const SizedBox(width: 12),
            Expanded(child: _SourceCard(
              icon: Icons.people,
              title: 'COMMUNITY',
              description: 'Share and discover pixel art',
              onTap: () => _showCommunityInfo(context, ref),
              color: PixelPalette.accentBlue,
            )),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _SourceCard(
              icon: Icons.groups,
              title: 'CO-CREATE',
              description: 'Collaborate with others on shared art',
              onTap: () => _showCoCreateInfo(context),
              color: PixelPalette.amberMedium,
            )),
            const SizedBox(width: 12),
            Expanded(child: _SourceCard(
              icon: Icons.celebration,
              title: 'THEMED',
              description: 'Holiday & collaboration themes',
              onTap: () => _showThemedInfo(context),
              color: PixelPalette.accentRed,
            )),
          ],
        ),
      ],
    );
  }
  
  Widget _buildMyArtSection(WidgetRef ref) {
    final items = ref.watch(pixelArtLibraryProvider).items;
    if (items.isNotEmpty) {
      return Column(
        children: [
          for (final art in items.take(8)) ...[
            PixelListItem(
              title: art.title,
              subtitle: '${art.source.toUpperCase()}  ${art.width}x${art.height}',
            ),
            const SizedBox(height: 8),
          ],
          Text(
            'Kept for this app session only.',
            style: TextStyle(color: PixelPalette.grayMedium, fontSize: 10),
          ),
        ],
      );
    }
    return PixelContainer(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(
            Icons.folder_open,
            color: PixelPalette.amberDim,
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            'NO SAVED ART YET',
            style: TextStyle(
              color: PixelPalette.amberDim,
              fontSize: 12,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your pixel art creations will appear here',
            style: TextStyle(
              color: PixelPalette.grayMedium,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildInfoSection() {
    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PIXEL ART RULES',
            style: TextStyle(
              color: PixelPalette.amberBright,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          _InfoRow(icon: Icons.palette, text: 'Limited 16-color palette'),
          _InfoRow(icon: Icons.grid_on, text: 'All art aligned to pixel grid'),
          _InfoRow(icon: Icons.blur_off, text: 'No blur or anti-aliasing'),
          _InfoRow(icon: Icons.gradient, text: 'No smooth gradients'),
          const SizedBox(height: 8),
          Text(
            'All pixel art follows the same visual constraints as the main clock display.',
            style: TextStyle(
              color: PixelPalette.grayMedium,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
  
  void _navigateToEditor(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PixelEditorScreen(
          onBack: () => Navigator.pop(context),
        ),
      ),
    );
  }
  
  void _navigateToImport(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PixelImportScreen(
          onBack: () => Navigator.pop(context),
        ),
      ),
    );
  }
  
  void _showAIGenerateInfo(BuildContext context, WidgetRef ref) {
    var prompt = '';
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: PixelPalette.grayDark,
          shape: const RoundedRectangleBorder(),
          child: Container(
            padding: const EdgeInsets.all(16),
            constraints: const BoxConstraints(maxWidth: 420),
            decoration: BoxDecoration(
              border: Border.all(color: PixelPalette.accentGreen, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI GENERATE',
                  style: TextStyle(
                    color: PixelPalette.accentGreen,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'No model API key is stored in the app. Describe a pattern, then run the local stub. It builds a grid from the text and snaps every pixel to the 16-color palette. A hosted model can replace this stub later without changing the grid rules.',
                  style: TextStyle(color: PixelPalette.grayBright, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 12),
                TextField(
                  style: const TextStyle(color: PixelPalette.grayBright, fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'PROMPT',
                    hintStyle: TextStyle(color: PixelPalette.grayMedium, fontSize: 12),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: PixelPalette.grayDim),
                    ),
                  ),
                  onChanged: (value) => prompt = value,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    PixelButton(
                      label: 'CLOSE',
                      onTap: () => Navigator.pop(context),
                      isSmall: true,
                      color: PixelPalette.grayMedium,
                    ),
                    const SizedBox(width: 8),
                    PixelButton(
                      label: 'LOCAL STUB',
                      onTap: () {
                        final generated = ImagePixelizer.fromPrompt(prompt);
                        ref.read(pixelArtLibraryProvider).add(
                          SavedPixelArt(
                            title: prompt.trim().isEmpty ? 'LOCAL STUB' : prompt.trim().toUpperCase(),
                            source: 'local-stub',
                            width: generated.width,
                            height: generated.height,
                            pixels: generated.pixels,
                          ),
                        );
                        Navigator.pop(context);
                      },
                      isSmall: true,
                      color: PixelPalette.accentGreen,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  void _showCommunityInfo(BuildContext context, WidgetRef ref) {
    var code = '';
    final library = ref.read(pixelArtLibraryProvider);
    final latest = library.items.isEmpty ? null : library.items.first;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: PixelPalette.grayDark,
          shape: const RoundedRectangleBorder(),
          child: Container(
            padding: const EdgeInsets.all(16),
            constraints: const BoxConstraints(maxWidth: 420),
            decoration: BoxDecoration(
              border: Border.all(color: PixelPalette.accentBlue, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'COMMUNITY',
                  style: TextStyle(
                    color: PixelPalette.accentBlue,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Share and adopt pixel art with a code you can paste anywhere. This screen does not pick a community site or a review process. Adopted art is checked against the same palette and grid.',
                  style: TextStyle(color: PixelPalette.grayBright, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 12),
                PixelButton(
                  label: latest == null ? 'NOTHING TO SHARE' : 'COPY LATEST CODE',
                  isEnabled: latest != null,
                  isSmall: true,
                  color: PixelPalette.accentBlue,
                  onTap: () async {
                    if (latest == null) return;
                    await Clipboard.setData(ClipboardData(text: latest.toShareCode()));
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  style: const TextStyle(color: PixelPalette.grayBright, fontSize: 12),
                  decoration: const InputDecoration(
                    hintText: 'PASTE SHARE CODE',
                    hintStyle: TextStyle(color: PixelPalette.grayMedium, fontSize: 12),
                  ),
                  onChanged: (value) => code = value,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    PixelButton(
                      label: 'CLOSE',
                      onTap: () => Navigator.pop(context),
                      isSmall: true,
                      color: PixelPalette.grayMedium,
                    ),
                    const SizedBox(width: 8),
                    PixelButton(
                      label: 'ADOPT',
                      isSmall: true,
                      color: PixelPalette.accentBlue,
                      onTap: () {
                        final art = decodePixelArt(code);
                        if (art == null) return;
                        ref.read(pixelArtLibraryProvider).adopt(art);
                        Navigator.pop(context);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  void _showCoCreateInfo(BuildContext context) {
    _showFeatureDialog(
      context,
      title: 'CO-CREATE',
      icon: Icons.groups,
      color: PixelPalette.amberMedium,
      content: '''
Collaborative pixel art creation:

HOW IT WORKS
• Multiple artists work on the same canvas
• Everyone uses the same palette and grid
• Changes are synced across participants

COLLABORATION MODES:
• Realtime: Draw together simultaneously
• Relay: Take turns adding to the artwork

GETTING STARTED:
Create a co-creation session and share the link with collaborators. They can join and contribute to the shared canvas.

This is different from solo hand-draw (single artist) and community share (finished works). Co-create is for active collaboration on a work in progress.
''',
    );
  }
  
  void _showThemedInfo(BuildContext context) {
    _showFeatureDialog(
      context,
      title: 'THEMED CONTENT',
      icon: Icons.celebration,
      color: PixelPalette.accentRed,
      content: '''
Themed pixel art collections:

TYPES OF THEMES:
• Holiday: Seasonal decorations for major holidays
• Commemorative: Special occasion designs
• Collaboration: Partner-themed content series

ALL THEMED CONTENT:
• Uses the same 16-color palette
• Follows pixel grid constraints
• Available as limited-time or series themes

HOW TO ACCESS:
Themed content appears in this section when available. Check back during holidays and special events for new pixel art themes.

Themes rotate seasonally. Past themes may return or become permanently available.
''',
    );
  }
  
  void _showFeatureDialog(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required String content,
  }) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: PixelPalette.grayDark,
        shape: const RoundedRectangleBorder(),
        child: Container(
          padding: const EdgeInsets.all(0),
          constraints: const BoxConstraints(maxWidth: 400),
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                color: PixelPalette.dim(color, 0.2),
                child: Row(
                  children: [
                    Icon(icon, color: color, size: 24),
                    const SizedBox(width: 12),
                    Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    content.trim(),
                    style: const TextStyle(
                      color: PixelPalette.grayBright,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    PixelButton(
                      label: 'CLOSE',
                      onTap: () => Navigator.pop(context),
                      color: color,
                      isSmall: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;
  final Color color;
  
  const _SourceCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    required this.color,
  });
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: PixelPalette.grayDark,
          border: Border.all(color: PixelPalette.dim(color, 0.5), width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  color: PixelPalette.dim(color, 0.2),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(
                color: PixelPalette.grayMedium,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  
  const _InfoRow({required this.icon, required this.text});
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            color: PixelPalette.amberDark,
            child: Icon(icon, color: PixelPalette.amberMedium, size: 10),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              color: PixelPalette.grayBright,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
