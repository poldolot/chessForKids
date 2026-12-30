import 'package:chess_for_kids/app/app.dart';
import 'package:chess_for_kids/core/speaker.dart';
import 'package:chess_for_kids/data/models.dart';
import 'package:chess_for_kids/features/board/piece_image.dart';
import 'package:chess_for_kids/features/games/game_catalog.dart';
import 'package:chess_for_kids/features/games/game_model.dart';
import 'package:chess_for_kids/features/games/games_screen.dart';
import 'package:chess_for_kids/features/learn/learn_screen.dart';
import 'package:chess_for_kids/features/match/match_screen.dart';
import 'package:chess_for_kids/features/match/play_menu_screen.dart';
import 'package:chess_for_kids/features/menu/main_menu_screen.dart';
import 'package:chess_for_kids/features/parent/parent_gate_screen.dart';
import 'package:chess_for_kids/features/profiles/profile_picker_screen.dart';
import 'package:chess_for_kids/features/profiles/profile_wizard_screen.dart';
import 'package:chess_for_kids/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_store.dart';

void main() {
  late MemoryStore store;
  late List<MiniGame> games;
  late FakeSpeaker speaker;

  setUpAll(() async => games = await loadMiniGames(rootBundle));

  setUp(() {
    EditableText.debugDeterministicCursor = true;
    store = MemoryStore();
    speaker = FakeSpeaker();
  });

  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearLocalesTestValue();
  });

  void devicePolish(WidgetTester tester) {
    tester.binding.platformDispatcher.localesTestValue = const [
      Locale('pl', 'PL'),
    ];
  }

  Future<AppState> pumpApp(WidgetTester tester) async {
    final state = await AppState.load(store);
    await tester.pumpWidget(
      ChessForKidsApp(state: state, speaker: speaker, games: games),
    );
    await tester.pumpAndSettle();
    return state;
  }

  Future<Profile> seedProfile({String? lastId}) async {
    final state = await AppState.load(store);
    final p = await state.createProfile(
      name: 'Zosia',
      theme: TeacherTheme.animals,
      avatarIndex: 1,
    );
    if (lastId == null) {
      await state.deselectProfile();
    }
    return p;
  }

  testWidgets(
    'first launch opens the wizard, creating a profile leads to the menu',
    (tester) async {
      final state = await pumpApp(tester);
      expect(find.byType(ProfileWizardScreen), findsOneWidget);
      expect(find.byKey(const Key('wizard-back')), findsNothing);
      await tester.tap(find.byKey(const Key('theme-robots')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('avatar-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wizard-done')));
      await tester.pumpAndSettle();
      expect(state.currentProfile, isNotNull);
      expect(find.byType(MainMenuScreen), findsOneWidget);
    },
  );

  testWidgets(
    'launch with a selected profile opens the menu with its greeting in Polish by default',
    (tester) async {
      devicePolish(tester);
      await seedProfile(lastId: 'keep');
      await pumpApp(tester);
      expect(find.byType(MainMenuScreen), findsOneWidget);
      expect(
        speaker.spoken.last.$2,
        'Cześć, Zosia! Wybierz naukę, mini-grę lub partię.',
      );
      expect(speaker.language, 'pl');
    },
  );

  testWidgets('launch with profiles but none selected opens the picker', (
    tester,
  ) async {
    await seedProfile();
    final state = await pumpApp(tester);
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
    expect(speaker.spoken.last.$2, 'Choose a profile or add a new one.');
    expect(speaker.language, 'en');
    await tester.tap(find.byKey(Key('profile-${state.profiles.single.id}')));
    await tester.pumpAndSettle();
    expect(find.byType(MainMenuScreen), findsOneWidget);
  });

  testWidgets('language setting switches the locale and the speaker language', (
    tester,
  ) async {
    devicePolish(tester);
    await seedProfile(lastId: 'keep');
    final state = await pumpApp(tester);
    await state.updateSettings(state.settings.copyWith(languageCode: 'en'));
    await tester.pumpAndSettle();
    expect(find.text('Learn'), findsOneWidget);
    expect(speaker.language, 'en');
  });

  testWidgets('play tile opens a match: a move, the reply and undo', (
    tester,
  ) async {
    await seedProfile(lastId: 'keep');
    final state = await pumpApp(tester);
    await tester.tap(find.byKey(const Key('tile-play')));
    await tester.pumpAndSettle();
    expect(find.byType(PlayMenuScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('play-computer')));
    await tester.pumpAndSettle();
    expect(find.byType(MatchScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('sq-e2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sq-e4')));
    await tester.pump();
    expect(find.byKey(const Key('thinking')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('thinking')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('sq-e4')),
        matching: find.byType(PieceImage),
      ),
      findsOneWidget,
    );
    expect(state.currentProfile!.savedGameJson, contains('"e2e4"'));
    await tester.tap(find.byKey(const Key('match-undo')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('sq-e2')),
        matching: find.byType(PieceImage),
      ),
      findsOneWidget,
    );
  });

  testWidgets('parent lock opens the gate', (tester) async {
    await seedProfile(lastId: 'keep');
    await pumpApp(tester);
    final lock = find.byKey(const Key('parent-lock'));
    final gesture = await tester.startGesture(tester.getCenter(lock));
    await tester.pump(const Duration(milliseconds: 3200));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(ParentGateScreen), findsOneWidget);
  });

  testWidgets(
    'adding a profile from the picker lands in the new profile menu',
    (tester) async {
      devicePolish(tester);
      await seedProfile();
      final state = await pumpApp(tester);
      expect(find.byType(ProfilePickerScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('add-profile')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('theme-ufo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('avatar-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wizard-done')));
      await tester.pumpAndSettle();
      expect(state.profiles.length, 2);
      expect(state.currentProfile?.theme, TeacherTheme.ufo);
      expect(find.byType(MainMenuScreen), findsOneWidget);
      expect(find.byType(ProfilePickerScreen), findsNothing);
      expect(find.byType(ProfileWizardScreen), findsNothing);
    },
  );

  testWidgets('learn tile opens the lesson path', (tester) async {
    devicePolish(tester);
    await seedProfile(lastId: 'keep');
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('tile-learn')));
    await tester.pumpAndSettle();
    expect(find.byType(LearnScreen), findsOneWidget);
    expect(find.byKey(const Key('lesson-pawn')), findsOneWidget);
  });

  testWidgets('mini-games tile opens the games list', (tester) async {
    await seedProfile(lastId: 'keep');
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('tile-miniGames')));
    await tester.pumpAndSettle();
    expect(find.byType(GamesScreen), findsOneWidget);
    expect(find.byKey(const Key('game-pawnWar')), findsOneWidget);
  });

  testWidgets('back from the menu returns to the profiles, back again leaves', (
    tester,
  ) async {
    await seedProfile(lastId: 'keep');
    final state = await pumpApp(tester);
    expect(find.byType(MainMenuScreen), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
    expect(state.currentProfile, isNull);
    // The picker is the root now: the system may close the app.
    expect(await tester.binding.handlePopRoute(), isFalse);
  });
}
