import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/pixel/image_pixelizer.dart';
import 'package:pixel_things/core/pixel/pixel_ai_generator.dart';
import 'package:pixel_things/core/pixel/pixel_ai_types.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/platform/pixel_ai_config_store.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';

/// Finder keys for the AI generate screen.
abstract final class PixelAiGenerateKeys {
  static const baseUrl = Key('pixel-ai-base-url');
  static const apiKey = Key('pixel-ai-api-key');
  static const model = Key('pixel-ai-model');
  static const prompt = Key('pixel-ai-prompt');
  static const generate = Key('pixel-ai-generate');
  static const demo = Key('pixel-ai-demo');
  static const error = Key('pixel-ai-error');
  static const resultLabel = Key('pixel-ai-result-label');
  static const status = Key('pixel-ai-status');
  static const save = Key('pixel-ai-save');
  static const clearKey = Key('pixel-ai-clear-key');
}

enum _AiResultKind { model, demo }

/// Configure an OpenAI-compatible image endpoint and pixelize its result.
class PixelAiGenerateScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;

  static const notConfiguredStatus =
      'NOT CONFIGURED. Add your own base URL and API key. No key is built in.';
  static const configuredStatus = 'ENDPOINT SAVED ON THIS DEVICE';

  const PixelAiGenerateScreen({super.key, required this.onBack});

  @override
  ConsumerState<PixelAiGenerateScreen> createState() => _PixelAiGenerateScreenState();
}

class _PixelAiGenerateScreenState extends ConsumerState<PixelAiGenerateScreen> {
  final _baseUrl = TextEditingController();
  final _apiKey = TextEditingController();
  final _model = TextEditingController();
  final _prompt = TextEditingController();

  bool _loaded = false;
  bool _busy = false;
  bool _hasApiKey = false;
  String _savedBaseUrl = '';
  String? _error;
  String? _notice;
  PixelizeResult? _result;
  _AiResultKind? _resultKind;

  @override
  void initState() {
    super.initState();
    _apiKey.addListener(_onKeyEdited);
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _apiKey.removeListener(_onKeyEdited);
    _baseUrl.dispose();
    _apiKey.dispose();
    _model.dispose();
    _prompt.dispose();
    super.dispose();
  }

  void _onKeyEdited() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final endpoint = await ref.read(pixelAiConfigStoreProvider).load();
    if (!mounted) return;
    setState(() {
      if (_baseUrl.text.isEmpty) _baseUrl.text = endpoint.baseUrl;
      if (_model.text.isEmpty) _model.text = endpoint.model;
      _hasApiKey = endpoint.apiKey.trim().isNotEmpty;
      _savedBaseUrl = endpoint.baseUrl.trim();
      _loaded = true;
    });
  }

  Future<PixelAiEndpoint> _persistEndpoint() async {
    final store = ref.read(pixelAiConfigStoreProvider);
    final typedKey = _apiKey.text;
    await store.save(
      baseUrl: _baseUrl.text,
      model: _model.text,
      apiKey: typedKey.trim().isEmpty ? null : typedKey,
    );
    if (typedKey.trim().isNotEmpty) {
      _apiKey.clear();
    }
    final endpoint = await store.load();
    _hasApiKey = endpoint.apiKey.trim().isNotEmpty;
    _savedBaseUrl = endpoint.baseUrl.trim();
    _loaded = true;
    return endpoint;
  }

  Future<void> _saveEndpoint() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _persistEndpoint();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _notice = 'Endpoint saved on this device. The key stays out of backups and share codes.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not save the endpoint on this device. Nothing was sent.';
      });
    }
  }

  Future<void> _clearKey() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(pixelAiConfigStoreProvider).save(
            baseUrl: _baseUrl.text,
            model: _model.text,
            clearApiKey: true,
          );
      if (!mounted) return;
      _apiKey.clear();
      setState(() {
        _busy = false;
        _hasApiKey = false;
        _notice = 'API key cleared from this device.';
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not clear the saved API key.';
      });
    }
  }

  /// Sends the prompt to the configured model. Does not run the demo placeholder.
  Future<void> _generate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final endpoint = await _persistEndpoint();
      if (!mounted) return;
      final prompt = _prompt.text;
      final result = await ref.read(pixelAiGeneratorProvider).generate(
            endpoint: endpoint,
            prompt: prompt,
          );
      if (!mounted) return;
      ref.read(pixelArtLibraryProvider).add(
            SavedPixelArt(
              title: prompt.trim().toUpperCase(),
              source: 'model',
              width: result.width,
              height: result.height,
              pixels: List<Color>.from(result.pixels),
            ),
          );
      setState(() {
        _busy = false;
        _result = result;
        _resultKind = _AiResultKind.model;
      });
    } on PixelAiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
        _result = null;
        _resultKind = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            'Generation failed before a pixel image was saved. Retry when ready. The demo placeholder was not used.';
        _result = null;
        _resultKind = null;
      });
    }
  }

  void _runDemo() {
    if (_busy) return;
    final prompt = _prompt.text;
    final generated = ImagePixelizer.fromPrompt(prompt);
    final title = prompt.trim().isEmpty
        ? 'DEMO PLACEHOLDER'
        : 'DEMO: ${prompt.trim().toUpperCase()}';
    ref.read(pixelArtLibraryProvider).add(
          SavedPixelArt(
            title: title,
            source: 'local-stub',
            width: generated.width,
            height: generated.height,
            pixels: List<Color>.from(generated.pixels),
          ),
        );
    setState(() {
      _error = null;
      _notice = null;
      _result = generated;
      _resultKind = _AiResultKind.demo;
    });
  }

  @override
  Widget build(BuildContext context) {
    final configured = _loaded && _savedBaseUrl.isNotEmpty && _hasApiKey;
    final showClear = _hasApiKey || _apiKey.text.isNotEmpty;
    return Material(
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
                      const PixelSectionHeader(title: 'Endpoint'),
                      const SizedBox(height: 12),
                      _buildEndpoint(configured, showClear),
                      const SizedBox(height: 24),
                      const PixelSectionHeader(title: 'Prompt'),
                      const SizedBox(height: 12),
                      _buildPrompt(),
                      const SizedBox(height: 24),
                      const PixelSectionHeader(title: 'Result'),
                      const SizedBox(height: 12),
                      _buildResult(),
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
        const Row(
          children: [
            _HeaderMark(),
            SizedBox(width: 12),
            Text(
              'AI GENERATE',
              style: TextStyle(
                color: PixelPalette.accentGreen,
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
          color: PixelPalette.accentGreen,
        ),
      ],
    );
  }

  Widget _buildEndpoint(bool configured, bool showClear) {
    return PixelContainer(
      borderColor: PixelPalette.accentGreen,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _loaded
                ? (configured
                    ? PixelAiGenerateScreen.configuredStatus
                    : PixelAiGenerateScreen.notConfiguredStatus)
                : 'CHECKING SAVED ENDPOINT...',
            key: PixelAiGenerateKeys.status,
            style: TextStyle(
              color: configured ? PixelPalette.accentGreen : PixelPalette.amberBright,
              fontSize: 11,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'OpenAI-compatible image endpoint. The picture is fit onto the same 32x16 grid and 16-color palette as Upload Image. No official key is included.',
            style: TextStyle(color: PixelPalette.grayMedium, fontSize: 10, height: 1.4),
          ),
          const SizedBox(height: 12),
          _field(
            controller: _baseUrl,
            fieldKey: PixelAiGenerateKeys.baseUrl,
            label: 'BASE URL',
            hint: 'https://api.openai.com/v1',
          ),
          const SizedBox(height: 12),
          _field(
            controller: _apiKey,
            fieldKey: PixelAiGenerateKeys.apiKey,
            label: 'API KEY',
            hint: _hasApiKey ? 'Saved on this device. Enter a new key to replace it.' : 'Your key',
            obscure: true,
          ),
          const SizedBox(height: 4),
          const Text(
            'The key is stored only on this device. It is not written into settings backups or share codes.',
            style: TextStyle(color: PixelPalette.grayMedium, fontSize: 10, height: 1.4),
          ),
          const SizedBox(height: 12),
          _field(
            controller: _model,
            fieldKey: PixelAiGenerateKeys.model,
            label: 'MODEL',
            hint: pixelAiDefaultModel,
          ),
          const SizedBox(height: 4),
          const Text(
            'Blank uses $pixelAiDefaultModel. Image size sent to the endpoint is 1024x1024.',
            style: TextStyle(color: PixelPalette.grayMedium, fontSize: 10, height: 1.4),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              PixelButton(
                key: PixelAiGenerateKeys.save,
                label: 'SAVE ENDPOINT',
                onTap: _saveEndpoint,
                isEnabled: !_busy,
                isSmall: true,
                color: PixelPalette.accentGreen,
              ),
              if (showClear) ...[
                const SizedBox(width: 8),
                PixelButton(
                  key: PixelAiGenerateKeys.clearKey,
                  label: 'CLEAR KEY',
                  onTap: _clearKey,
                  isEnabled: !_busy,
                  isSmall: true,
                  color: PixelPalette.grayMedium,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrompt() {
    final generateLabel = _busy
        ? 'GENERATING...'
        : (_error == null ? 'GENERATE' : 'RETRY');
    return PixelContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field(
            controller: _prompt,
            fieldKey: PixelAiGenerateKeys.prompt,
            label: 'PROMPT',
            hint: 'Describe the picture',
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              key: PixelAiGenerateKeys.error,
              style: const TextStyle(color: PixelPalette.accentRed, fontSize: 12, height: 1.4),
            ),
          ],
          if (_notice != null) ...[
            const SizedBox(height: 12),
            Text(
              _notice!,
              style: const TextStyle(color: PixelPalette.grayBright, fontSize: 12, height: 1.4),
            ),
          ],
          const SizedBox(height: 16),
          PixelButton(
            key: PixelAiGenerateKeys.generate,
            label: generateLabel,
            onTap: _generate,
            isEnabled: !_busy,
            color: PixelPalette.accentGreen,
          ),
          const SizedBox(height: 12),
          const Text(
            'Demo only. This does not call a model and is not a generation result.',
            style: TextStyle(color: PixelPalette.grayMedium, fontSize: 10, height: 1.4),
          ),
          const SizedBox(height: 8),
          PixelButton(
            key: PixelAiGenerateKeys.demo,
            label: 'DEMO PLACEHOLDER',
            onTap: _runDemo,
            isEnabled: !_busy,
            isSmall: true,
            color: PixelPalette.amberMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final result = _result;
    final kind = _resultKind;
    if (result == null || kind == null) {
      return const PixelContainer(
        padding: EdgeInsets.all(16),
        child: Text(
          'No image yet.',
          style: TextStyle(color: PixelPalette.grayMedium, fontSize: 12),
        ),
      );
    }
    final isModel = kind == _AiResultKind.model;
    final label = isModel
        ? 'MODEL RESULT'
        : 'DEMO PLACEHOLDER - not a model result';
    final saved = isModel
        ? 'Saved to My Pixel Art as a model result.'
        : 'Saved to My Pixel Art as a demo placeholder, not a model result.';
    return PixelContainer(
      borderColor: isModel ? PixelPalette.accentGreen : PixelPalette.amberMedium,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            key: PixelAiGenerateKeys.resultLabel,
            style: TextStyle(
              color: isModel ? PixelPalette.accentGreen : PixelPalette.amberBright,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            saved,
            style: const TextStyle(color: PixelPalette.grayBright, fontSize: 11, height: 1.4),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 150,
            child: CustomPaint(
              painter: _AiPreviewPainter(result: result),
            ),
          ),
          const SizedBox(height: 12),
          for (final note in result.notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                note,
                style: const TextStyle(color: PixelPalette.grayMedium, fontSize: 10, height: 1.4),
              ),
            ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required Key fieldKey,
    required String label,
    required String hint,
    bool obscure = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: PixelPalette.grayBright,
            fontSize: 10,
            letterSpacing: 1,
          ),
        ),
        TextField(
          key: fieldKey,
          controller: controller,
          obscureText: obscure,
          enableSuggestions: !obscure,
          autocorrect: !obscure,
          autofillHints: obscure ? const <String>[] : null,
          style: const TextStyle(color: PixelPalette.grayBright, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: PixelPalette.grayMedium, fontSize: 12),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: PixelPalette.grayDim),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: PixelPalette.accentGreen),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeaderMark extends StatelessWidget {
  const _HeaderMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      color: PixelPalette.accentGreen,
      child: const Icon(Icons.auto_awesome, color: PixelPalette.background, size: 16),
    );
  }
}

class _AiPreviewPainter extends CustomPainter {
  final PixelizeResult result;

  _AiPreviewPainter({required this.result});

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
  bool shouldRepaint(covariant _AiPreviewPainter oldDelegate) {
    return oldDelegate.result != result;
  }
}
