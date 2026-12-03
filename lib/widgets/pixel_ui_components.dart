import 'package:flutter/material.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';

/// Pixel-art styled container with visible pixel-grid border
class PixelContainer extends StatelessWidget {
  final Widget child;
  final Color? backgroundColor;
  final Color? borderColor;
  final int borderWidth;
  final EdgeInsets padding;
  final bool isSelected;
  
  const PixelContainer({
    super.key,
    required this.child,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 2,
    this.padding = const EdgeInsets.all(12),
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = backgroundColor ?? PixelPalette.grayDark;
    final bdColor = borderColor ?? 
        (isSelected ? PixelPalette.amberMedium : PixelPalette.amberDark);
    
    return CustomPaint(
      painter: _PixelBorderPainter(
        borderColor: bdColor,
        backgroundColor: bgColor,
        borderWidth: borderWidth,
      ),
      child: Padding(
        padding: EdgeInsets.all(borderWidth.toDouble()) + padding,
        child: child,
      ),
    );
  }
}

class _PixelBorderPainter extends CustomPainter {
  final Color borderColor;
  final Color backgroundColor;
  final int borderWidth;
  
  _PixelBorderPainter({
    required this.borderColor,
    required this.backgroundColor,
    required this.borderWidth,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.fill;
    
    // Draw background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      bgPaint,
    );
    
    // Draw pixel-perfect border (no anti-aliasing)
    final bw = borderWidth.toDouble();
    
    // Top border
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, bw), borderPaint);
    // Bottom border
    canvas.drawRect(Rect.fromLTWH(0, size.height - bw, size.width, bw), borderPaint);
    // Left border
    canvas.drawRect(Rect.fromLTWH(0, 0, bw, size.height), borderPaint);
    // Right border
    canvas.drawRect(Rect.fromLTWH(size.width - bw, 0, bw, size.height), borderPaint);
  }
  
  @override
  bool shouldRepaint(covariant _PixelBorderPainter oldDelegate) {
    return borderColor != oldDelegate.borderColor ||
           backgroundColor != oldDelegate.backgroundColor ||
           borderWidth != oldDelegate.borderWidth;
  }
}

/// Pixel-art styled button with no rounded corners
class PixelButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final Color? textColor;
  final bool isSmall;
  final bool isEnabled;
  
  const PixelButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color,
    this.textColor,
    this.isSmall = false,
    this.isEnabled = true,
  });

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _isPressed = false;
  
  @override
  Widget build(BuildContext context) {
    final baseColor = widget.color ?? PixelPalette.amberMedium;
    final txtColor = widget.textColor ?? PixelPalette.background;
    final effectiveColor = widget.isEnabled 
        ? (_isPressed ? PixelPalette.dim(baseColor) : baseColor)
        : PixelPalette.grayDim;
    
    return GestureDetector(
      onTapDown: widget.isEnabled ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: widget.isEnabled ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: widget.isEnabled ? () => setState(() => _isPressed = false) : null,
      onTap: widget.isEnabled ? widget.onTap : null,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: widget.isSmall ? 12 : 20,
          vertical: widget.isSmall ? 8 : 12,
        ),
        decoration: BoxDecoration(
          color: effectiveColor,
          border: Border.all(
            color: _isPressed 
                ? PixelPalette.dim(effectiveColor) 
                : PixelPalette.amberBright,
            width: 2,
          ),
        ),
        child: Text(
          widget.label.toUpperCase(),
          style: TextStyle(
            color: widget.isEnabled ? txtColor : PixelPalette.grayMedium,
            fontSize: widget.isSmall ? 12 : 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}

/// Pixel-art styled toggle switch
class PixelSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;
  
  const PixelSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final onColor = activeColor ?? PixelPalette.amberBright;
    
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        width: 48,
        height: 24,
        decoration: BoxDecoration(
          color: value ? PixelPalette.dim(onColor) : PixelPalette.grayDark,
          border: Border.all(
            color: value ? onColor : PixelPalette.grayDim,
            width: 2,
          ),
        ),
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 100),
              left: value ? 24 : 2,
              top: 2,
              child: Container(
                width: 16,
                height: 16,
                color: value ? onColor : PixelPalette.grayMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pixel-art styled section header
class PixelSectionHeader extends StatelessWidget {
  final String title;
  final Color? color;
  
  const PixelSectionHeader({
    super.key,
    required this.title,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? PixelPalette.amberMedium;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            color: textColor,
          ),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 2,
              color: PixelPalette.dim(textColor, 0.3),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pixel-art styled list item
class PixelListItem extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isSelected;
  final Color? color;
  
  const PixelListItem({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.isSelected = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? PixelPalette.amberBright;
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected 
              ? PixelPalette.dim(textColor, 0.15) 
              : PixelPalette.grayDark,
          border: Border.all(
            color: isSelected ? textColor : PixelPalette.grayDim,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isSelected ? textColor : PixelPalette.grayBright,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        color: PixelPalette.dim(textColor, 0.6),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
            if (isSelected && trailing == null)
              Container(
                width: 8,
                height: 8,
                color: textColor,
              ),
          ],
        ),
      ),
    );
  }
}

/// Pixel-art styled dropdown selector
class PixelDropdown<T> extends StatelessWidget {
  final T value;
  final List<T> items;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onChanged;
  final Color? color;
  
  const PixelDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.labelBuilder,
    required this.onChanged,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? PixelPalette.amberBright;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: PixelPalette.grayDark,
        border: Border.all(color: PixelPalette.amberDark, width: 2),
      ),
      child: DropdownButton<T>(
        value: value,
        dropdownColor: PixelPalette.grayDark,
        underline: const SizedBox(),
        icon: Icon(Icons.arrow_drop_down, color: textColor),
        style: TextStyle(color: textColor, fontSize: 14),
        items: items.map((item) => DropdownMenuItem<T>(
          value: item,
          child: Text(labelBuilder(item)),
        )).toList(),
        onChanged: (v) => v != null ? onChanged(v) : null,
      ),
    );
  }
}

/// Pixel indicator dot
class PixelIndicator extends StatelessWidget {
  final bool isActive;
  final Color? activeColor;
  final double size;
  
  const PixelIndicator({
    super.key,
    this.isActive = false,
    this.activeColor,
    this.size = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      color: isActive 
          ? (activeColor ?? PixelPalette.amberBright)
          : PixelPalette.pixelDim,
    );
  }
}

/// Pixel progress bar (no smooth animation, stepped)
class PixelProgressBar extends StatelessWidget {
  final double value;
  final Color? color;
  final Color? backgroundColor;
  final double height;
  final int segments;
  
  const PixelProgressBar({
    super.key,
    required this.value,
    this.color,
    this.backgroundColor,
    this.height = 12,
    this.segments = 20,
  });

  @override
  Widget build(BuildContext context) {
    final fillColor = color ?? PixelPalette.amberBright;
    final bgColor = backgroundColor ?? PixelPalette.pixelDim;
    final filledSegments = (value * segments).round();
    
    return Container(
      height: height,
      decoration: BoxDecoration(
        border: Border.all(color: PixelPalette.amberDark, width: 2),
      ),
      child: Row(
        children: List.generate(segments, (index) {
          return Expanded(
            child: Container(
              margin: const EdgeInsets.all(1),
              color: index < filledSegments ? fillColor : bgColor,
            ),
          );
        }),
      ),
    );
  }
}
