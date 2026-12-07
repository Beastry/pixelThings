import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/providers/app_state.dart';
import 'package:pixel_things/providers/settings_provider.dart';
import 'package:pixel_things/core/models/app_settings.dart';
import 'package:pixel_things/core/models/app_theme.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/core/sprites/pixel_cat.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';
import 'package:pixel_things/widgets/pixel_cat_view.dart';
import 'package:pixel_things/widgets/aod_fallback_view.dart';
import 'package:pixel_things/platform/platform_utils.dart';
import 'package:pixel_things/platform/settings_backup.dart';
import 'package:pixel_things/platform/desktop/screensaver_handler.dart';
import 'package:pixel_things/platform/desktop/launch_at_startup_handler.dart';
import 'package:pixel_things/platform/desktop/window_handler.dart';
import 'package:pixel_things/screens/pomodoro_screen.dart';
import 'package:pixel_things/screens/countdown_screen.dart';
import 'package:pixel_things/screens/alarm_screen.dart';
import 'package:pixel_things/screens/modules_screen.dart';
import 'package:pixel_things/screens/pixel_art_studio.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;

  const SettingsScreen({super.key, required this.onBack});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(settingsProvider.notifier).initialize();
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(appStateProvider);
    final plugins = appState.availablePlugins;
    final activePluginId = appState.activePluginId;

    return Container(
      color: PixelPalette.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: [
                    const PixelSectionHeader(title: 'Pixel Art Studio'),
                    const SizedBox(height: 8),
                    _buildPixelArtStudioEntry(),
                    const SizedBox(height: 20),
                    const PixelSectionHeader(title: 'Effects'),
                    const SizedBox(height: 8),
                    _buildEffectsGrid(ref, plugins, activePluginId),
                    const SizedBox(height: 20),
                    const PixelSectionHeader(title: 'Theme'),
                    const SizedBox(height: 8),
                    _buildThemeSelector(),
                    const SizedBox(height: 20),
                    const PixelSectionHeader(title: 'Pixels'),
                    const SizedBox(height: 8),
                    _buildPixelGridSettings(),
                    const SizedBox(height: 20),
                    const PixelSectionHeader(title: 'Display Modules'),
                    const SizedBox(height: 8),
                    _buildModulesButton(),
                    const SizedBox(height: 20),
                    const PixelSectionHeader(title: 'Pixel cat'),
                    const SizedBox(height: 8),
                    _buildCatSettings(),
                    const SizedBox(height: 20),
                    const PixelSectionHeader(title: 'Screen'),
                    const SizedBox(height: 8),
                    const AodFallbackView(),
                    const SizedBox(height: 20),
                    const PixelSectionHeader(title: 'Tools'),
                    const SizedBox(height: 8),
                    _buildToolsSection(),
                    if (PlatformUtils.isDesktop) ...[
                      const SizedBox(height: 20),
                      const PixelSectionHeader(title: 'Screensaver'),
                      const SizedBox(height: 8),
                      _buildScreensaverSettings(),
                    ],
                    const SizedBox(height: 20),
                    const PixelSectionHeader(title: 'Language'),
                    const SizedBox(height: 8),
                    _buildLanguageSelector(),
                    const SizedBox(height: 20),
                    const PixelSectionHeader(title: 'Backup'),
                    const SizedBox(height: 8),
                    _buildBackupSection(),
                    const SizedBox(height: 20),
                    const PixelSectionHeader(title: 'Controls'),
                    const SizedBox(height: 8),
                    _buildControlsInfo(),
                    const SizedBox(height: 24),
                  ],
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
              child: const Icon(Icons.settings, color: PixelPalette.background, size: 16),
            ),
            const SizedBox(width: 12),
            const Text(
              'SETTINGS',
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
          onTap: widget.onBack,
          isSmall: true,
        ),
      ],
    );
  }
  
  Widget _buildPixelArtStudioEntry() {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => PixelArtStudio(
              onBack: () => Navigator.pop(context),
            ),
          ),
        );
      },
      child: PixelContainer(
        borderColor: PixelPalette.amberMedium,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              color: PixelPalette.amberDim,
              child: const Icon(Icons.grid_3x3, color: PixelPalette.amberBright, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PIXEL ART STUDIO',
                    style: TextStyle(
                      color: PixelPalette.amberBright,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Create, import, and share pixel art',
                    style: TextStyle(
                      color: PixelPalette.grayMedium,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 24,
              height: 24,
              color: PixelPalette.amberDark,
              child: const Icon(Icons.chevron_right, color: PixelPalette.amberMedium, size: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScreensaverSettings() {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _PixelSettingsSwitch(
            title: 'ENABLE SCREENSAVER',
            subtitle: 'Activate after idle timeout',
            value: settings.screensaverEnabled,
            onChanged: (value) {
              settingsNotifier.setScreensaverEnabled(value);
              ScreensaverHandler.instance.setEnabled(value);
            },
          ),
          const SizedBox(height: 12),
          _PixelSettingsDropdown(
            title: 'IDLE TIMEOUT',
            value: settings.screensaverTimeoutMin,
            items: const [1, 2, 5, 10, 15, 30],
            suffix: 'min',
            onChanged: (value) {
              settingsNotifier.setScreensaverTimeout(value);
              ScreensaverHandler.instance.setIdleTimeout(
                Duration(minutes: value),
              );
            },
          ),
          const SizedBox(height: 12),
          _PixelSettingsSwitch(
            title: 'LAUNCH AT STARTUP',
            subtitle: 'Start automatically when system boots',
            value: settings.launchAtStartup,
            onChanged: (value) async {
              settingsNotifier.setLaunchAtStartup(value);
              await LaunchAtStartupHandler.setEnabled(value);
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PixelButton(
                  label: 'SCREENSAVER',
                  onTap: () {
                    ScreensaverHandler.instance.forceActivate();
                    widget.onBack();
                  },
                  isSmall: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PixelButton(
                  label: 'FULLSCREEN',
                  onTap: () {
                    WindowHandler.instance.toggleFullscreen();
                  },
                  isSmall: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


  Widget _buildModulesButton() {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ModulesScreen(
              onBack: () => Navigator.pop(context),
            ),
          ),
        );
      },
      child: PixelContainer(
        borderColor: PixelPalette.amberMedium,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              color: PixelPalette.amberDim,
              child: const Icon(
                Icons.dashboard_customize,
                color: PixelPalette.amberBright,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DISPLAY MODULES',
                    style: TextStyle(
                      color: PixelPalette.amberBright,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Toggle, reorder, and configure display modules',
                    style: TextStyle(
                      color: PixelPalette.grayMedium,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 24,
              height: 24,
              color: PixelPalette.amberDark,
              child: const Icon(
                Icons.chevron_right,
                color: PixelPalette.amberMedium,
                size: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCatSettings() {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final appState = ref.read(appStateProvider);

    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'PLACEHOLDER PIXEL CAT',
              style: TextStyle(
                color: PixelPalette.grayMedium,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _CatPosePreview(pose: CatPose.standing, label: 'STANDING'),
              _CatPosePreview(pose: CatPose.sitting, label: 'SITTING'),
              _CatPosePreview(pose: CatPose.sleeping, label: 'SLEEPING'),
            ],
          ),
          const SizedBox(height: 16),
          _PixelSettingsSwitch(
            title: 'SHOW BELOW THE TIME',
            subtitle: 'Sitting pixel cat under the clock',
            value: settings.showCatDecoration,
            onChanged: (value) {
              settingsNotifier.setShowCatDecoration(value);
              appState.setCatSettings(showDecoration: value);
            },
          ),
          const SizedBox(height: 12),
          _PixelSettingsSwitch(
            title: 'SHOW LOADING ANIMATION',
            subtitle: 'Walking cat on startup',
            value: settings.showCatLoading,
            onChanged: (value) {
              settingsNotifier.setShowCatLoading(value);
              appState.setCatSettings(showLoading: value);
              if (value) appState.startCatLoading();
            },
          ),
          const SizedBox(height: 12),
          _PixelSettingsSwitch(
            title: 'SHOW IDLE CAT',
            subtitle: 'Sleeping cat when the screen is kept on',
            value: settings.showCatIdle,
            onChanged: (value) {
              settingsNotifier.setShowCatIdle(value);
              appState.setCatSettings(showIdle: value);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPixelGridSettings() {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final cellSizes = [
      for (var size = AppSettings.cellSizeMin;
          size <= AppSettings.cellSizeMax;
          size++)
        size,
    ];
    final cellGaps = [
      for (var gap = AppSettings.cellGapMin;
          gap <= AppSettings.cellGapMax;
          gap++)
        gap,
    ];

    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'DEVICE PIXELS',
              style: TextStyle(
                color: PixelPalette.grayMedium,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _PixelSettingsDropdown(
            title: 'CELL SIZE',
            value: settings.cellSize,
            items: cellSizes,
            suffix: 'px',
            onChanged: settingsNotifier.setCellSize,
          ),
          const SizedBox(height: 12),
          _PixelSettingsDropdown(
            title: 'CELL GAP',
            value: settings.cellGap,
            items: cellGaps,
            suffix: 'px',
            onChanged: settingsNotifier.setCellGap,
          ),
        ],
      ),
    );
  }

  Widget _buildThemeSelector() {
    final settings = ref.watch(settingsProvider);
    final currentThemeId = settings.themeId;

    return SizedBox(
      height: 72,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: AppThemes.all.length,
        itemBuilder: (context, index) {
          final theme = AppThemes.all[index];
          final isSelected = theme.id == currentThemeId;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                ref.read(settingsProvider.notifier).setTheme(theme.id);
              },
              child: Container(
                width: 72,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? PixelPalette.dim(theme.timeColor, 0.2)
                      : PixelPalette.grayDark,
                  border: Border.all(
                    color: isSelected ? theme.timeColor : PixelPalette.grayDim,
                    width: 2,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      color: theme.timeColor,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      theme.name.split(' ').first.toUpperCase(),
                      style: TextStyle(
                        color: isSelected ? theme.timeColor : PixelPalette.grayMedium,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildToolsSection() {
    return Row(
      children: [
        _buildToolButton(
          icon: Icons.timer,
          label: 'POMODORO',
          color: PixelPalette.accentRed,
          onTap: () => _navigateToTool('pomodoro'),
        ),
        const SizedBox(width: 8),
        _buildToolButton(
          icon: Icons.hourglass_empty,
          label: 'COUNTDOWN',
          color: PixelPalette.accentBlue,
          onTap: () => _navigateToTool('countdown'),
        ),
        const SizedBox(width: 8),
        _buildToolButton(
          icon: Icons.alarm,
          label: 'ALARM',
          color: PixelPalette.amberBright,
          onTap: () => _navigateToTool('alarm'),
        ),
      ],
    );
  }

  Widget _buildToolButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: PixelPalette.dim(color, 0.15),
            border: Border.all(color: PixelPalette.dim(color, 0.5), width: 2),
          ),
          child: Column(
            children: [
              Container(
                width: 28,
                height: 28,
                color: PixelPalette.dim(color, 0.3),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToTool(String tool) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) {
          switch (tool) {
            case 'pomodoro':
              return PomodoroScreen(onBack: () => Navigator.pop(context));
            case 'countdown':
              return CountdownScreen(onBack: () => Navigator.pop(context));
            case 'alarm':
              return AlarmScreen(onBack: () => Navigator.pop(context));
            default:
              return const SizedBox();
          }
        },
      ),
    );
  }

  Widget _buildLanguageSelector() {
    final settings = ref.watch(settingsProvider);
    final currentLang = settings.languageCode;

    final languages = [
      ('system', 'SYS', Icons.settings),
      ('en', 'EN', Icons.language),
      ('zh', '中文', Icons.translate),
    ];

    return Row(
      children: languages.map((lang) {
        final isSelected = lang.$1 == currentLang;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () {
              ref.read(settingsProvider.notifier).setLanguage(lang.$1);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? PixelPalette.dim(PixelPalette.amberBright, 0.2)
                    : PixelPalette.grayDark,
                border: Border.all(
                  color: isSelected ? PixelPalette.amberMedium : PixelPalette.grayDim,
                  width: 2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    color: isSelected ? PixelPalette.amberDim : PixelPalette.grayDim,
                    child: Icon(
                      lang.$3,
                      color: isSelected ? PixelPalette.amberBright : PixelPalette.grayMedium,
                      size: 10,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    lang.$2,
                    style: TextStyle(
                      color: isSelected ? PixelPalette.amberBright : PixelPalette.grayMedium,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBackupSection() {
    final settings = ref.watch(settingsProvider);

    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: PixelButton(
                  label: 'EXPORT',
                  onTap: () async {
                    await SettingsBackup.shareSettings(settings);
                  },
                  isSmall: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PixelButton(
                  label: 'IMPORT',
                  onTap: () async {
                    final imported = await SettingsBackup.importSettings();
                    if (imported != null) {
                      await ref.read(settingsProvider.notifier).updateSettings((_) => imported);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Settings imported'),
                            backgroundColor: PixelPalette.accentGreen,
                          ),
                        );
                      }
                    }
                  },
                  isSmall: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: PixelButton(
                  label: 'COPY',
                  onTap: () async {
                    final json = await SettingsBackup.settingsToClipboard(settings);
                    await Clipboard.setData(ClipboardData(text: json));
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Copied to clipboard'),
                          backgroundColor: PixelPalette.accentGreen,
                        ),
                      );
                    }
                  },
                  isSmall: true,
                  color: PixelPalette.grayMedium,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PixelButton(
                  label: 'RESET',
                  onTap: () => _showResetDialog(),
                  isSmall: true,
                  color: PixelPalette.accentRed,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: PixelPalette.grayDark,
        shape: const RoundedRectangleBorder(),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            border: Border.all(color: PixelPalette.accentRed, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'RESET SETTINGS',
                style: TextStyle(
                  color: PixelPalette.accentRed,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Are you sure you want to reset all settings to defaults?',
                style: TextStyle(color: PixelPalette.grayBright, fontSize: 12),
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
                    label: 'RESET',
                    onTap: () {
                      ref.read(settingsProvider.notifier).resetToDefaults();
                      Navigator.pop(context);
                    },
                    isSmall: true,
                    color: PixelPalette.accentRed,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEffectsGrid(WidgetRef ref, List plugins, String? activePluginId) {
    final appState = ref.read(appStateProvider);

    return Column(
      children: [
        PixelListItem(
          title: 'CLOCK ONLY',
          subtitle: 'Display time without effects',
          isSelected: activePluginId == null,
          onTap: () {
            appState.deactivatePlugin();
            widget.onBack();
          },
        ),
        const SizedBox(height: 8),
        ...plugins.map((plugin) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PixelListItem(
            title: plugin.name.toUpperCase(),
            isSelected: plugin.id == activePluginId,
            onTap: () {
              appState.activatePlugin(plugin.id);
              widget.onBack();
            },
          ),
        )),
      ],
    );
  }

  Widget _buildControlsInfo() {
    final controls = PlatformUtils.isDesktop
        ? [
            ('SPACE', 'Toggle effect'),
            ('ESC', 'Clock only mode'),
            ('S', 'Open/close settings'),
            ('ARROWS', 'Switch effects'),
          ]
        : [
            ('TAP', 'Next effect'),
            ('DOUBLE TAP', 'Clock only mode'),
            ('HOLD', 'Open settings'),
          ];

    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: controls.map((control) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: PixelPalette.grayDark,
                  border: Border.all(color: PixelPalette.amberDark, width: 1),
                ),
                child: Text(
                  control.$1,
                  style: const TextStyle(
                    color: PixelPalette.amberMedium,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Text(
                control.$2,
                style: const TextStyle(
                  color: PixelPalette.grayBright,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }
}

class _CatPosePreview extends StatelessWidget {
  final CatPose pose;
  final String label;

  const _CatPosePreview({required this.pose, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ColoredBox(
          color: PixelPalette.background,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: PixelCatView(pose: pose, pixelSize: 3),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            color: PixelPalette.grayMedium,
            fontSize: 10,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}

class _PixelSettingsSwitch extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _PixelSettingsSwitch({
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: PixelPalette.grayBright,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: PixelPalette.grayMedium,
                    fontSize: 10,
                  ),
                ),
            ],
          ),
        ),
        PixelSwitch(
          value: value,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _PixelSettingsDropdown extends StatelessWidget {
  final String title;
  final int value;
  final List<int> items;
  final String suffix;
  final ValueChanged<int> onChanged;

  const _PixelSettingsDropdown({
    required this.title,
    required this.value,
    required this.items,
    required this.suffix,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: PixelPalette.grayBright,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: PixelPalette.grayDark,
            border: Border.all(color: PixelPalette.amberDark, width: 2),
          ),
          child: DropdownButton<int>(
            value: value,
            dropdownColor: PixelPalette.grayDark,
            underline: const SizedBox(),
            icon: const Icon(Icons.arrow_drop_down, color: PixelPalette.amberMedium, size: 18),
            style: const TextStyle(color: PixelPalette.amberBright, fontSize: 12),
            items: items.map((item) => DropdownMenuItem(
              value: item,
              child: Text('$item $suffix'),
            )).toList(),
            onChanged: (v) => v != null ? onChanged(v) : null,
          ),
        ),
      ],
    );
  }
}
