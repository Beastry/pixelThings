import 'package:flutter/material.dart';
import 'package:pixel_things/core/cocreate/cocreate_client.dart';
import 'package:pixel_things/core/cocreate/cocreate_protocol.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/screens/pixel_editor_screen.dart';
import 'package:pixel_things/widgets/pixel_ui_components.dart';

/// Live room entry. Hand draw and community share stay on the studio screen.
class PixelCocreateScreen extends StatefulWidget {
  final VoidCallback onBack;

  /// Optional origin from `--dart-define=COCREATE_BASE_URL=...`.
  /// Empty until someone points the app at wrangler dev or a deploy.
  static const configuredBaseUrl = String.fromEnvironment('COCREATE_BASE_URL');

  const PixelCocreateScreen({super.key, required this.onBack});

  @override
  State<PixelCocreateScreen> createState() => _PixelCocreateScreenState();
}

class _PixelCocreateScreenState extends State<PixelCocreateScreen> {
  late final TextEditingController _baseController;
  late final TextEditingController _roomController;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _baseController = TextEditingController(
      text: PixelCocreateScreen.configuredBaseUrl,
    );
    _roomController = TextEditingController();
  }

  @override
  void dispose() {
    _baseController.dispose();
    _roomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PixelPalette.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PixelSectionHeader(title: 'Live room'),
                      const SizedBox(height: 12),
                      _buildExplanation(),
                      const SizedBox(height: 16),
                      _buildOriginField(),
                      const SizedBox(height: 12),
                      PixelButton(
                        label: _busy ? 'WORKING' : 'CREATE ROOM',
                        onTap: _createRoom,
                        isEnabled: !_busy,
                        color: PixelPalette.amberMedium,
                      ),
                      const SizedBox(height: 16),
                      _buildJoinField(),
                      const SizedBox(height: 12),
                      PixelButton(
                        label: _busy ? 'WORKING' : 'JOIN',
                        onTap: _joinRoom,
                        isEnabled: !_busy,
                        color: PixelPalette.amberBright,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: PixelPalette.accentRed,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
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
            Icon(Icons.groups, color: PixelPalette.amberMedium, size: 22),
            SizedBox(width: 8),
            Text(
              'CO-CREATE',
              style: TextStyle(
                color: PixelPalette.amberMedium,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        PixelButton(label: 'BACK', onTap: widget.onBack, isSmall: true),
      ],
    );
  }

  Widget _buildExplanation() {
    return const PixelContainer(
      padding: EdgeInsets.all(16),
      child: Text(
        'Two or more people draw at the same time on one 32x16 grid with the same 16 colors as hand draw. This room is separate from solo hand draw and from community share codes.\n\n'
        'Enter the Worker base URL from wrangler dev, or the workers.dev URL printed by wrangler deploy. A path on that URL is kept. No live URL is built into the app.\n\n'
        'Share the room code. Anyone with the code can draw. The same cell keeps the last write the room accepts. Other cells stay. There are no accounts or roles. If the connection drops, join the same code again.',
        style: TextStyle(
          color: PixelPalette.grayBright,
          fontSize: 12,
          height: 1.45,
        ),
      ),
    );
  }

  Widget _buildOriginField() {
    return TextField(
      controller: _baseController,
      style: const TextStyle(color: PixelPalette.grayBright, fontSize: 13),
      decoration: const InputDecoration(
        hintText: 'WORKER ORIGIN  e.g. http://127.0.0.1:8787',
        hintStyle: TextStyle(color: PixelPalette.grayMedium, fontSize: 12),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: PixelPalette.grayDim),
        ),
      ),
    );
  }

  Widget _buildJoinField() {
    return TextField(
      controller: _roomController,
      textCapitalization: TextCapitalization.characters,
      maxLength: 6,
      style: const TextStyle(
        color: PixelPalette.amberBright,
        fontSize: 18,
        letterSpacing: 2,
      ),
      decoration: const InputDecoration(
        hintText: 'ROOM CODE',
        counterText: '',
        hintStyle: TextStyle(color: PixelPalette.grayMedium, fontSize: 12),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: PixelPalette.grayDim),
        ),
      ),
    );
  }

  Uri? _requireBase() {
    final base = parseCocreateBase(_baseController.text);
    if (base == null) {
      setState(() {
        _error =
            'Enter the co-create Worker origin, for example http://127.0.0.1:8787 from wrangler dev. This app does not ship a live URL.';
      });
      return null;
    }
    return base;
  }

  Future<void> _createRoom() async {
    final base = _requireBase();
    if (base == null || _busy) return;
    await _open(() => CocreateConnection.openNew(base));
  }

  Future<void> _joinRoom() async {
    final base = _requireBase();
    if (base == null || _busy) return;
    final roomId = normalizeRoomId(_roomController.text);
    if (!isRoomId(roomId)) {
      setState(() {
        _error =
            'Room code must be 6 characters from A-Z and 2-9, without I, O, 0, or 1.';
      });
      return;
    }
    await _open(() => CocreateConnection.join(base, roomId));
  }

  Future<void> _open(Future<CocreateConnection> Function() connect) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    CocreateConnection? connection;
    try {
      final opened = await connect();
      connection = opened;
      if (!mounted) return;
      final session = opened.session;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PixelEditorScreen(
            onBack: () => Navigator.pop(context),
            canvasWidth: CocreateBoard.width,
            canvasHeight: CocreateBoard.height,
            initialPixels: List<Color>.from(session.board.toColors()),
            sourceLabel: cocreateSource,
            cocreate: session,
            onCocreateStroke: opened.sendStroke,
          ),
        ),
      );
    } on CocreateException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not open the co-create room: $error');
    } finally {
      await connection?.close();
      if (mounted) setState(() => _busy = false);
    }
  }
}
