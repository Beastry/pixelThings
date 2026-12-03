import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/models/timer_models.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/providers/timer_provider.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';

class PomodoroScreen extends ConsumerWidget {
  final VoidCallback onBack;

  const PomodoroScreen({super.key, required this.onBack});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(pomodoroProvider);
    final notifier = ref.read(pomodoroProvider.notifier);

    return Container(
      color: PixelPalette.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              _buildHeader(context),
              const Spacer(),
              _buildTimer(session),
              const SizedBox(height: 32),
              _buildControls(session, notifier),
              const SizedBox(height: 20),
              _buildSessionIndicator(session),
              const Spacer(),
              _buildSettings(context, ref, session),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              color: PixelPalette.accentRed,
              child: const Icon(Icons.timer, color: PixelPalette.background, size: 16),
            ),
            const SizedBox(width: 12),
            const Text(
              'POMODORO',
              style: TextStyle(
                color: PixelPalette.accentRed,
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
          color: PixelPalette.accentRed,
        ),
      ],
    );
  }

  Widget _buildTimer(PomodoroSession session) {
    final stateColor = _getPixelStateColor(session.state);
    
    return Column(
      children: [
        // 状态标签
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: PixelPalette.dim(stateColor, 0.2),
            border: Border.all(color: stateColor, width: 2),
          ),
          child: Text(
            session.stateLabel.toUpperCase(),
            style: TextStyle(
              color: stateColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(height: 24),
        // 时间显示
        PixelContainer(
          padding: const EdgeInsets.all(24),
          borderColor: stateColor,
          child: Column(
            children: [
              // 进度条
              PixelProgressBar(
                value: session.progress,
                color: stateColor,
                height: 16,
                segments: 25,
              ),
              const SizedBox(height: 20),
              // 时间文字
              Text(
                session.state == PomodoroState.idle
                    ? '${session.settings.focusMinutes}:00'
                    : session.timeDisplay,
                style: TextStyle(
                  color: stateColor,
                  fontSize: 56,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Color _getPixelStateColor(PomodoroState state) {
    switch (state) {
      case PomodoroState.focus:
        return PixelPalette.accentRed;
      case PomodoroState.shortBreak:
        return PixelPalette.accentGreen;
      case PomodoroState.longBreak:
        return PixelPalette.accentBlue;
      case PomodoroState.paused:
        return PixelPalette.amberMedium;
      default:
        return PixelPalette.grayBright;
    }
  }

  Widget _buildControls(PomodoroSession session, PomodoroNotifier notifier) {
    final isRunning = session.state == PomodoroState.focus ||
        session.state == PomodoroState.shortBreak ||
        session.state == PomodoroState.longBreak;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (session.state == PomodoroState.idle) ...[
          PixelButton(
            label: 'START',
            onTap: notifier.startFocus,
            color: PixelPalette.accentRed,
          ),
        ] else if (session.state == PomodoroState.paused) ...[
          PixelButton(
            label: 'RESUME',
            onTap: notifier.resume,
            color: PixelPalette.accentGreen,
          ),
          const SizedBox(width: 12),
          PixelButton(
            label: 'STOP',
            onTap: notifier.stop,
            color: PixelPalette.grayMedium,
          ),
        ] else if (isRunning) ...[
          PixelButton(
            label: 'PAUSE',
            onTap: notifier.pause,
            color: PixelPalette.amberMedium,
          ),
          const SizedBox(width: 12),
          PixelButton(
            label: 'SKIP',
            onTap: notifier.skip,
            color: PixelPalette.grayMedium,
          ),
        ],
      ],
    );
  }

  Widget _buildSessionIndicator(PomodoroSession session) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(session.settings.sessionsBeforeLongBreak, (index) {
        final isCompleted = index < session.completedSessions % session.settings.sessionsBeforeLongBreak;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: isCompleted ? PixelPalette.accentRed : PixelPalette.pixelDim,
            border: Border.all(
              color: PixelPalette.accentRed,
              width: 2,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSettings(BuildContext context, WidgetRef ref, PomodoroSession session) {
    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSettingRow(
            'FOCUS',
            '${session.settings.focusMinutes} MIN',
            () => _showTimePicker(context, ref, 'focus', session.settings.focusMinutes),
          ),
          Container(height: 1, color: PixelPalette.grayDim, margin: const EdgeInsets.symmetric(vertical: 8)),
          _buildSettingRow(
            'SHORT BREAK',
            '${session.settings.shortBreakMinutes} MIN',
            () => _showTimePicker(context, ref, 'short', session.settings.shortBreakMinutes),
          ),
          Container(height: 1, color: PixelPalette.grayDim, margin: const EdgeInsets.symmetric(vertical: 8)),
          _buildSettingRow(
            'LONG BREAK',
            '${session.settings.longBreakMinutes} MIN',
            () => _showTimePicker(context, ref, 'long', session.settings.longBreakMinutes),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingRow(String label, String value, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: PixelPalette.grayMedium,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: PixelPalette.grayDark,
                border: Border.all(color: PixelPalette.amberDark, width: 1),
              ),
              child: Text(
                value,
                style: const TextStyle(
                  color: PixelPalette.amberBright,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTimePicker(BuildContext context, WidgetRef ref, String type, int currentValue) {
    final values = [5, 10, 15, 20, 25, 30, 45, 60];
    showModalBottomSheet(
      context: context,
      backgroundColor: PixelPalette.grayDark,
      shape: const RoundedRectangleBorder(),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: PixelPalette.amberMedium, width: 2)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'SELECT DURATION',
              style: TextStyle(
                color: PixelPalette.amberBright,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: values.map((v) {
                final isSelected = v == currentValue;
                return GestureDetector(
                  onTap: () {
                    final notifier = ref.read(pomodoroProvider.notifier);
                    final session = ref.read(pomodoroProvider);
                    PomodoroSettings newSettings;
                    switch (type) {
                      case 'focus':
                        newSettings = session.settings.copyWith(focusMinutes: v);
                        break;
                      case 'short':
                        newSettings = session.settings.copyWith(shortBreakMinutes: v);
                        break;
                      case 'long':
                        newSettings = session.settings.copyWith(longBreakMinutes: v);
                        break;
                      default:
                        return;
                    }
                    notifier.updateSettings(newSettings);
                    Navigator.pop(context);
                  },
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: isSelected ? PixelPalette.dim(PixelPalette.amberBright, 0.2) : PixelPalette.grayDark,
                      border: Border.all(
                        color: isSelected ? PixelPalette.amberBright : PixelPalette.grayDim,
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$v',
                      style: TextStyle(
                        color: isSelected ? PixelPalette.amberBright : PixelPalette.grayBright,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
