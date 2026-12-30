import 'package:flutter/foundation.dart';

import '../../engine/engine.dart';

/// Two children at one phone: the moves of both sides, undo one move at a
/// time, resignation by either side, the result and the saved form. No
/// computer, no hints, no stars.
final class TwoPlayerSession extends ChangeNotifier {
  TwoPlayerSession();

  /// Restores a game saved with [toJson]. Throws [FormatException] when
  /// the data is not a replayable game.
  factory TwoPlayerSession.fromJson(Map<String, dynamic> json) {
    final moves = json['moves'];
    if (moves is! List) {
      throw const FormatException('moves must be a list');
    }
    final session = TwoPlayerSession();
    for (final raw in moves) {
      if (raw is! String) {
        throw FormatException('move must be a string', raw);
      }
      final move = Move.parseUci(raw);
      if (session.isOver) {
        throw FormatException('move after the end of the game', raw);
      }
      try {
        session._game.play(move);
      } on ArgumentError {
        throw FormatException('illegal move in saved game', raw);
      }
    }
    final resigned = json['resigned'];
    if (resigned != null && session.isOver) {
      throw const FormatException('resignation after the end of the game');
    }
    switch (resigned) {
      case null:
        break;
      case 'white':
        session._game.resign(PieceColor.white);
      case 'black':
        session._game.resign(PieceColor.black);
      case final other:
        throw FormatException('unknown resigned side', other);
    }
    return session;
  }

  final Game _game = Game();

  Map<String, dynamic> toJson() => {
    'moves': [for (final m in _game.moves) m.uci],
    if (result.outcome == GameOutcome.resignation)
      'resigned': result.winner!.opposite.name,
  };

  Position get position => _game.position;
  Move? get lastMove => _game.moves.isEmpty ? null : _game.moves.last;
  GameResult get result => _game.result;
  bool get isCheck => _game.isCheck;
  PieceColor get sideToMove => position.sideToMove;
  bool get isOver => result.isOver;

  /// One move can be taken back at a time, until the game is over.
  bool get canUndo => _game.moves.isNotEmpty && !isOver;

  /// Only the side to move may pick up its pieces.
  bool allows(Move move) => position.pieceAt(move.from)?.color == sideToMove;

  /// Plays [move]. Throws [ArgumentError] when the game is over or the
  /// move is illegal.
  void play(Move move) {
    if (isOver) {
      throw ArgumentError.value(move, 'move', 'The game is over');
    }
    _game.play(move);
    notifyListeners();
  }

  void undo() {
    if (!canUndo) {
      return;
    }
    _game.undo();
    notifyListeners();
  }

  void resign(PieceColor side) {
    if (isOver) {
      return;
    }
    _game.resign(side);
    notifyListeners();
  }
}
