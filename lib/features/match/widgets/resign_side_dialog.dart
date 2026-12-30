import 'package:flutter/material.dart';

import '../../../app/constants.dart';
import '../../../app/theme/app_theme.dart';
import '../../../engine/engine.dart';
import '../../../l10n/app_localizations.dart';
import '../match_strings.dart';

/// Asks which side gives up in a two-player match. Returns the resigning
/// color, or `null` when nobody does.
Future<PieceColor?> showResignSideDialog(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final palette = AppTheme.of(context).ui;
  return showDialog<PieceColor>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.flag_rounded, size: 64, color: palette.accentDeep),
            const SizedBox(height: 12),
            Text(
              matchLine(l10n, 'match.two.resignQuestion'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.text,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    key: const Key('resign-white'),
                    onPressed: () =>
                        Navigator.of(context).pop(PieceColor.white),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: palette.text,
                      minimumSize: const Size.fromHeight(kMinTouchTarget),
                    ),
                    child: Text(matchLine(l10n, 'match.two.white')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('resign-black'),
                    onPressed: () =>
                        Navigator.of(context).pop(PieceColor.black),
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.text,
                      foregroundColor: palette.surface,
                      minimumSize: const Size.fromHeight(kMinTouchTarget),
                    ),
                    child: Text(matchLine(l10n, 'match.two.black')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('resign-cancel'),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, size: 28),
              label: Text(matchLine(l10n, 'match.no')),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(kMinTouchTarget),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
