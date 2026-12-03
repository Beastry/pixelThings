import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/models/timer_models.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/providers/timer_provider.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';

class AlarmScreen extends ConsumerWidget {
  final VoidCallback onBack;

  const AlarmScreen({super.key, required this.onBack});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alarms = ref.watch(alarmProvider);

    return Container(
      color: PixelPalette.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, ref),
              const SizedBox(height: 20),
              Expanded(
                child: alarms.isEmpty
                    ? _buildEmptyState(context, ref)
                    : _buildAlarmList(context, ref, alarms),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              color: PixelPalette.amberBright,
              child: const Icon(Icons.alarm, color: PixelPalette.background, size: 16),
            ),
            const SizedBox(width: 12),
            const Text(
              'ALARMS',
              style: TextStyle(
                color: PixelPalette.amberBright,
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
              onTap: () => _showAddDialog(context, ref),
              child: Container(
                width: 32,
                height: 32,
                color: PixelPalette.amberBright,
                child: const Icon(Icons.add, color: PixelPalette.background, size: 20),
              ),
            ),
            const SizedBox(width: 8),
            PixelButton(
              label: 'BACK',
              onTap: onBack,
              isSmall: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, WidgetRef ref) {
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
              child: const Icon(Icons.alarm_outlined, size: 32, color: PixelPalette.grayMedium),
            ),
            const SizedBox(height: 16),
            const Text(
              'NO ALARMS YET',
              style: TextStyle(
                color: PixelPalette.grayMedium,
                fontSize: 12,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 24),
            PixelButton(
              label: 'ADD ALARM',
              onTap: () => _showAddDialog(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlarmList(BuildContext context, WidgetRef ref, List<Alarm> alarms) {
    return ListView.builder(
      itemCount: alarms.length,
      itemBuilder: (context, index) {
        final alarm = alarms[index];
        return _buildAlarmCard(context, ref, alarm);
      },
    );
  }

  Widget _buildAlarmCard(BuildContext context, WidgetRef ref, Alarm alarm) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PixelContainer(
        borderColor: alarm.isEnabled ? PixelPalette.amberMedium : PixelPalette.grayDim,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // 时间
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alarm.timeString,
                    style: TextStyle(
                      color: alarm.isEnabled ? PixelPalette.amberBright : PixelPalette.grayMedium,
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alarm.name.toUpperCase(),
                    style: TextStyle(
                      color: alarm.isEnabled ? PixelPalette.grayBright : PixelPalette.grayDim,
                      fontSize: 11,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    alarm.repeatString.toUpperCase(),
                    style: TextStyle(
                      color: alarm.isEnabled ? PixelPalette.amberDim : PixelPalette.grayDim,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            // 开关
            PixelSwitch(
              value: alarm.isEnabled,
              onChanged: (_) {
                ref.read(alarmProvider.notifier).toggleAlarm(alarm.id);
              },
            ),
            const SizedBox(width: 12),
            // 删除
            GestureDetector(
              onTap: () {
                ref.read(alarmProvider.notifier).removeAlarm(alarm.id);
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

  void _showAddDialog(BuildContext context, WidgetRef ref) {
    String name = 'Alarm';
    TimeOfDay selectedTime = TimeOfDay.now();
    AlarmRepeat repeat = AlarmRepeat.once;
    List<int> customDays = [];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: PixelPalette.grayDark,
          shape: const RoundedRectangleBorder(),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border.all(color: PixelPalette.amberMedium, width: 2),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ADD ALARM',
                    style: TextStyle(
                      color: PixelPalette.amberBright,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // 时间选择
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
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: PixelPalette.grayDark,
                        border: Border.all(color: PixelPalette.amberDark, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(
                            color: PixelPalette.amberBright,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 4,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 名称
                  TextField(
                    style: const TextStyle(color: PixelPalette.grayBright),
                    decoration: const InputDecoration(
                      labelText: 'NAME',
                      labelStyle: TextStyle(color: PixelPalette.grayMedium, fontSize: 10, letterSpacing: 1),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: PixelPalette.grayDim),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: PixelPalette.amberMedium),
                      ),
                    ),
                    controller: TextEditingController(text: name),
                    onChanged: (value) => name = value,
                  ),
                  const SizedBox(height: 16),
                  // 重复选项
                  const Text(
                    'REPEAT',
                    style: TextStyle(color: PixelPalette.grayMedium, fontSize: 10, letterSpacing: 1),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AlarmRepeat.values.map((r) {
                      String label;
                      switch (r) {
                        case AlarmRepeat.once:
                          label = 'ONCE';
                          break;
                        case AlarmRepeat.daily:
                          label = 'DAILY';
                          break;
                        case AlarmRepeat.weekdays:
                          label = 'WEEKDAYS';
                          break;
                        case AlarmRepeat.weekends:
                          label = 'WEEKENDS';
                          break;
                        case AlarmRepeat.custom:
                          label = 'CUSTOM';
                          break;
                      }
                      final isSelected = r == repeat;
                      return GestureDetector(
                        onTap: () => setState(() => repeat = r),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? PixelPalette.dim(PixelPalette.amberBright, 0.2) : PixelPalette.grayDark,
                            border: Border.all(
                              color: isSelected ? PixelPalette.amberMedium : PixelPalette.grayDim,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              color: isSelected ? PixelPalette.amberBright : PixelPalette.grayMedium,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  // 自定义天数选择
                  if (repeat == AlarmRepeat.custom) ...[
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(7, (index) {
                        final day = index + 1;
                        final dayNames = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                        final isSelected = customDays.contains(day);
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                customDays.remove(day);
                              } else {
                                customDays.add(day);
                              }
                            });
                          },
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: isSelected ? PixelPalette.amberBright : PixelPalette.grayDim,
                              border: Border.all(
                                color: isSelected ? PixelPalette.amberBright : PixelPalette.grayDim,
                                width: 2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              dayNames[index],
                              style: TextStyle(
                                color: isSelected ? PixelPalette.background : PixelPalette.grayMedium,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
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
                          ref.read(alarmProvider.notifier).addAlarm(
                            Alarm(
                              id: DateTime.now().millisecondsSinceEpoch.toString(),
                              name: name,
                              hour: selectedTime.hour,
                              minute: selectedTime.minute,
                              repeat: repeat,
                              customDays: customDays,
                            ),
                          );
                          Navigator.pop(context);
                        },
                        isSmall: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
