# Pixel Things

A cross-platform pixel clock and screensaver application built with Flutter.

## Features

- **Pixel Clock Display**: Retro-style LED matrix clock with circular pixels
- **8 Animation Effects**: Fire, Matrix, Rainbow, Game of Life, Worm, Plasma, Starfield, Snow
- **6 Color Themes**: Matrix Green, Cyber Blue, Sunset Orange, Neon Pink, Pure White, Retro Amber
- **Screensaver Mode**: Desktop idle detection with auto-activation
- **Date Display**: Alternating time/date display modes
- **Persistent Settings**: All preferences saved locally

## Platforms

| Platform | Status |
|----------|--------|
| Android | ✅ |
| iOS | ✅ |
| macOS | ✅ |
| Windows | ✅ |
| Linux | ✅ |

## Getting Started

```bash
# Install dependencies
flutter pub get

# Run on connected device
flutter run

# Build for specific platform
flutter build apk      # Android
flutter build ios      # iOS
flutter build macos    # macOS
flutter build windows  # Windows
flutter build linux    # Linux
```

## Project Structure

```
lib/
├── main.dart                    # Entry point
├── app.dart                     # App configuration
├── core/
│   ├── models/                  # Data models
│   ├── fonts/                   # Pixel fonts (5x7, 8x12)
│   └── utils/                   # Color & date utilities
├── plugins/                     # Animation effect plugins
├── widgets/                     # Pixel canvas renderer
├── screens/                     # Main & settings screens
├── providers/                   # State management (Riverpod)
└── platform/                    # Platform-specific code
    ├── desktop/                 # Window, tray, screensaver
    └── mobile/                  # Keep screen on
```

## Controls

### Desktop
- `Space` - Toggle effect
- `Esc` - Clock only mode
- `S` - Open settings
- `Arrow keys` - Switch effects

### Mobile
- Single tap - Next effect
- Double tap - Clock only mode
- Long press - Open settings

## Community catalog

The pixel studio can still copy and adopt a `PX1` share code. It can also browse a catalog of other people's pixel art and adopt a piece into My Pixel Art. The catalog Worker is a separate Cloudflare project in `cloudflare/community/` (D1, not shared with other Workers). Sample works are bundled in the app so browsing works before that Worker is deployed. No production URL is configured. See `cloudflare/community/README.md` for tests and `wrangler deploy`.

## Co-create

Pixel Art Studio keeps Hand Draw and Community as their own entries. Co-create is a separate live room: two or more people draw on one 32×16 grid with the same 16-color palette. The invite is a room code. Each cell keeps the last write the room accepts. This phase has no accounts or roles.

The Worker and Durable Object are in `cloudflare/cocreate/`, with their own Wrangler config. Deploy steps are in that folder's README. The app does not include a live Worker URL. Pass one at run time, or type it on the Co-create screen. A path on that base is kept, so room requests are added after it:

```bash
flutter run --dart-define=COCREATE_BASE_URL=http://127.0.0.1:8787
```

## License

MIT
