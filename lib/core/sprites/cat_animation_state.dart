import 'package:pixel_things/core/sprites/pixel_cat.dart';

enum CatAnimationMode {
  none,
  loading,
  idle,
  decoration,
}

/// Picks the pixel-cat mode. Loading keeps the mode until it finishes so
/// keep-screen-on idle does not replace it mid-walk.
CatAnimationMode resolveCatMode({
  required CatAnimationMode current,
  required bool showDecoration,
  required bool showLoading,
  required bool showIdle,
  required bool screenKeptOn,
}) {
  if (current == CatAnimationMode.loading && showLoading) {
    return CatAnimationMode.loading;
  }
  if (screenKeptOn && showIdle) return CatAnimationMode.idle;
  if (showDecoration) return CatAnimationMode.decoration;
  return CatAnimationMode.none;
}

class CatAnimationState {
  CatAnimationMode mode = CatAnimationMode.none;
  CatPose currentPose = CatPose.standing;
  int positionX = 0;
  int idlePhase = 0;
  bool loadingComplete = false;

  int _frameTimer = 0;
  bool _stretching = false;
  int _stretchSteps = 0;

  static const int frameMs = 280;
  static const int stretchMs = 420;
  static const int idlePhaseMs = 1600;

  /// Sprite-pixel distance the loading walk covers before the stretch.
  static const int travelSpritePixels = 16;

  void startLoading() {
    mode = CatAnimationMode.loading;
    _frameTimer = 0;
    positionX = 0;
    idlePhase = 0;
    loadingComplete = false;
    _stretching = false;
    _stretchSteps = 0;
    currentPose = CatPose.standing;
  }

  void startIdle() {
    mode = CatAnimationMode.idle;
    _frameTimer = 0;
    idlePhase = 0;
    loadingComplete = false;
    currentPose = CatPose.sleeping;
  }

  void setDecoration() {
    mode = CatAnimationMode.decoration;
    idlePhase = 0;
    loadingComplete = false;
    currentPose = CatPose.sitting;
  }

  void stop() {
    mode = CatAnimationMode.none;
    idlePhase = 0;
    loadingComplete = false;
  }

  void update(int deltaTime) {
    if (deltaTime < 0) return;

    switch (mode) {
      case CatAnimationMode.loading:
        _updateLoading(deltaTime);
        break;
      case CatAnimationMode.idle:
        _updateIdle(deltaTime);
        break;
      case CatAnimationMode.decoration:
      case CatAnimationMode.none:
        break;
    }
  }

  void _updateLoading(int deltaTime) {
    _frameTimer += deltaTime;
    var guard = 0;
    while (mode == CatAnimationMode.loading && guard < 8) {
      guard++;
      if (!_stretching) {
        if (_frameTimer < frameMs) return;
        _frameTimer -= frameMs;
        positionX += 2;
        currentPose = currentPose == CatPose.walking1
            ? CatPose.walking2
            : CatPose.walking1;
        if (positionX >= travelSpritePixels) {
          positionX = travelSpritePixels;
          _stretching = true;
          currentPose = CatPose.standing;
        }
        continue;
      }

      if (_frameTimer < stretchMs) return;
      _frameTimer -= stretchMs;
      _stretchSteps++;
      currentPose =
          _stretchSteps.isOdd ? CatPose.stretching : CatPose.standing;
      if (_stretchSteps >= 4) {
        loadingComplete = true;
        mode = CatAnimationMode.none;
        return;
      }
    }
  }

  void _updateIdle(int deltaTime) {
    _frameTimer += deltaTime;
    if (_frameTimer < idlePhaseMs) return;
    _frameTimer -= idlePhaseMs;
    idlePhase = (idlePhase + 1) % 3;
    currentPose = CatPose.sleeping;
  }
}
