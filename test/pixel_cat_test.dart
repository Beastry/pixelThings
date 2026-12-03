import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/core/models/pixel_matrix.dart';
import 'package:pixel_things/core/sprites/cat_animation_state.dart';
import 'package:pixel_things/core/sprites/pixel_cat.dart';

void main() {
  test('standing, sitting, and sleeping sprites share one grid', () {
    for (final pose in [CatPose.standing, CatPose.sitting, CatPose.sleeping]) {
      final rows = PixelCat.spriteRows(pose);
      expect(rows.length, PixelCat.spriteHeight);
      expect(rows.every((row) => row.length == PixelCat.spriteWidth), isTrue);
      expect(
        rows.expand((row) => row).any((value) => value == 2),
        isTrue,
        reason: '$pose should include a body pixel',
      );
    }

    expect(
      PixelCat.spriteRows(CatPose.standing)
          .expand((row) => row)
          .contains(3),
      isTrue,
    );
    expect(
      PixelCat.spriteRows(CatPose.sitting).expand((row) => row).contains(3),
      isTrue,
    );
  });

  test('drawing a sprite leaves empty cells untouched', () {
    final matrix = PixelMatrix(width: 20, height: 12);
    const kept = Color(0xFF112233);
    matrix.setPixel(0, 0, kept);
    PixelCat.drawOnMatrix(matrix, CatPose.standing, 0, 0);
    final standing = PixelCat.spriteRows(CatPose.standing);
    if (standing[0][0] == 0) {
      expect(matrix.getPixel(0, 0), kept);
    }
  });

  test('loading walk finishes and does not stay on screen', () {
    final cat = CatAnimationState()..startLoading();
    var steps = 0;
    while (cat.mode == CatAnimationMode.loading && steps < 100) {
      cat.update(CatAnimationState.frameMs);
      steps++;
    }
    expect(cat.loadingComplete, isTrue);
    expect(cat.mode, CatAnimationMode.none);
    expect(steps, lessThan(40));
  });

  test('idle pose changes slowly and stays asleep', () {
    final cat = CatAnimationState()..startIdle();
    expect(cat.currentPose, CatPose.sleeping);
    expect(cat.idlePhase, 0);
    cat.update(CatAnimationState.idlePhaseMs);
    expect(cat.currentPose, CatPose.sleeping);
    expect(cat.idlePhase, 1);
  });

  test('keep-on does not replace an in-progress loading animation', () {
    expect(
      resolveCatMode(
        current: CatAnimationMode.loading,
        showDecoration: true,
        showLoading: true,
        showIdle: true,
        screenKeptOn: true,
      ),
      CatAnimationMode.loading,
    );
  });

  test('turning features off falls back from idle to decoration to hidden', () {
    expect(
      resolveCatMode(
        current: CatAnimationMode.loading,
        showDecoration: true,
        showLoading: false,
        showIdle: true,
        screenKeptOn: true,
      ),
      CatAnimationMode.idle,
    );
    expect(
      resolveCatMode(
        current: CatAnimationMode.idle,
        showDecoration: true,
        showLoading: false,
        showIdle: false,
        screenKeptOn: true,
      ),
      CatAnimationMode.decoration,
    );
    expect(
      resolveCatMode(
        current: CatAnimationMode.decoration,
        showDecoration: false,
        showLoading: false,
        showIdle: false,
        screenKeptOn: false,
      ),
      CatAnimationMode.none,
    );
  });
}
