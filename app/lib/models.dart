import 'package:flutter/material.dart';

enum Difficulty {
  easy('Easy', Color(0xFF8BC34A)),
  medium('Medium', Color(0xFF4DD0E1)),
  hard('Hard', Color(0xFFFFB300)),
  expert('Expert', Color(0xFFEF5350));

  const Difficulty(this.label, this.color);
  final String label;
  final Color color;
}

enum TileSuit { characters, bamboo, circles, wind, dragon, flower, season }

const windLetters = ['E', 'S', 'W', 'N'];
const windCaptions = ['EAST', 'SOUTH', 'WEST', 'NORTH'];
const windNames = ['East', 'South', 'West', 'North'];
const dragonLetters = ['R', 'G', 'W'];
const dragonNames = ['Red', 'Green', 'White'];
const flowerNames = ['Plum', 'Orchid', 'Chrysanthemum', 'Bamboo'];
const seasonNames = ['Spring', 'Summer', 'Autumn', 'Winter'];

/// A tile face. Suited ranks run 1-9; winds, dragons, flowers and seasons
/// are indexed from 0.
@immutable
class TileFace {
  const TileFace(this.suit, this.rank);

  final TileSuit suit;
  final int rank;

  bool get isBonus => suit == TileSuit.flower || suit == TileSuit.season;

  /// Faces with the same key can be matched. All flowers match each other,
  /// as do all seasons.
  String get matchKey => isBonus ? suit.name : '${suit.name}-$rank';

  String get name => switch (suit) {
        TileSuit.characters => '$rank Characters',
        TileSuit.bamboo => '$rank Bamboo',
        TileSuit.circles => '$rank Circles',
        TileSuit.wind => '${windNames[rank]} Wind',
        TileSuit.dragon => '${dragonNames[rank]} Dragon',
        TileSuit.flower => flowerNames[rank],
        TileSuit.season => seasonNames[rank],
      };

  @override
  bool operator ==(Object other) => other is TileFace && other.suit == suit && other.rank == rank;

  @override
  int get hashCode => Object.hash(suit, rank);

  @override
  String toString() => name;
}

/// The full 144-tile set.
List<TileFace> fullTileSet() {
  final tiles = <TileFace>[];
  for (final suit in [TileSuit.characters, TileSuit.bamboo, TileSuit.circles]) {
    for (var rank = 1; rank <= 9; rank++) {
      for (var i = 0; i < 4; i++) {
        tiles.add(TileFace(suit, rank));
      }
    }
  }
  for (var rank = 0; rank < 4; rank++) {
    for (var i = 0; i < 4; i++) {
      tiles.add(TileFace(TileSuit.wind, rank));
    }
  }
  for (var rank = 0; rank < 3; rank++) {
    for (var i = 0; i < 4; i++) {
      tiles.add(TileFace(TileSuit.dragon, rank));
    }
  }
  for (var rank = 0; rank < 4; rank++) {
    tiles.add(TileFace(TileSuit.flower, rank));
  }
  for (var rank = 0; rank < 4; rank++) {
    tiles.add(TileFace(TileSuit.season, rank));
  }
  return tiles;
}

/// A slot on the board: column [x], row [y] (both may be half-steps) and
/// layer [z].
@immutable
class Pos {
  const Pos(this.x, this.y, this.z);

  final double x;
  final double y;
  final int z;

  @override
  bool operator ==(Object other) => other is Pos && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => '($x, $y, $z)';
}

class BoardLayout {
  const BoardLayout(this.name, this.difficulty, this.description, this.positions);

  final String name;
  final Difficulty difficulty;
  final String description;
  final List<Pos> positions;

  int get layers => positions.fold(0, (m, p) => p.z > m ? p.z : m) + 1;
}

/// A [w] x [h] block of tiles on layer [z] with its top-left slot at ([x], [y]).
List<Pos> _block(int z, double x, double y, int w, int h) => [
      for (var row = 0; row < h; row++)
        for (var col = 0; col < w; col++) Pos(x + col, y + row, z),
    ];

/// A single row of [count] tiles on layer [z] at row [y], starting at column [x].
List<Pos> _row(double y, int z, double x, int count) => [
      for (var i = 0; i < count; i++) Pos(x + i, y, z),
    ];

/// A [w] x [h] block with a [hw] x [hh] hole cut out at ([hx], [hy]).
List<Pos> _ring(int z, double x, double y, int w, int h, double hx, double hy, int hw, int hh) => [
      for (var row = 0; row < h; row++)
        for (var col = 0; col < w; col++)
          if (!(x + col >= hx && x + col < hx + hw && y + row >= hy && y + row < hy + hh))
            Pos(x + col, y + row, z),
    ];

final List<BoardLayout> layouts = [
  BoardLayout('Courtyard', Difficulty.easy, 'One open floor with a small raised block', [
    ..._block(0, 0, 0, 16, 8),
    ..._block(1, 6, 2, 4, 4),
  ]),
  BoardLayout('Butterfly', Difficulty.easy, 'Two open wings around a narrow body', [
    ..._block(0, 0, 0, 6, 8),
    ..._block(0, 10, 0, 6, 8),
    ..._block(0, 7, 0, 2, 8),
    ..._block(1, 1, 2, 4, 4),
    ..._block(1, 11, 2, 4, 4),
  ]),
  BoardLayout('Turtle', Difficulty.medium, 'The classic Taipei shell', [
    ..._row(0, 0, 1, 12),
    ..._row(1, 0, 3, 8),
    ..._row(2, 0, 2, 10),
    ..._row(3, 0, 1, 12),
    ..._row(4, 0, 1, 12),
    ..._row(5, 0, 2, 10),
    ..._row(6, 0, 3, 8),
    ..._row(7, 0, 1, 12),
    const Pos(-1, 3.5, 0),
    const Pos(13, 3.5, 0),
    const Pos(14, 3.5, 0),
    ..._block(1, 3, 1, 6, 6),
    ..._block(2, 4, 2, 4, 4),
    ..._block(3, 5, 3, 2, 2),
    const Pos(5.5, 3.5, 4),
  ]),
  BoardLayout('Fortress', Difficulty.medium, 'A curtain wall, four towers and a central keep', [
    ..._ring(0, 0, 0, 16, 9, 2, 2, 12, 5),
    ..._block(1, 0, 0, 2, 2),
    ..._block(1, 14, 0, 2, 2),
    ..._block(1, 0, 7, 2, 2),
    ..._block(1, 14, 7, 2, 2),
    const Pos(0.5, 0.5, 2),
    const Pos(14.5, 0.5, 2),
    const Pos(0.5, 7.5, 2),
    const Pos(14.5, 7.5, 2),
    ..._block(1, 7, 0, 2, 2),
    ..._block(1, 7, 7, 2, 2),
    const Pos(7.5, 0.5, 2),
    const Pos(7.5, 7.5, 2),
    ..._block(0, 5, 3, 6, 3),
    ..._block(1, 6, 3, 4, 2),
    ..._block(2, 7, 3, 2, 2),
  ]),
  BoardLayout('Crown', Difficulty.medium, 'Five towers standing on a broad band', [
    ..._block(0, 0, 2, 16, 5),
    for (final x in const [0.0, 3.5, 7.0, 10.5, 14.0]) ...[
      ..._block(0, x, 0, 2, 2),
      ..._block(1, x, 0, 2, 2),
    ],
    ..._block(1, 2, 3, 12, 2),
  ]),
  BoardLayout('Pyramid', Difficulty.hard, 'Five tiers stepping in from a wide base', [
    ..._block(0, 0, 0, 9, 8),
    ..._block(1, 1, 1, 7, 6),
    ..._block(2, 2, 2, 5, 4),
    ..._block(3, 3, 3, 3, 2),
    ..._block(4, 3.5, 3, 2, 2),
  ]),
  BoardLayout('Spider', Difficulty.hard, 'A deep body with eight long legs', [
    ..._block(0, 3, 0, 8, 8),
    for (final y in const [0.5, 2.5, 4.5, 6.5])
      for (final x in const [0.0, 1.0, 2.0, 11.0, 12.0, 13.0]) Pos(x, y, 0),
    ..._block(1, 4, 1, 6, 6),
    ..._block(2, 5, 2, 4, 4),
    ..._block(3, 6, 3, 2, 2),
  ]),
  BoardLayout('Ziggurat', Difficulty.expert, 'Six storeys — nearly everything starts buried', [
    ..._block(0, 0, 0, 10, 6),
    ..._block(1, 1, 0.5, 8, 5),
    ..._block(2, 2, 1, 6, 4),
    ..._block(3, 3, 1.5, 4, 3),
    ..._block(4, 4, 2, 2, 2),
    ..._block(5, 4, 2, 2, 2),
  ]),
  BoardLayout('Labyrinth', Difficulty.expert, 'Long packed rows — only the ends open up', [
    ..._block(0, 0, 0, 18, 7),
    ..._row(3, 1, 0, 18),
  ]),
];

BoardLayout layoutNamed(String? name) =>
    layouts.firstWhere((l) => l.name == name, orElse: () => layouts[2]);
