import 'dart:convert';

import 'package:chess_for_kids/data/models.dart';
import 'package:chess_for_kids/features/board/board_view.dart';
import 'package:chess_for_kids/features/board/piece_image.dart';
import 'package:chess_for_kids/features/match/two_player_screen.dart';
import 'package:chess_for_kids/features/match/widgets/turn_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

void main() {
  late TestApp app;

  setUp(() async {
    app = await TestApp.create();
    await app.state.createProfile(
      name: 'Zosia',
      theme: TeacherTheme.robots,
      avatarIndex: 1,
    );
  });

  Finder sq(String name) => find.byKey(Key('sq-$name'));
  Finder pieceOn(String name) =>
      find.descendant(of: sq(name), matching: find.byType(PieceImage));

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(app.wrap(const TwoPlayerScreen()));
    await tester.pump();
    await tester.pump();
  }

  Future<void> tapMove(WidgetTester tester, String from, String to) async {
    await tester.tap(sq(from));
    await tester.pump();
    await tester.tap(sq(to));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
  }

  Future<void> playAll(WidgetTester tester, String ucis) async {
    for (final u in ucis.split(' ')) {
      await tapMove(tester, u.substring(0, 2), u.substring(2, 4));
    }
  }

  TurnStrip strip(WidgetTester tester, String side) => tester.widget<TurnStrip>(
    find.ancestor(
      of: find.byKey(Key('turn-strip-$side')),
      matching: find.byType(TurnStrip),
    ),
  );

  testWidgets('strips swap after a move and black pieces are rotated', (
    tester,
  ) async {
    await pumpScreen(tester);
    expect(strip(tester, 'white').active, isTrue);
    expect(strip(tester, 'black').active, isFalse);
    expect(strip(tester, 'black').flipped, isTrue);
    expect(find.byKey(const Key('rotated-e8')), findsOneWidget);
    expect(find.byKey(const Key('rotated-e1')), findsNothing);
    await tapMove(tester, 'e2', 'e4');
    expect(pieceOn('e4'), findsOneWidget);
    expect(strip(tester, 'white').active, isFalse);
    expect(strip(tester, 'black').active, isTrue);
    expect(app.speaker.spoken, isEmpty, reason: 'plain moves are silent');
    await tester.pumpAndSettle();
  });

  testWidgets('check speaks and marks the strip', (tester) async {
    await pumpScreen(tester);
    await playAll(tester, 'e2e4 f7f6 d1h5');
    expect(app.speaker.spoken.last.$1, 'match.check');
    expect(strip(tester, 'black').inCheck, isTrue);
    expect(find.byKey(const Key('turn-check-black')), findsOneWidget);
    expect(find.byKey(const Key('two-result')), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('mate speaks the result, not check, and ends the board', (
    tester,
  ) async {
    await pumpScreen(tester);
    await playAll(tester, 'e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7');
    expect(app.speaker.spoken.last.$1, 'match.two.whiteWins');
    expect(app.speaker.spoken.where((s) => s.$1 == 'match.check'), isEmpty);
    expect(find.byKey(const Key('two-result')), findsOneWidget);
    // The controls give way to Back and Again: no undo after a result.
    expect(find.byKey(const Key('two-undo')), findsNothing);
    expect(find.byKey(const Key('two-again')), findsOneWidget);
    expect(app.state.currentProfile!.savedTwoPlayerJson, isNull);
    await tester.pumpAndSettle();
  });

  testWidgets('undo takes back one move', (tester) async {
    await pumpScreen(tester);
    await tapMove(tester, 'e2', 'e4');
    await tester.tap(find.byKey(const Key('two-undo')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(pieceOn('e2'), findsOneWidget);
    expect(pieceOn('e4'), findsNothing);
    expect(strip(tester, 'white').active, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('every move is saved', (tester) async {
    await pumpScreen(tester);
    await tapMove(tester, 'e2', 'e4');
    expect(app.state.currentProfile!.savedTwoPlayerJson, contains('e2e4'));
    await tapMove(tester, 'e7', 'e5');
    expect(app.state.currentProfile!.savedTwoPlayerJson, contains('e7e5'));
    await tester.pumpAndSettle();
  });

  testWidgets('resign asks who gives up', (tester) async {
    await pumpScreen(tester);
    await tapMove(tester, 'e2', 'e4');
    await tester.tap(find.byKey(const Key('two-resign')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('resign-black')));
    await tester.pumpAndSettle();
    expect(app.speaker.spoken.last.$1, 'match.two.blackResigned');
    expect(find.byKey(const Key('two-result')), findsOneWidget);
    expect(app.state.currentProfile!.savedTwoPlayerJson, isNull);
  });

  testWidgets('resumes the saved game', (tester) async {
    await app.state.saveTwoPlayer(
      jsonEncode({
        'moves': ['e2e4'],
      }),
    );
    await pumpScreen(tester);
    // The last move slides into place first.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(pieceOn('e4'), findsOneWidget);
    expect(strip(tester, 'black').active, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('a corrupt saved game starts fresh', (tester) async {
    await app.state.saveTwoPlayer('garbage');
    await pumpScreen(tester);
    expect(pieceOn('e2'), findsOneWidget);
    expect(strip(tester, 'white').active, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('again starts a new board after a result', (tester) async {
    await pumpScreen(tester);
    await playAll(tester, 'e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7');
    await tester.tap(find.byKey(const Key('two-again')));
    await tester.pump();
    expect(find.byKey(const Key('two-result')), findsNothing);
    expect(pieceOn('e2'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('each strip sits at its own edge of the board with a margin', (
    tester,
  ) async {
    await pumpScreen(tester);
    final board = tester.getRect(find.byType(BoardView));
    final white = tester.getRect(find.byKey(const Key('turn-strip-white')));
    final black = tester.getRect(find.byKey(const Key('turn-strip-black')));
    expect(white.top, greaterThanOrEqualTo(board.bottom));
    expect(black.bottom, lessThanOrEqualTo(board.top));
    expect(white.left, 16);
    expect(black.left, 16);
    await tester.pumpAndSettle();
  });

  testWidgets('after the result both strips carry the result line', (
    tester,
  ) async {
    await pumpScreen(tester);
    await playAll(tester, 'e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7');
    for (final side in ['white', 'black']) {
      expect(
        find.descendant(
          of: find.byKey(Key('turn-strip-$side')),
          matching: find.text('Mat! Wygrały białe!'),
        ),
        findsOneWidget,
        reason: side,
      );
    }
    await tester.pumpAndSettle();
  });
}
