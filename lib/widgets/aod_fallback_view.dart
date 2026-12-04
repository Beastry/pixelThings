import 'package:flutter/material.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/platform/mobile/aod_fallback_info.dart';
import 'package:pixel_things/platform/mobile/keep_screen_on.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';

/// Live keep-on fallback. Listens to [KeepScreenOn] and does not take its
/// own wake lock.
class AodFallbackView extends StatelessWidget {
  /// Short strip for the clock screen. The full card is the settings page.
  final bool compact;

  const AodFallbackView({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AodStatus>(
      valueListenable: KeepScreenOn.statusListenable,
      builder: (context, status, _) {
        final info = AodFallbackInfo(
          status: status,
          platform: KeepScreenOn.platformKind,
        );
        if (compact) {
          return AodFallbackClockBar(info: info);
        }
        return AodFallbackSettingsCard(info: info);
      },
    );
  }
}

/// One strip under the pixel canvas. It is not drawn on top of the time.
class AodFallbackClockBar extends StatelessWidget {
  final AodFallbackInfo info;

  const AodFallbackClockBar({super.key, required this.info});

  @override
  Widget build(BuildContext context) {
    final active = info.status == AodStatus.chargingKeepOn ||
        info.status == AodStatus.manualKeepOn;
    return ColoredBox(
      color: PixelPalette.background,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: PixelPalette.amberDark, width: 2),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 2, right: 8),
              color: active ? PixelPalette.accentGreen : PixelPalette.grayDim,
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SYSTEM AOD: NOT AVAILABLE',
                    style: TextStyle(
                      color: PixelPalette.amberMedium,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    info.clockModeLine,
                    style: const TextStyle(
                      color: PixelPalette.amberBright,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.4,
                    ),
                  ),
                  Text(
                    info.clockLimitsLine,
                    style: const TextStyle(
                      color: PixelPalette.grayBright,
                      fontSize: 10,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Settings card in the same pixel-art chrome as the other sections.
class AodFallbackSettingsCard extends StatelessWidget {
  final AodFallbackInfo info;

  const AodFallbackSettingsCard({super.key, required this.info});

  @override
  Widget build(BuildContext context) {
    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _block(
            label: 'SYSTEM AOD',
            value: info.systemAodHeadline,
            detail: info.systemAodExplanation,
          ),
          const SizedBox(height: 12),
          _block(
            label: 'CURRENT MODE',
            value: info.modeLabel,
            detail: info.modeExplanation,
          ),
          const SizedBox(height: 12),
          _block(
            label: 'LIMITS',
            value: null,
            detail: info.limitsExplanation,
          ),
        ],
      ),
    );
  }

  Widget _block({
    required String label,
    required String? value,
    required String detail,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: PixelPalette.amberMedium,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        if (value != null) ...[
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: PixelPalette.amberBright,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.4,
            ),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          detail,
          style: const TextStyle(
            color: PixelPalette.grayBright,
            fontSize: 11,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}
