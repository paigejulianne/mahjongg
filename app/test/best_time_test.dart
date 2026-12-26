import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mahjongg/board.dart';
import 'package:mahjongg/main.dart';
import 'package:mahjongg/settings.dart';

void main() {
  testWidgets('winning a game saves the best time for that board', (tester) async {
    SharedPreferences.setMockInitialValues({'layout': 'Butterfly', 'tileSet': 'Jade'});
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MahjonggApp());
    await tester.pump();
    BoardView board() => tester.widget<BoardView>(find.byType(BoardView));
    expect(board().tileSet.name, 'Jade');
    expect((await Settings.load()).getInt('best_Butterfly'), isNull);

    final game = board().game;
    for (final (a, b) in List.of(game.dealtSolution!)) {
      board().onTileTap(game.tiles[a]);
      board().onTileTap(game.tiles[b]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Board cleared'), findsOneWidget);
    expect((await Settings.load()).getInt('best_Butterfly'), isNotNull);
    await tester.pumpWidget(const SizedBox());
  });
}
