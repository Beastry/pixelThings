import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/pixel/image_pixelizer.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/pixel/read_file_bytes.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/screens/pixel_editor_screen.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';
import 'package:file_picker/file_picker.dart';

/// Screen for importing and pixelizing images
class PixelImportScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  
  const PixelImportScreen({super.key, required this.onBack});

  @override
  ConsumerState<PixelImportScreen> createState() => _PixelImportScreenState();
}

class _PixelImportScreenState extends ConsumerState<PixelImportScreen> {
  String? _selectedFilePath;
  String? _selectedFileName;
  Uint8List? _selectedBytes;
  int _outputWidth = 32;
  int _outputHeight = 16;
  int _colorCount = 16;
  bool _isProcessing = false;
  PixelizeResult? _result;
  
  final List<int> _widthOptions = [16, 24, 32, 48, 64];
  final List<int> _heightOptions = [8, 12, 16, 24, 32];
  final List<int> _colorOptions = [4, 8, 16];

  @override
  Widget build(BuildContext context) {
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
                      const PixelSectionHeader(title: 'Source Image'),
                      const SizedBox(height: 12),
                      _buildImagePicker(),
                      const SizedBox(height: 24),
                      const PixelSectionHeader(title: 'Output Settings'),
                      const SizedBox(height: 12),
                      _buildOutputSettings(),
                      const SizedBox(height: 24),
                      const PixelSectionHeader(title: 'Preview'),
                      const SizedBox(height: 12),
                      _buildPreview(),
                      const SizedBox(height: 24),
                      _buildConvertButton(),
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
              color: PixelPalette.accentBlue,
              child: const Icon(Icons.image, color: PixelPalette.background, size: 16),
            ),
            const SizedBox(width: 12),
            const Text(
              'IMPORT IMAGE',
              style: TextStyle(
                color: PixelPalette.accentBlue,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
        PixelButton(
          label: 'BACK',
          onTap: widget.onBack,
          isSmall: true,
          color: PixelPalette.accentBlue,
        ),
      ],
    );
  }
  
  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: _pickImage,
      child: PixelContainer(
        borderColor: PixelPalette.accentBlue,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              _selectedFilePath != null ? Icons.check_circle : Icons.add_photo_alternate,
              color: _selectedFilePath != null ? PixelPalette.accentGreen : PixelPalette.accentBlue,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              _selectedFileName ?? 'TAP TO SELECT IMAGE',
              style: TextStyle(
                color: _selectedFilePath != null 
                    ? PixelPalette.grayBright 
                    : PixelPalette.accentBlue,
                fontSize: 12,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Supported: PNG, JPG, GIF',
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
  
  Widget _buildOutputSettings() {
    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _SettingRow(
            label: 'OUTPUT WIDTH',
            child: Row(
              children: _widthOptions.map((w) {
                final isSelected = w == _outputWidth;
                return GestureDetector(
                  onTap: () => setState(() => _outputWidth = w),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    margin: const EdgeInsets.only(left: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? PixelPalette.amberDim : PixelPalette.grayDark,
                      border: Border.all(
                        color: isSelected ? PixelPalette.amberMedium : PixelPalette.grayDim,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      '$w',
                      style: TextStyle(
                        color: isSelected ? PixelPalette.amberBright : PixelPalette.grayMedium,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          _SettingRow(
            label: 'OUTPUT HEIGHT',
            child: Row(
              children: _heightOptions.map((h) {
                final isSelected = h == _outputHeight;
                return GestureDetector(
                  onTap: () => setState(() => _outputHeight = h),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    margin: const EdgeInsets.only(left: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? PixelPalette.amberDim : PixelPalette.grayDark,
                      border: Border.all(
                        color: isSelected ? PixelPalette.amberMedium : PixelPalette.grayDim,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      '$h',
                      style: TextStyle(
                        color: isSelected ? PixelPalette.amberBright : PixelPalette.grayMedium,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          _SettingRow(
            label: 'COLOR COUNT',
            child: Row(
              children: _colorOptions.map((c) {
                final isSelected = c == _colorCount;
                return GestureDetector(
                  onTap: () => setState(() => _colorCount = c),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    margin: const EdgeInsets.only(left: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? PixelPalette.amberDim : PixelPalette.grayDark,
                      border: Border.all(
                        color: isSelected ? PixelPalette.amberMedium : PixelPalette.grayDim,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      '$c',
                      style: TextStyle(
                        color: isSelected ? PixelPalette.amberBright : PixelPalette.grayMedium,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: PixelPalette.grayDark,
              border: Border.all(color: PixelPalette.grayDim, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PIXELIZATION RULES',
                  style: TextStyle(
                    color: PixelPalette.amberMedium,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                _RuleRow(text: 'Colors quantized to app palette'),
                _RuleRow(text: 'Anti-aliasing removed'),
                _RuleRow(text: 'Smooth gradients dithered'),
                _RuleRow(text: 'Grid-aligned output'),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildPreview() {
    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (_result == null) ...[
            Container(
              width: double.infinity,
              height: 150,
              decoration: BoxDecoration(
                color: PixelPalette.grayDark,
                border: Border.all(color: PixelPalette.grayDim, width: 1),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.preview,
                    color: PixelPalette.grayDim,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _selectedFilePath != null
                        ? 'TAP CONVERT TO SEE PREVIEW'
                        : 'SELECT AN IMAGE FIRST',
                    style: TextStyle(
                      color: PixelPalette.grayDim,
                      fontSize: 11,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            _buildPixelPreview(),
            if (_result!.notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final note in _result!.notes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    note,
                    style: const TextStyle(
                      color: PixelPalette.amberMedium,
                      fontSize: 10,
                    ),
                  ),
                ),
            ],
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OUTPUT SIZE',
                      style: TextStyle(
                        color: PixelPalette.grayMedium,
                        fontSize: 9,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      '${_outputWidth}x$_outputHeight pixels',
                      style: TextStyle(
                        color: PixelPalette.amberBright,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'COLORS',
                      style: TextStyle(
                        color: PixelPalette.grayMedium,
                        fontSize: 9,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      '$_colorCount colors',
                      style: TextStyle(
                        color: PixelPalette.amberBright,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildPixelPreview() {
    return Container(
      width: double.infinity,
      height: 150,
      decoration: BoxDecoration(
        color: PixelPalette.background,
        border: Border.all(color: PixelPalette.amberDark, width: 2),
      ),
      child: CustomPaint(
        painter: _PixelPreviewPainter(result: _result!),
      ),
    );
  }
  
  Widget _buildConvertButton() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: PixelButton(
            label: _isProcessing ? 'PROCESSING...' : 'CONVERT TO PIXEL ART',
            onTap: _selectedBytes != null && !_isProcessing ? _convertImage : () {},
            isEnabled: _selectedBytes != null && !_isProcessing,
            color: PixelPalette.accentBlue,
          ),
        ),
        if (_result != null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PixelButton(
                  label: 'EDIT',
                  onTap: _editResult,
                  isSmall: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PixelButton(
                  label: 'SAVE',
                  onTap: _saveResult,
                  isSmall: true,
                  color: PixelPalette.accentGreen,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
  
  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );
    
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      final bytes = file.bytes ?? await readFileBytes(file.path);
      setState(() {
        _selectedFilePath = file.path;
        _selectedFileName = file.name;
        _selectedBytes = bytes;
        _result = null;
      });
      if (bytes == null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not read that image.'),
            backgroundColor: PixelPalette.accentRed,
          ),
        );
      }
    }
  }
  
  Future<void> _convertImage() async {
    final bytes = _selectedBytes;
    if (bytes == null) return;
    setState(() => _isProcessing = true);

    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final width = image.width;
      final height = image.height;
      image.dispose();
      codec.dispose();
      if (data == null) {
        throw StateError('Image had no pixels');
      }

      final pixelized = ImagePixelizer.pixelizeRgba(
        rgba: data.buffer.asUint8List(),
        sourceWidth: width,
        sourceHeight: height,
        outWidth: _outputWidth,
        outHeight: _outputHeight,
        colorCount: _colorCount,
      );
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _result = pixelized;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not pixelize image: $error'),
          backgroundColor: PixelPalette.accentRed,
        ),
      );
    }
  }

  void _editResult() {
    final result = _result;
    if (result == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PixelEditorScreen(
          onBack: () => Navigator.pop(context),
          canvasWidth: result.width,
          canvasHeight: result.height,
          initialPixels: result.pixels,
          sourceLabel: 'upload',
        ),
      ),
    );
  }
  
  void _saveResult() {
    final result = _result;
    if (result == null) return;
    ref.read(pixelArtLibraryProvider).add(
      SavedPixelArt(
        title: (_selectedFileName ?? 'UPLOAD').toUpperCase(),
        source: 'upload',
        width: result.width,
        height: result.height,
        pixels: List<Color>.from(result.pixels),
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Saved in this session. Open Pixel Art Studio to see it.'),
        backgroundColor: PixelPalette.accentGreen,
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final String label;
  final Widget child;
  
  const _SettingRow({required this.label, required this.child});
  
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: TextStyle(
              color: PixelPalette.grayBright,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),
        ),
        Expanded(child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: child,
        )),
      ],
    );
  }
}

class _RuleRow extends StatelessWidget {
  final String text;
  
  const _RuleRow({required this.text});
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 4,
            color: PixelPalette.amberDim,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: PixelPalette.grayMedium,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _PixelPreviewPainter extends CustomPainter {
  final PixelizeResult result;
  
  _PixelPreviewPainter({required this.result});
  
  @override
  void paint(Canvas canvas, Size size) {
    final pixelW = size.width / result.width;
    final pixelH = size.height / result.height;
    final pixelSize = pixelW < pixelH ? pixelW : pixelH;
    
    final offsetX = (size.width - pixelSize * result.width) / 2;
    final offsetY = (size.height - pixelSize * result.height) / 2;
    
    final paint = Paint()..style = PaintingStyle.fill;
    
    for (var y = 0; y < result.height; y++) {
      for (var x = 0; x < result.width; x++) {
        paint.color = result.pixels[y * result.width + x];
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
  bool shouldRepaint(covariant _PixelPreviewPainter oldDelegate) {
    return oldDelegate.result != result;
  }
}
