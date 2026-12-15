import 'package:flutter_test/flutter_test.dart';

import 'package:mahjongg/game.dart';
import 'package:mahjongg/models.dart';

void main() {
  test('every board uses 144 distinct slots', () {
    for (final layout in layouts) {
      expect(layout.positions.length, 144, reason: layout.name);
      expect(layout.positions.toSet().length, 144, reason: layout.name);
    }
  });

  test('the tile set has 144 tiles that pair up', () {
    final tiles = fullTileSet();
    expect(tiles.length, 144);
    final counts = <String, int>{};
    for (final t in tiles) {
      counts.update(t.matchKey, (n) => n + 1, ifAbsent: () => 1);
    }
    expect(counts.values.every((n) => n.isEven), isTrue);
  });

  test('every deal comes with a solution that clears the board', () {
    for (final layout in layouts) {
      for (var round = 0; round < 5; round++) {
        final game = Game(layout);
        final solution = game.dealtSolution;
        expect(solution, isNotNull, reason: layout.name);
        expect(solution!.length, 72, reason: layout.name);
        for (final (a, b) in solution) {
          expect(game.match(game.tiles[a], game.tiles[b]), isTrue,
              reason: '${layout.name}: pair $a/$b not playable');
        }
        expect(game.tilesLeft, 0);
      }
    }
  });

  test('a tile with a neighbour on both sides is blocked', () {
    final game = Game(layouts.firstWhere((l) => l.name == 'Labyrinth'));
    // Row 0 of the bottom layer: only the two end tiles are free.
    final row0 = game.tiles.where((t) => t.pos.z == 0 && t.pos.y == 0).toList()
      ..sort((a, b) => a.pos.x.compareTo(b.pos.x));
    expect(game.isFree(row0.first), isTrue);
    expect(game.isFree(row0.last), isTrue);
    expect(row0.sublist(1, row0.length - 1).any(game.isFree), isFalse);
  });

  test('undo restores a match and shuffle keeps the board solvable', () {
    final game = Game(layoutNamed('Turtle'));
    final (a, b) = game.findPair()!;
    expect(game.match(a, b), isTrue);
    expect(game.tilesLeft, 142);
    expect(game.undo(), isTrue);
    expect(game.tilesLeft, 144);

    game.match(a, b);
    final before = game.tiles.where((t) => !t.removed).map((t) => t.face.matchKey).toList()..sort();
    expect(game.shuffle(), isTrue);
    final after = game.tiles.where((t) => !t.removed).map((t) => t.face.matchKey).toList()..sort();
    expect(after, before);
    expect(game.history, isEmpty);
    expect(game.shuffles, 1);
  });
}
