import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/core/models/pixel_matrix.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';

/// Hand-draw pixel art editor with the app's limited palette
class PixelEditorScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final int canvasWidth;
  final int canvasHeight;
  final List<Color>? initialPixels;
  final String sourceLabel;
  
  const PixelEditorScreen({
    super.key,
    required this.onBack,
    this.canvasWidth = 32,
    this.canvasHeight = 16,
    this.initialPixels,
    this.sourceLabel = 'hand-draw',
  });

  @override
  ConsumerState<PixelEditorScreen> createState() => _PixelEditorScreenState();
}

class _PixelEditorScreenState extends ConsumerState<PixelEditorScreen> {
  late PixelMatrix _canvas;
  Color _selectedColor = PixelPalette.amberBright;
  bool _isEraser = false;
  int _brushSize = 1;
  final List<PixelMatrix> _undoStack = [];
  final List<PixelMatrix> _redoStack = [];
  
  @override
  void initState() {
    super.initState();
    _canvas = PixelMatrix(width: widget.canvasWidth, height: widget.canvasHeight);
    _canvas.clear(PixelPalette.background);
    final initial = widget.initialPixels;
    if (initial != null && initial.length == widget.canvasWidth * widget.canvasHeight) {
      for (var y = 0; y < widget.canvasHeight; y++) {
        for (var x = 0; x < widget.canvasWidth; x++) {
          _canvas.setPixel(x, y, initial[y * widget.canvasWidth + x]);
        }
      }
    }
  }
  
  void _saveState() {
    _undoStack.add(_canvas.copy());
    _redoStack.clear();
    if (_undoStack.length > 50) {
      _undoStack.removeAt(0);
    }
  }
  
  void _undo() {
    if (_undoStack.isNotEmpty) {
      _redoStack.add(_canvas.copy());
      setState(() {
        _canvas = _undoStack.removeLast();
      });
    }
  }
  
  void _redo() {
    if (_redoStack.isNotEmpty) {
      _undoStack.add(_canvas.copy());
      setState(() {
        _canvas = _redoStack.removeLast();
      });
    }
  }
  
  void _clearCanvas() {
    _saveState();
    setState(() {
      _canvas.clear(PixelPalette.background);
    });
  }
  
  void _drawPixel(int x, int y) {
    if (x < 0 || x >= widget.canvasWidth || y < 0 || y >= widget.canvasHeight) return;
    
    final color = _isEraser ? PixelPalette.background : _selectedColor;
    
    for (int dx = 0; dx < _brushSize; dx++) {
      for (int dy = 0; dy < _brushSize; dy++) {
        final px = x + dx;
        final py = y + dy;
        if (px < widget.canvasWidth && py < widget.canvasHeight) {
          _canvas.setPixel(px, py, color);
        }
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: PixelPalette.background,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  children: [
                    Expanded(child: _buildCanvas()),
                    const SizedBox(height: 8),
                    _buildPalette(),
                    const SizedBox(height: 8),
                    _buildToolbar(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                color: PixelPalette.amberBright,
                child: const Icon(Icons.brush, color: PixelPalette.background, size: 12),
              ),
              const SizedBox(width: 8),
              const Text(
                'PIXEL EDITOR',
                style: TextStyle(
                  color: PixelPalette.amberBright,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          Row(
            children: [
              _ToolButton(
                icon: Icons.undo,
                onTap: _undo,
                isEnabled: _undoStack.isNotEmpty,
              ),
              const SizedBox(width: 4),
              _ToolButton(
                icon: Icons.redo,
                onTap: _redo,
                isEnabled: _redoStack.isNotEmpty,
              ),
              const SizedBox(width: 12),
              PixelButton(
                label: 'BACK',
                onTap: widget.onBack,
                isSmall: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildCanvas() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: PixelPalette.amberDark, width: 2),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pixelWidth = constraints.maxWidth / widget.canvasWidth;
          final pixelHeight = constraints.maxHeight / widget.canvasHeight;
          final pixelSize = pixelWidth < pixelHeight ? pixelWidth : pixelHeight;
          
          return GestureDetector(
            onPanStart: (details) {
              _saveState();
              final pos = _getPixelPosition(details.localPosition, pixelSize);
              _drawPixel(pos.$1, pos.$2);
            },
            onPanUpdate: (details) {
              final pos = _getPixelPosition(details.localPosition, pixelSize);
              _drawPixel(pos.$1, pos.$2);
            },
            onTapDown: (details) {
              _saveState();
              final pos = _getPixelPosition(details.localPosition, pixelSize);
              _drawPixel(pos.$1, pos.$2);
            },
            child: CustomPaint(
              painter: _CanvasPainter(
                canvas: _canvas,
                pixelSize: pixelSize,
              ),
              size: Size(
                pixelSize * widget.canvasWidth,
                pixelSize * widget.canvasHeight,
              ),
            ),
          );
        },
      ),
    );
  }
  
  (int, int) _getPixelPosition(Offset position, double pixelSize) {
    final x = (position.dx / pixelSize).floor();
    final y = (position.dy / pixelSize).floor();
    return (x, y);
  }
  
  Widget _buildPalette() {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: PixelPalette.grayDark,
        border: Border.all(color: PixelPalette.amberDark, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: PixelPalette.fullPalette.length,
              itemBuilder: (context, index) {
                final color = PixelPalette.fullPalette[index];
                final isSelected = color == _selectedColor && !_isEraser;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedColor = color;
                      _isEraser = false;
                    });
                  },
                  child: Container(
                    width: 32,
                    height: 32,
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: color,
                      border: Border.all(
                        color: isSelected ? PixelPalette.grayBright : PixelPalette.grayDim,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : null,
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          _buildCurrentColorIndicator(),
        ],
      ),
    );
  }
  
  Widget _buildCurrentColorIndicator() {
    return Container(
      width: 48,
      decoration: BoxDecoration(
        border: Border.all(color: PixelPalette.amberMedium, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 20,
            height: 20,
            color: _isEraser ? PixelPalette.background : _selectedColor,
            child: _isEraser 
                ? const Icon(Icons.clear, size: 12, color: PixelPalette.grayMedium)
                : null,
          ),
          const SizedBox(height: 2),
          Text(
            _isEraser ? 'ERASE' : 'COLOR',
            style: const TextStyle(
              color: PixelPalette.amberDim,
              fontSize: 6,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildToolbar() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: PixelPalette.grayDark,
        border: Border.all(color: PixelPalette.amberDark, width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _ToolButton(
            icon: Icons.brush,
            label: 'DRAW',
            isSelected: !_isEraser,
            onTap: () => setState(() => _isEraser = false),
          ),
          _ToolButton(
            icon: Icons.auto_fix_high,
            label: 'ERASE',
            isSelected: _isEraser,
            onTap: () => setState(() => _isEraser = true),
          ),
          _BrushSizeSelector(
            size: _brushSize,
            onChanged: (size) => setState(() => _brushSize = size),
          ),
          _ToolButton(
            icon: Icons.delete_outline,
            label: 'CLEAR',
            onTap: _clearCanvas,
          ),
          _ToolButton(
            icon: Icons.save,
            label: 'SAVE',
            onTap: () => _showSaveDialog(),
          ),
        ],
      ),
    );
  }
  
  void _showSaveDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: PixelPalette.grayDark,
        shape: const RoundedRectangleBorder(),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            border: Border.all(color: PixelPalette.amberMedium, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'SAVE PIXEL ART',
                style: TextStyle(
                  color: PixelPalette.amberBright,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Saved into this session\'s pixel art list. It follows the same palette and grid as the clock.',
                style: TextStyle(
                  color: PixelPalette.grayBright,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PixelButton(
                    label: 'CANCEL',
                    onTap: () => Navigator.pop(context),
                    isSmall: true,
                    color: PixelPalette.grayMedium,
                  ),
                  const SizedBox(width: 12),
                    PixelButton(
                      label: 'SAVE',
                      onTap: () {
                        final pixels = <Color>[];
                        for (var y = 0; y < widget.canvasHeight; y++) {
                          for (var x = 0; x < widget.canvasWidth; x++) {
                            pixels.add(_canvas.getPixel(x, y));
                          }
                        }
                        ref.read(pixelArtLibraryProvider).add(
                          SavedPixelArt(
                            title: 'HAND DRAW',
                            source: widget.sourceLabel,
                            width: widget.canvasWidth,
                            height: widget.canvasHeight,
                            pixels: pixels,
                          ),
                        );
                        Navigator.pop(context);
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Saved in this session.'),
                              backgroundColor: PixelPalette.accentGreen,
                            ),
                          );
                        }
                      },
                      isSmall: true,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CanvasPainter extends CustomPainter {
  final PixelMatrix canvas;
  final double pixelSize;
  
  _CanvasPainter({required this.canvas, required this.pixelSize});
  
  @override
  void paint(Canvas cv, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final gridPaint = Paint()
      ..color = PixelPalette.grayDim.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    
    for (var y = 0; y < canvas.height; y++) {
      for (var x = 0; x < canvas.width; x++) {
        final color = canvas.getPixel(x, y);
        final rect = Rect.fromLTWH(
          x * pixelSize,
          y * pixelSize,
          pixelSize,
          pixelSize,
        );
        
        paint.color = color;
        cv.drawRect(rect, paint);
        cv.drawRect(rect, gridPaint);
      }
    }
  }
  
  @override
  bool shouldRepaint(covariant _CanvasPainter oldDelegate) => true;
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String? label;
  final VoidCallback onTap;
  final bool isSelected;
  final bool isEnabled;
  
  const _ToolButton({
    required this.icon,
    this.label,
    required this.onTap,
    this.isSelected = false,
    this.isEnabled = true,
  });
  
  @override
  Widget build(BuildContext context) {
    final color = isEnabled 
        ? (isSelected ? PixelPalette.amberBright : PixelPalette.grayBright)
        : PixelPalette.grayDim;
        
    return GestureDetector(
      onTap: isEnabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? PixelPalette.dim(PixelPalette.amberBright, 0.2) : Colors.transparent,
          border: Border.all(
            color: isSelected ? PixelPalette.amberMedium : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            if (label != null) ...[
              const SizedBox(height: 2),
              Text(
                label!,
                style: TextStyle(
                  color: color,
                  fontSize: 8,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BrushSizeSelector extends StatelessWidget {
  final int size;
  final ValueChanged<int> onChanged;
  
  const _BrushSizeSelector({required this.size, required this.onChanged});
  
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [1, 2, 3].map((s) {
        final isSelected = s == size;
        return GestureDetector(
          onTap: () => onChanged(s),
          child: Container(
            width: 24,
            height: 24,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: isSelected ? PixelPalette.amberDim : Colors.transparent,
              border: Border.all(
                color: isSelected ? PixelPalette.amberMedium : PixelPalette.grayDim,
                width: 1,
              ),
            ),
            child: Center(
              child: Container(
                width: s * 4.0,
                height: s * 4.0,
                color: isSelected ? PixelPalette.amberBright : PixelPalette.grayMedium,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
