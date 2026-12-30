import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/constants.dart';
import '../../app/theme/app_theme.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/teacher_bubble.dart';
import 'match_screen.dart';
import 'match_strings.dart';
import 'two_player_screen.dart';

/// The step between the Play tile and a board: against the computer, or
/// two children at one phone.
class PlayMenuScreen extends StatelessWidget {
  const PlayMenuScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppTheme.of(context).ui;
    final profile = context.watch<AppState>().currentProfile;
    final theme = profile?.theme ?? TeacherTheme.animals;
    final hasSavedTwoPlayer = profile?.savedTwoPlayerJson != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.play),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            TeacherBubble(
              theme: theme,
              avatarIndex: 4,
              text: matchLine(l10n, 'match.chooser'),
              speechKey: 'match.chooser',
            ),
            const SizedBox(height: 20),
            _ChoiceTile(
              key: const Key('play-computer'),
              icon: Icons.smart_toy_rounded,
              title: matchLine(l10n, 'match.computer.title'),
              color: palette.play,
              onTap: () => _open(context, const MatchScreen()),
            ),
            const SizedBox(height: 14),
            _ChoiceTile(
              key: const Key('play-two'),
              icon: Icons.people_alt_rounded,
              title: matchLine(l10n, 'match.two.title'),
              color: palette.accent,
              trailing: hasSavedTwoPlayer
                  ? Icon(
                      Icons.pause_circle_rounded,
                      key: const Key('two-saved'),
                      size: 32,
                      color: palette.text,
                    )
                  : null,
              onTap: () => _open(context, const TwoPlayerScreen()),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    super.key,
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context).ui;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          child: Row(
            children: [
              Icon(icon, size: 48, color: palette.text),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                SizedBox(
                  width: kMinTouchTarget,
                  height: kMinTouchTarget,
                  child: Center(child: trailing),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
