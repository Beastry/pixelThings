import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/models/timer_models.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/providers/timer_provider.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';

class CountdownScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;

  const CountdownScreen({super.key, required this.onBack});

  @override
  ConsumerState<CountdownScreen> createState() => _CountdownScreenState();
}

class _CountdownScreenState extends ConsumerState<CountdownScreen> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timers = ref.watch(countdownProvider);

    return Container(
      color: PixelPalette.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              Expanded(
                child: timers.isEmpty
                    ? _buildEmptyState()
                    : _buildTimerList(timers),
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
              child: const Icon(Icons.hourglass_empty, color: PixelPalette.background, size: 16),
            ),
            const SizedBox(width: 12),
            const Text(
              'COUNTDOWN',
              style: TextStyle(
                color: PixelPalette.accentBlue,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
        Row(
          children: [
            GestureDetector(
              onTap: () => _showAddDialog(),
              child: Container(
                width: 32,
                height: 32,
                color: PixelPalette.accentBlue,
                child: const Icon(Icons.add, color: PixelPalette.background, size: 20),
              ),
            ),
            const SizedBox(width: 8),
            PixelButton(
              label: 'BACK',
              onTap: widget.onBack,
              isSmall: true,
              color: PixelPalette.accentBlue,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: PixelContainer(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              color: PixelPalette.grayDim,
              child: const Icon(Icons.timer_outlined, size: 32, color: PixelPalette.grayMedium),
            ),
            const SizedBox(height: 16),
            const Text(
              'NO COUNTDOWNS YET',
              style: TextStyle(
                color: PixelPalette.grayMedium,
                fontSize: 12,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 24),
            PixelButton(
              label: 'ADD COUNTDOWN',
              onTap: () => _showAddDialog(),
              color: PixelPalette.accentBlue,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimerList(List<CountdownTimer> timers) {
    return ListView.builder(
      itemCount: timers.length,
      itemBuilder: (context, index) {
        final timer = timers[index];
        return _buildTimerCard(timer);
      },
    );
  }

  Widget _buildTimerCard(CountdownTimer timer) {
    final isExpired = timer.isExpired;
    final cardColor = isExpired ? PixelPalette.accentRed : PixelPalette.accentBlue;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PixelContainer(
        borderColor: isExpired ? PixelPalette.accentRed : PixelPalette.grayDim,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // 颜色指示器
            Container(
              width: 4,
              height: 60,
              color: cardColor,
            ),
            const SizedBox(width: 16),
            // 内容
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    timer.name.toUpperCase(),
                    style: const TextStyle(
                      color: PixelPalette.grayBright,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isExpired ? 'EXPIRED' : timer.displayString,
                    style: TextStyle(
                      color: cardColor,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  Text(
                    _formatTargetDate(timer.targetDate),
                    style: const TextStyle(
                      color: PixelPalette.grayMedium,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            // 操作按钮
            GestureDetector(
              onTap: () {
                ref.read(countdownProvider.notifier).toggleTimer(timer.id);
              },
              child: Container(
                width: 32,
                height: 32,
                color: PixelPalette.grayDim,
                child: Icon(
                  timer.isActive ? Icons.pause : Icons.play_arrow,
                  color: PixelPalette.grayBright,
                  size: 18,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                ref.read(countdownProvider.notifier).removeTimer(timer.id);
              },
              child: Container(
                width: 32,
                height: 32,
                color: PixelPalette.dim(PixelPalette.accentRed, 0.3),
                child: const Icon(
                  Icons.delete_outline,
                  color: PixelPalette.accentRed,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTargetDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _showAddDialog() {
    String name = '';
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay selectedTime = TimeOfDay.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: PixelPalette.grayDark,
          shape: const RoundedRectangleBorder(),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border.all(color: PixelPalette.accentBlue, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ADD COUNTDOWN',
                  style: TextStyle(
                    color: PixelPalette.accentBlue,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  style: const TextStyle(color: PixelPalette.grayBright),
                  decoration: const InputDecoration(
                    labelText: 'NAME',
                    labelStyle: TextStyle(color: PixelPalette.grayMedium, fontSize: 10, letterSpacing: 1),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: PixelPalette.grayDim),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: PixelPalette.accentBlue),
                    ),
                  ),
                  onChanged: (value) => name = value,
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (date != null) {
                      setState(() => selectedDate = date);
                    }
                  },
                  child: _buildDateTimeRow(
                    'DATE',
                    '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (time != null) {
                      setState(() => selectedTime = time);
                    }
                  },
                  child: _buildDateTimeRow(
                    'TIME',
                    '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    PixelButton(
                      label: 'CANCEL',
                      onTap: () => Navigator.pop(context),
                      isSmall: true,
                      color: PixelPalette.grayMedium,
                    ),
                    const SizedBox(width: 12),
                    PixelButton(
                      label: 'ADD',
                      onTap: () {
                        if (name.isNotEmpty) {
                          final targetDate = DateTime(
                            selectedDate.year,
                            selectedDate.month,
                            selectedDate.day,
                            selectedTime.hour,
                            selectedTime.minute,
                          );
                          ref.read(countdownProvider.notifier).addTimer(
                            CountdownTimer(
                              id: DateTime.now().millisecondsSinceEpoch.toString(),
                              name: name,
                              targetDate: targetDate,
                            ),
                          );
                          Navigator.pop(context);
                        }
                      },
                      isSmall: true,
                      color: PixelPalette.accentBlue,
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
  
  Widget _buildDateTimeRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: PixelPalette.grayMedium,
            fontSize: 10,
            letterSpacing: 1,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: PixelPalette.grayDark,
            border: Border.all(color: PixelPalette.accentBlue, width: 1),
          ),
          child: Text(
            value,
            style: const TextStyle(
              color: PixelPalette.accentBlue,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
