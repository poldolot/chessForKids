import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../core/speaker.dart';
import '../../engine/engine.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/game_layout.dart';
import '../board/interactive_board.dart';
import 'match_strings.dart';
import 'two_player_session.dart';
import 'widgets/resign_side_dialog.dart';
import 'widgets/turn_strip.dart';

/// Two children at one phone. White sits at the bottom; the black pieces
/// and the top strip are turned round for the child on the far side. The
/// teacher only speaks at check and at the end; the board is saved after
/// every change so an unfinished game can be picked up later.
class TwoPlayerScreen extends StatefulWidget {
  const TwoPlayerScreen({super.key, this.session});

  /// A session to play instead of the saved or a fresh one (tests).
  final TwoPlayerSession? session;

  @override
  State<TwoPlayerScreen> createState() => _TwoPlayerScreenState();
}

class _TwoPlayerScreenState extends State<TwoPlayerScreen> {
  static const double _gap = 10;

  late TwoPlayerSession _session;

  /// The result card was tapped away; the strips still show the result.
  bool _cardClosed = false;

  @override
  void initState() {
    super.initState();
    _session = widget.session ?? _restored() ?? TwoPlayerSession();
    _session.addListener(_onSession);
  }

  @override
  void dispose() {
    _session.removeListener(_onSession);
    _session.dispose();
    super.dispose();
  }

  /// The saved game of the profile, or `null` when there is none or it
  /// cannot be read (then a fresh board is the safe answer).
  TwoPlayerSession? _restored() {
    final state = context.read<AppState>();
    final json = state.currentProfile?.savedTwoPlayerJson;
    if (json == null) {
      return null;
    }
    TwoPlayerSession? session;
    try {
      final decoded = jsonDecode(json);
      if (decoded is Map<String, dynamic>) {
        session = TwoPlayerSession.fromJson(decoded);
      }
    } on FormatException {
      session = null;
    }
    if (session == null || session.isOver) {
      // Unreadable or already finished: forget it, after the first frame
      // so AppState does not notify while this screen is still building.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(state.saveTwoPlayer(null));
        }
      });
      return null;
    }
    return session;
  }

  void _onSession() {
    if (mounted) {
      setState(() {});
    }
  }

  void _say(String key) {
    final l10n = AppLocalizations.of(context);
    context.read<Speaker>().say(matchLine(l10n, key), key: key);
  }

  /// Saves the board and lets the teacher react: the result line when the
  /// game is over, "check" when a king is attacked, silence otherwise.
  void _afterChange({bool announceCheck = true}) {
    final state = context.read<AppState>();
    if (_session.isOver) {
      unawaited(state.saveTwoPlayer(null));
      _say(_resultKey);
      return;
    }
    unawaited(state.saveTwoPlayer(jsonEncode(_session.toJson())));
    if (announceCheck && _session.isCheck) {
      _say('match.check');
    }
  }

  String get _resultKey {
    final result = _session.result;
    return switch (result.outcome) {
      GameOutcome.checkmate =>
        result.winner == PieceColor.white
            ? 'match.two.whiteWins'
            : 'match.two.blackWins',
      GameOutcome.resignation =>
        result.winner == PieceColor.black
            ? 'match.two.whiteResigned'
            : 'match.two.blackResigned',
      GameOutcome.stalemate => 'match.stalemate',
      _ => 'match.draw',
    };
  }

  void _onMove(Move move) {
    _session.play(move);
    _afterChange();
  }

  void _undo() {
    _session.undo();
    _afterChange(announceCheck: false);
  }

  Future<void> _resign() async {
    final side = await showResignSideDialog(context);
    if (side == null || !mounted) {
      return;
    }
    _session.resign(side);
    _afterChange();
  }

  void _again() {
    _session.removeListener(_onSession);
    _session.dispose();
    setState(() {
      _session = TwoPlayerSession();
      _session.addListener(_onSession);
      _cardClosed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppTheme.of(context).ui;
    final session = _session;
    final over = session.isOver;
    final toMove = session.sideToMove;
    // Once the game is over both strips carry the result, so the child on
    // either side reads it even after the card has been tapped away.
    final resultText = over ? matchLine(l10n, _resultKey) : null;
    TurnStrip strip(PieceColor side) => TurnStrip(
      side: side,
      active: !over && toMove == side,
      inCheck: !over && session.isCheck && toMove == side,
      flipped: side == PieceColor.black,
      label: resultText,
    );
    final board = InteractiveBoard(
      position: session.position,
      onMove: _onMove,
      movableColor: toMove,
      moveFilter: session.allows,
      lastMove: session.lastMove,
      enabled: !over,
      rotatedPieces: PieceColor.black,
    );
    final card = over && !_cardClosed
        ? GestureDetector(
            key: const Key('overlay-card'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _cardClosed = true),
            child: _ResultCard(
              key: const Key('two-result'),
              text: matchLine(l10n, _resultKey),
              icon: session.result.isDraw
                  ? Icons.handshake_rounded
                  : Icons.emoji_events_rounded,
            ),
          )
        : null;
    // Each child gets a strip at their own edge; the board sits centred
    // between them so neither side feels like the far end of the table.
    return Scaffold(
      appBar: AppBar(
        title: Text(matchLine(l10n, 'match.two.title')),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              strip(PieceColor.black),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final side = max(
                      0.0,
                      min(
                        constraints.maxWidth,
                        constraints.maxHeight - 2 * _gap,
                      ),
                    );
                    return Center(
                      child: SizedBox(
                        width: side,
                        height: side,
                        child: Stack(
                          children: [
                            board,
                            if (card != null)
                              Positioned.fill(child: Center(child: card)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              strip(PieceColor.white),
              const SizedBox(height: _gap),
              SizedBox(
                height: GameLayout.controlsHeight,
                child: over
                    ? Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('two-back'),
                              onPressed: () => Navigator.of(context).maybePop(),
                              icon: const Icon(Icons.arrow_back_rounded),
                              label: Text(matchLine(l10n, 'match.back')),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              key: const Key('two-again'),
                              onPressed: _again,
                              icon: const Icon(Icons.replay_rounded),
                              label: Text(matchLine(l10n, 'match.again')),
                              style: FilledButton.styleFrom(
                                backgroundColor: palette.accent,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('two-undo'),
                              onPressed: session.canUndo ? _undo : null,
                              icon: const Icon(Icons.undo_rounded, size: 28),
                              label: Text(matchLine(l10n, 'match.undo')),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('two-resign'),
                              onPressed: _resign,
                              icon: const Icon(Icons.flag_rounded, size: 28),
                              label: Text(matchLine(l10n, 'match.resign')),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The end of the board: a picture and the result line, no stars.
class _ResultCard extends StatelessWidget {
  const _ResultCard({super.key, required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context).ui;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: palette.accentDeep),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
