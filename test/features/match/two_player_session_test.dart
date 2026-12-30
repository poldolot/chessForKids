import 'package:chess_for_kids/engine/engine.dart';
import 'package:chess_for_kids/features/match/two_player_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Move uci(String u) => Move.parseUci(u);
  TwoPlayerSession played(String ucis) {
    final s = TwoPlayerSession();
    for (final u in ucis.split(' ')) {
      s.play(uci(u));
    }
    return s;
  }

  const scholar = 'e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7';
  const promotion = 'a2a4 b7b5 a4b5 a7a6 b5a6 b8c6 a6a7 c6b8 a7b8q';

  test('plays, alternates sides and undoes one move at a time', () {
    final s = TwoPlayerSession();
    expect(s.canUndo, isFalse);
    s.undo(); // undo at the start does nothing
    expect(s.sideToMove, PieceColor.white);
    s.play(uci('e2e4'));
    expect(s.sideToMove, PieceColor.black);
    expect(s.allows(uci('e7e5')), isTrue);
    expect(s.allows(uci('d2d4')), isFalse);
    s.play(uci('e7e5'));
    expect(s.canUndo, isTrue);
    s.undo();
    expect(s.sideToMove, PieceColor.black);
    expect(s.position.pieceAt(Square.parse('e5')), isNull);
    expect(s.lastMove, uci('e2e4'));
  });

  test('scholar mate ends the game with white as winner', () {
    final s = played(scholar);
    expect(s.isOver, isTrue);
    expect(s.result.outcome, GameOutcome.checkmate);
    expect(s.result.winner, PieceColor.white);
    expect(s.canUndo, isFalse);
    expect(() => s.play(uci('e8f7')), throwsArgumentError);
  });

  test('check is reported while the game goes on', () {
    final s = played('e2e4 f7f6 d1h5');
    expect(s.isCheck, isTrue);
    expect(s.isOver, isFalse);
  });

  test('resignation names the other side as winner', () {
    final s = played('e2e4');
    s.resign(PieceColor.white);
    expect(s.result.outcome, GameOutcome.resignation);
    expect(s.result.winner, PieceColor.black);
    expect(s.isOver, isTrue);
    expect(s.canUndo, isFalse);
  });

  test('promotion is saved and restored', () {
    final s = played(promotion);
    expect(s.position.pieceAt(Square.parse('b8'))?.type, PieceType.queen);
    final back = TwoPlayerSession.fromJson(s.toJson());
    expect(back.position.fen, s.position.fen);
    expect(back.lastMove, s.lastMove);
    expect(back.sideToMove, PieceColor.black);
  });

  test('a resigned game round-trips', () {
    final s = played('e2e4 e7e5')..resign(PieceColor.black);
    final back = TwoPlayerSession.fromJson(s.toJson());
    expect(back.result.outcome, GameOutcome.resignation);
    expect(back.result.winner, PieceColor.white);
  });

  test('a save that goes on after the end is rejected', () {
    const mated = ['f2f3', 'e7e5', 'g2g4', 'd8h4'];
    expect(
      () => TwoPlayerSession.fromJson({
        'moves': [...mated, 'a2a3'],
      }),
      throwsFormatException,
    );
    expect(
      () => TwoPlayerSession.fromJson({'moves': mated, 'resigned': 'white'}),
      throwsFormatException,
    );
    expect(TwoPlayerSession.fromJson({'moves': mated}).isOver, isTrue);
  });

  test('bad json throws FormatException', () {
    expect(
      () => TwoPlayerSession.fromJson({
        'moves': ['zz'],
      }),
      throwsFormatException,
    );
    expect(
      () => TwoPlayerSession.fromJson({'moves': 'e2e4'}),
      throwsFormatException,
    );
    expect(
      () => TwoPlayerSession.fromJson({
        'moves': ['e2e4', 'e2e4'],
      }),
      throwsFormatException,
    );
  });
}
