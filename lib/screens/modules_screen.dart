import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/models/display_module.dart';
import 'package:pixel_things/core/utils/color_utils.dart';
import 'package:pixel_things/providers/module_provider.dart';

class ModulesScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;

  const ModulesScreen({super.key, required this.onBack});

  @override
  ConsumerState<ModulesScreen> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends ConsumerState<ModulesScreen> {
  @override
  Widget build(BuildContext context) {
    final moduleSettings = ref.watch(moduleProvider);
    final modules = moduleSettings.modules.toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    return Container(
      color: const Color(0xFF1A1A1A),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 16),
              const Text(
                'Toggle modules on/off and drag to reorder. Enabled modules cycle on the display.',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ReorderableListView.builder(
                  itemCount: modules.length,
                  onReorder: (oldIndex, newIndex) => _onReorder(modules, oldIndex, newIndex),
                  itemBuilder: (context, index) {
                    final module = modules[index];
                    return _ModuleListItem(
                      key: ValueKey(module.type),
                      module: module,
                      canMoveUp: index > 0,
                      canMoveDown: index < modules.length - 1,
                      onMoveUp: () => ref.read(moduleProvider.notifier).moveModuleUp(module.type),
                      onMoveDown: () => ref.read(moduleProvider.notifier).moveModuleDown(module.type),
                      onToggle: () => _toggleModule(module.type),
                      onConfigure: module.type.requiresConfiguration
                          ? () => _showConfigDialog(module)
                          : null,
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
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Display Modules',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        TextButton(
          onPressed: widget.onBack,
          child: const Text(
            'Back',
            style: TextStyle(
              color: PixelColors.timeColor,
              fontSize: 16,
            ),
          ),
        ),
      ],
    );
  }

  void _onReorder(List<ModuleState> modules, int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    if (oldIndex == newIndex) return;
    final module = modules[oldIndex];
    ref.read(moduleProvider.notifier).moveModuleTo(module.type, newIndex);
  }

  void _toggleModule(ModuleType type) {
    ref.read(moduleProvider.notifier).toggleModule(type);
  }

  void _showConfigDialog(ModuleState module) {
    showDialog(
      context: context,
      builder: (context) => _ModuleConfigDialog(module: module),
    );
  }
}

class _ModuleListItem extends StatelessWidget {
  final ModuleState module;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onToggle;
  final VoidCallback? onConfigure;

  const _ModuleListItem({
    super.key,
    required this.module,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onToggle,
    this.onConfigure,
  });

  @override
  Widget build(BuildContext context) {
    final isConfigured = _isConfigured();
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: module.enabled
            ? PixelColors.timeColor.withOpacity(0.15)
            : const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          leading: Icon(
            _getIcon(),
            color: module.enabled ? PixelColors.timeColor : Colors.white54,
          ),
          title: Text(
            module.type.displayName,
            style: TextStyle(
              color: module.enabled ? PixelColors.timeColor : Colors.white,
              fontWeight: module.enabled ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          subtitle: Text(
            module.type.requiresConfiguration && !isConfigured
                ? 'Tap gear to configure'
                : module.type.description,
            style: TextStyle(
              color: module.type.requiresConfiguration && !isConfigured
                  ? Colors.orange.withOpacity(0.8)
                  : Colors.white54,
              fontSize: 12,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onConfigure != null)
                IconButton(
                  icon: Icon(
                    Icons.settings,
                    color: !isConfigured ? Colors.orange : Colors.white54,
                  ),
                  onPressed: onConfigure,
                  tooltip: 'Configure',
                ),
              IconButton(
                icon: const Icon(Icons.arrow_upward, size: 18),
                color: canMoveUp ? Colors.white70 : Colors.white24,
                onPressed: canMoveUp ? onMoveUp : null,
                tooltip: 'Move up',
              ),
              IconButton(
                icon: const Icon(Icons.arrow_downward, size: 18),
                color: canMoveDown ? Colors.white70 : Colors.white24,
                onPressed: canMoveDown ? onMoveDown : null,
                tooltip: 'Move down',
              ),
              Switch(
                value: module.enabled,
                onChanged: (_) => onToggle(),
                activeColor: PixelColors.timeColor,
              ),
              const Icon(Icons.drag_handle, color: Colors.white38),
            ],
          ),
        ),
      ),
    );
  }

  bool _isConfigured() {
    switch (module.type) {
      case ModuleType.weather:
        return module.config.city != null && module.config.city!.isNotEmpty;
      case ModuleType.bilibili:
        return module.config.userId != null && module.config.userId!.isNotEmpty;
      case ModuleType.github:
        return module.config.username != null && module.config.username!.isNotEmpty;
      case ModuleType.stocks:
        return module.config.stockSymbol != null && module.config.stockSymbol!.isNotEmpty;
      case ModuleType.customText:
        return module.config.customText != null && module.config.customText!.isNotEmpty;
      case ModuleType.countdown:
        return module.config.targetDate != null;
      default:
        return true;
    }
  }

  IconData _getIcon() {
    switch (module.type) {
      case ModuleType.dateTime:
        return Icons.access_time;
      case ModuleType.weather:
        return Icons.wb_sunny;
      case ModuleType.bilibili:
        return Icons.play_circle_outline;
      case ModuleType.github:
        return Icons.code;
      case ModuleType.stocks:
        return Icons.trending_up;
      case ModuleType.customText:
        return Icons.text_fields;
      case ModuleType.battery:
        return Icons.battery_std;
      case ModuleType.countdown:
        return Icons.hourglass_empty;
    }
  }
}

class _ModuleConfigDialog extends ConsumerStatefulWidget {
  final ModuleState module;

  const _ModuleConfigDialog({required this.module});

  @override
  ConsumerState<_ModuleConfigDialog> createState() => _ModuleConfigDialogState();
}

class _ModuleConfigDialogState extends ConsumerState<_ModuleConfigDialog> {
  late TextEditingController _controller1;
  late TextEditingController _controller2;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _controller1 = TextEditingController();
    _controller2 = TextEditingController();
    _loadConfig();
  }

  void _loadConfig() {
    final config = widget.module.config;
    switch (widget.module.type) {
      case ModuleType.weather:
        _controller1.text = config.city ?? '';
        _controller2.text = config.apiKey ?? '';
        break;
      case ModuleType.bilibili:
        _controller1.text = config.userId ?? '';
        break;
      case ModuleType.github:
        _controller1.text = config.username ?? '';
        break;
      case ModuleType.stocks:
        _controller1.text = config.stockSymbol ?? '';
        _controller2.text = config.apiKey ?? '';
        break;
      case ModuleType.customText:
        _controller1.text = config.customText ?? '';
        break;
      case ModuleType.countdown:
        _controller1.text = config.targetLabel ?? '';
        _selectedDate = config.targetDate;
        break;
      default:
        break;
    }
  }

  @override
  void dispose() {
    _controller1.dispose();
    _controller2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF2A2A2A),
      title: Text(
        'Configure ${widget.module.type.displayName}',
        style: const TextStyle(color: Colors.white),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _buildConfigFields(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _saveConfig,
          child: const Text('Save'),
        ),
      ],
    );
  }

  List<Widget> _buildConfigFields() {
    switch (widget.module.type) {
      case ModuleType.weather:
        return [
          _buildTextField(_controller1, 'City', 'e.g. Beijing, Tokyo'),
          const SizedBox(height: 16),
          _buildTextField(_controller2, 'API Key (optional)', 'OpenWeatherMap API key'),
          const SizedBox(height: 8),
          const Text(
            'Get a free API key at openweathermap.org. Without a key, demo data is shown.',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ];
      case ModuleType.bilibili:
        return [
          _buildTextField(_controller1, 'Bilibili UID', 'Your Bilibili user ID'),
          const SizedBox(height: 8),
          const Text(
            'Find your UID in your Bilibili profile URL (e.g. space.bilibili.com/12345)',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ];
      case ModuleType.github:
        return [
          _buildTextField(_controller1, 'GitHub Username', 'Your GitHub username'),
          const SizedBox(height: 8),
          const Text(
            'Shows your follower count from GitHub.',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ];
      case ModuleType.stocks:
        return [
          _buildTextField(_controller1, 'Stock Symbol', 'e.g. AAPL, GOOGL'),
          const SizedBox(height: 16),
          _buildTextField(_controller2, 'API Key (optional)', 'Alpha Vantage API key'),
          const SizedBox(height: 8),
          const Text(
            'Get a free API key at alphavantage.co. Without a key, demo data is shown.',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ];
      case ModuleType.customText:
        return [
          _buildTextField(_controller1, 'Custom Text', 'Text to display'),
          const SizedBox(height: 8),
          const Text(
            'Only uppercase letters and numbers are supported.',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ];
      case ModuleType.countdown:
        return [
          _buildTextField(_controller1, 'Label (optional)', 'e.g. XMAS'),
          const SizedBox(height: 16),
          _buildDatePicker(),
        ];
      default:
        return [
          const Text(
            'No configuration needed.',
            style: TextStyle(color: Colors.white54),
          ),
        ];
    }
  }

  Widget _buildTextField(TextEditingController controller, String label, String hint) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
        enabledBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: Colors.white38),
        ),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: PixelColors.timeColor),
        ),
      ),
    );
  }

  Widget _buildDatePicker() {
    return Row(
      children: [
        Expanded(
          child: Text(
            _selectedDate != null
                ? 'Target: ${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}'
                : 'No date selected',
            style: const TextStyle(color: Colors.white70),
          ),
        ),
        TextButton(
          onPressed: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _selectedDate ?? DateTime.now().add(const Duration(days: 30)),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
            );
            if (date != null) {
              setState(() => _selectedDate = date);
            }
          },
          child: const Text('Select Date'),
        ),
      ],
    );
  }

  void _saveConfig() {
    ModuleConfig newConfig;
    switch (widget.module.type) {
      case ModuleType.weather:
        newConfig = ModuleConfig(
          city: _controller1.text.isNotEmpty ? _controller1.text : null,
          apiKey: _controller2.text.isNotEmpty ? _controller2.text : null,
        );
        break;
      case ModuleType.bilibili:
        newConfig = ModuleConfig(
          userId: _controller1.text.isNotEmpty ? _controller1.text : null,
        );
        break;
      case ModuleType.github:
        newConfig = ModuleConfig(
          username: _controller1.text.isNotEmpty ? _controller1.text : null,
        );
        break;
      case ModuleType.stocks:
        newConfig = ModuleConfig(
          stockSymbol: _controller1.text.isNotEmpty ? _controller1.text : null,
          apiKey: _controller2.text.isNotEmpty ? _controller2.text : null,
        );
        break;
      case ModuleType.customText:
        newConfig = ModuleConfig(
          customText: _controller1.text.isNotEmpty ? _controller1.text : null,
        );
        break;
      case ModuleType.countdown:
        newConfig = ModuleConfig(
          targetLabel: _controller1.text.isNotEmpty ? _controller1.text : null,
          targetDate: _selectedDate,
        );
        break;
      default:
        newConfig = const ModuleConfig();
    }

    ref.read(moduleProvider.notifier).updateModuleConfig(
      widget.module.type,
      newConfig,
    );

    Navigator.pop(context);
  }
}
