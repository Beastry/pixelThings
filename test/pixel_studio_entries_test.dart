import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/screens/pixel_art_studio.dart';

void main() {
  testWidgets('co-create stays separate from hand draw and community', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: PixelArtStudio(onBack: () {})),
      ),
    );

    expect(find.text('HAND DRAW'), findsOneWidget);
    expect(find.text('UPLOAD IMAGE'), findsOneWidget);
    expect(find.text('COMMUNITY'), findsOneWidget);
    expect(find.text('CO-CREATE'), findsOneWidget);
    expect(find.text('Draw pixel art directly on the grid'), findsOneWidget);
    expect(find.text('Browse the catalog or trade a PX1 code'), findsOneWidget);
    expect(find.text('Live room on one shared grid'), findsOneWidget);

    await tester.tap(find.text('HAND DRAW'));
    await tester.pumpAndSettle();
    expect(find.text('PIXEL EDITOR'), findsOneWidget);
    expect(find.text('CREATE ROOM'), findsNothing);

    await tester.tap(find.text('BACK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('CO-CREATE'));
    await tester.pumpAndSettle();
    expect(find.text('CREATE ROOM'), findsOneWidget);
    expect(find.text('JOIN'), findsOneWidget);
    expect(find.textContaining('solo hand draw'), findsOneWidget);
    expect(find.textContaining('community share'), findsOneWidget);
    expect(find.textContaining('last write'), findsOneWidget);
    expect(find.text('PIXEL EDITOR'), findsNothing);
    expect(find.text('HAND DRAW'), findsNothing);

    await tester.tap(find.text('CREATE ROOM'));
    await tester.pump();
    expect(find.textContaining('does not ship a live URL'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).first,
      'http://127.0.0.1:8787',
    );
    await tester.enterText(find.byType(TextField).last, 'NOPE');
    await tester.tap(find.text('JOIN'));
    await tester.pump();
    expect(
      find.textContaining('Room code must be 6 characters'),
      findsOneWidget,
    );

    await tester.tap(find.text('BACK'));
    await tester.pumpAndSettle();
    expect(find.text('HAND DRAW'), findsOneWidget);
    expect(find.text('COMMUNITY'), findsOneWidget);
    expect(find.text('CO-CREATE'), findsOneWidget);
  });
}
