import 'package:chess_for_kids/app/theme/palettes.dart';
import 'package:chess_for_kids/engine/engine.dart';
import 'package:chess_for_kids/features/match/widgets/turn_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

void main() {
  late TestApp app;
  setUp(() async => app = await TestApp.create());

  testWidgets('the flipped strip is rotated and the active one highlighted', (
    tester,
  ) async {
    await tester.pumpWidget(
      app.wrap(
        const Scaffold(
          body: Column(
            children: [
              TurnStrip(
                side: PieceColor.black,
                active: false,
                inCheck: false,
                flipped: true,
              ),
              TurnStrip(
                side: PieceColor.white,
                active: true,
                inCheck: true,
                flipped: false,
              ),
            ],
          ),
        ),
      ),
    );
    RotatedBox box(String side) => tester.widget<RotatedBox>(
      find.descendant(
        of: find.byKey(Key('turn-strip-$side')),
        matching: find.byType(RotatedBox),
      ),
    );
    expect(box('black').quarterTurns, 2);
    expect(box('white').quarterTurns, 0);
    expect(find.text('Ruch czarnych'), findsOneWidget);
    expect(find.text('Ruch białych'), findsOneWidget);
    expect(find.byKey(const Key('turn-check-white')), findsOneWidget);
    final checked = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byKey(const Key('turn-strip-white')),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final border = (checked.decoration! as BoxDecoration).border! as Border;
    expect(
      border.top.color,
      boardPaletteById('classic').check,
      reason: 'the check frame is the board\'s red check colour',
    );
    expect(find.byKey(const Key('turn-check-black')), findsNothing);
    final strip = tester.widget<TurnStrip>(
      find.ancestor(
        of: find.byKey(const Key('turn-strip-white')),
        matching: find.byType(TurnStrip),
      ),
    );
    expect(strip.active, isTrue);
  });
}
