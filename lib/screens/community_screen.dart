import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/pixel/community_catalog.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';

/// Browse the community catalog and keep the PX1 copy / adopt exchange.
class CommunityScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final CommunityCatalogClient? catalogClient;

  const CommunityScreen({
    super.key,
    required this.onBack,
    this.catalogClient,
  });

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  late final CommunityCatalogClient _client = widget.catalogClient ?? CommunityCatalogClient();
  CommunityCatalogSnapshot? _snapshot;
  Object? _loadError;
  var _shareCode = '';
  String? _shareError;
  final Set<String> _adoptedIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final snapshot = await _client.load();
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        _loadError = null;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error);
    }
  }

  void _adoptWork(CommunityWork work) {
    final art = work.toSavedPixelArt();
    if (art == null) return;
    ref.read(pixelArtLibraryProvider).adopt(art);
    setState(() => _adoptedIds.add(work.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added ${art.title} to My Pixel Art.'),
        backgroundColor: PixelPalette.accentBlue,
      ),
    );
  }

  void _adoptCode() {
    final art = decodePixelArt(_shareCode);
    if (art == null) {
      setState(() {
        _shareError = 'That code does not match the palette and grid.';
      });
      return;
    }
    ref.read(pixelArtLibraryProvider).adopt(art);
    setState(() => _shareError = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Added ADOPTED to My Pixel Art.'),
        backgroundColor: PixelPalette.accentBlue,
      ),
    );
  }

  void _copyLatest(SavedPixelArt latest) {
    final code = latest.toShareCode();
    unawaited(_writeClipboard(code));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Share code copied.'),
        backgroundColor: PixelPalette.accentBlue,
      ),
    );
  }

  Future<void> _writeClipboard(String code) async {
    try {
      await Clipboard.setData(ClipboardData(text: code));
    } on Object {
      // The PX1 text stays on screen when this host has no clipboard.
    }
  }

  @override
  Widget build(BuildContext context) {
    final latest = ref.watch(pixelArtLibraryProvider).items;
    final current = latest.isEmpty ? null : latest.first;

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
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PixelSectionHeader(title: 'Share code'),
                      const SizedBox(height: 8),
                      _buildShareSection(current),
                      const SizedBox(height: 24),
                      const PixelSectionHeader(title: 'Catalog'),
                      const SizedBox(height: 8),
                      _buildCatalog(),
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
        const Expanded(
          child: Text(
            'COMMUNITY',
            style: TextStyle(
              color: PixelPalette.accentBlue,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
        ),
        PixelButton(
          label: 'BACK',
          onTap: widget.onBack,
          isSmall: true,
        ),
      ],
    );
  }

  Widget _buildShareSection(SavedPixelArt? latest) {
    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PX1 codes still copy and adopt on this device. They do not need the catalog.',
            style: TextStyle(color: PixelPalette.grayBright, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 12),
          PixelButton(
            key: const Key('community-copy-code'),
            label: latest == null ? 'NOTHING TO SHARE' : 'COPY LATEST CODE',
            isEnabled: latest != null,
            isSmall: true,
            color: PixelPalette.accentBlue,
            onTap: () {
              if (latest == null) return;
              _copyLatest(latest);
            },
          ),
          if (latest != null) ...[
            const SizedBox(height: 8),
            SelectableText(
              latest.toShareCode(),
              style: const TextStyle(color: PixelPalette.grayMedium, fontSize: 10),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            key: const Key('community-share-code'),
            style: const TextStyle(color: PixelPalette.grayBright, fontSize: 12),
            decoration: const InputDecoration(
              hintText: 'PASTE SHARE CODE',
              hintStyle: TextStyle(color: PixelPalette.grayMedium, fontSize: 12),
            ),
            onChanged: (value) => setState(() {
              _shareCode = value;
              _shareError = null;
            }),
          ),
          if (_shareError != null) ...[
            const SizedBox(height: 8),
            Text(
              _shareError!,
              key: const Key('community-share-error'),
              style: const TextStyle(color: PixelPalette.accentRed, fontSize: 11),
            ),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: PixelButton(
              label: 'ADOPT CODE',
              isSmall: true,
              color: PixelPalette.accentBlue,
              onTap: _adoptCode,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCatalog() {
    final error = _loadError;
    if (error != null) {
      return Text(
        'Catalog could not be loaded ($error).',
        style: const TextStyle(color: PixelPalette.accentRed, fontSize: 12),
      );
    }
    final snapshot = _snapshot;
    if (snapshot == null) {
      return const Text(
        'LOADING CATALOG',
        style: TextStyle(color: PixelPalette.grayMedium, fontSize: 12, letterSpacing: 1),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          snapshot.note,
          style: const TextStyle(color: PixelPalette.grayMedium, fontSize: 11, height: 1.4),
        ),
        const SizedBox(height: 12),
        if (snapshot.works.isEmpty)
          const Text(
            'NO CATALOG WORKS',
            style: TextStyle(color: PixelPalette.amberDim, fontSize: 12, letterSpacing: 1),
          )
        else
          for (final work in snapshot.works) ...[
            _CatalogRow(
              work: work,
              adopted: _adoptedIds.contains(work.id),
              onAdopt: () => _adoptWork(work),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _CatalogRow extends StatelessWidget {
  final CommunityWork work;
  final bool adopted;
  final VoidCallback onAdopt;

  const _CatalogRow({
    required this.work,
    required this.adopted,
    required this.onAdopt,
  });

  @override
  Widget build(BuildContext context) {
    return PixelContainer(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          _WorkPreview(work: work),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  work.title,
                  style: const TextStyle(
                    color: PixelPalette.amberBright,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${work.authorLabel}  ${work.width}x${work.height}',
                  style: const TextStyle(color: PixelPalette.grayMedium, fontSize: 10),
                ),
              ],
            ),
          ),
          PixelButton(
            key: Key('community-adopt-${work.id}'),
            label: adopted ? 'ADDED' : 'ADOPT',
            isEnabled: !adopted,
            isSmall: true,
            color: PixelPalette.accentBlue,
            onTap: onAdopt,
          ),
        ],
      ),
    );
  }
}

class _WorkPreview extends StatelessWidget {
  final CommunityWork work;

  const _WorkPreview({required this.work});

  @override
  Widget build(BuildContext context) {
    final colors = work.previewColors;
    if (colors == null) {
      return const SizedBox(width: 48, height: 48);
    }
    const maxEdge = 56.0;
    final longest = work.width > work.height ? work.width : work.height;
    final scale = maxEdge / longest;
    return CustomPaint(
      size: Size(work.width * scale, work.height * scale),
      painter: _WorkPreviewPainter(colors: colors, width: work.width, height: work.height),
    );
  }
}

class _WorkPreviewPainter extends CustomPainter {
  final List<Color> colors;
  final int width;
  final int height;

  const _WorkPreviewPainter({
    required this.colors,
    required this.width,
    required this.height,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..isAntiAlias = false
      ..style = PaintingStyle.fill;
    final cellW = size.width / width;
    final cellH = size.height / height;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        paint.color = colors[y * width + x];
        canvas.drawRect(
          Rect.fromLTWH(x * cellW, y * cellH, cellW, cellH),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WorkPreviewPainter oldDelegate) {
    return oldDelegate.colors != colors || oldDelegate.width != width || oldDelegate.height != height;
  }
}
