import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../engine/engine.dart';
import '../../../l10n/app_localizations.dart';
import '../match_strings.dart';

/// A thin bar saying whose move it is, one per side of the board in a
/// two-player match. The black one is flipped for the child sitting on the
/// far side of the phone.
class TurnStrip extends StatelessWidget {
  const TurnStrip({
    super.key,
    required this.side,
    required this.active,
    required this.inCheck,
    required this.flipped,
    this.label,
  });

  final PieceColor side;
  final bool active;
  final bool inCheck;
  final bool flipped;

  /// Replaces the turn text, e.g. with the result line once the game is
  /// over, so both children can read who won.
  final String? label;

  static const double height = 36;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppTheme.of(context);
    final palette = theme.ui;
    final name = side.name;
    final text =
        label ??
        matchLine(
          l10n,
          side == PieceColor.white
              ? 'match.two.turnWhite'
              : 'match.two.turnBlack',
        );
    return KeyedSubtree(
      key: Key('turn-strip-$name'),
      child: RotatedBox(
        quarterTurns: flipped ? 2 : 0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active
                ? palette.accent
                : palette.muted.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(height / 2),
            border: inCheck
                ? Border.all(color: theme.board.check, width: 3)
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (inCheck) ...[
                Icon(
                  Icons.warning_amber_rounded,
                  key: Key('turn-check-$name'),
                  size: 20,
                  color: palette.text,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                text,
                style: TextStyle(
                  color: palette.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
