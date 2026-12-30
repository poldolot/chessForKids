import 'dart:convert';

import 'package:chess_for_kids/data/models.dart';
import 'package:chess_for_kids/features/match/match_screen.dart';
import 'package:chess_for_kids/features/match/play_menu_screen.dart';
import 'package:chess_for_kids/features/match/two_player_screen.dart';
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

  Future<void> pumpMenu(WidgetTester tester) async {
    await tester.pumpWidget(app.wrap(const PlayMenuScreen()));
    await tester.pump();
  }

  testWidgets('the chooser speaks and opens both modes', (tester) async {
    await pumpMenu(tester);
    expect(app.speaker.spoken.last.$1, 'match.chooser');
    expect(find.byKey(const Key('two-saved')), findsNothing);
    await tester.tap(find.byKey(const Key('play-two')));
    await tester.pumpAndSettle();
    expect(find.byType(TwoPlayerScreen), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(find.byType(PlayMenuScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('play-computer')));
    await tester.pump();
    await tester.pump();
    expect(find.byType(MatchScreen), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('the two-player tile shows a saved game', (tester) async {
    await app.state.saveTwoPlayer(
      jsonEncode({
        'moves': ['e2e4'],
      }),
    );
    await pumpMenu(tester);
    expect(find.byKey(const Key('two-saved')), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
