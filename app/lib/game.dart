import 'dart:math';

import 'package:flutter/foundation.dart';

import 'models.dart';

/// Which slots cover, or sit beside, which. Built once per set of positions.
class BoardGeometry {
  BoardGeometry(this.positions)
      : _above = List.generate(positions.length, (_) => <int>[]),
        _left = List.generate(positions.length, (_) => <int>[]),
        _right = List.generate(positions.length, (_) => <int>[]) {
    for (var i = 0; i < positions.length; i++) {
      for (var j = 0; j < positions.length; j++) {
        if (i == j) continue;
        final a = positions[i];
        final b = positions[j];
        if (b.z == a.z + 1 && (a.x - b.x).abs() < 1 && (a.y - b.y).abs() < 1) {
          _above[i].add(j);
          continue;
        }
        if (b.z != a.z || (a.y - b.y).abs() >= 1) continue;
        final dx = b.x - a.x;
        if (dx < 0 && dx > -2) _left[i].add(j);
        if (dx > 0 && dx < 2) _right[i].add(j);
      }
    }
  }

  final List<Pos> positions;
  final List<List<int>> _above;
  final List<List<int>> _left;
  final List<List<int>> _right;

  /// A slot is free when nothing covers it and its left or right side is open.
  bool isFree(int slot, bool Function(int slot) occupied) {
    if (_above[slot].any(occupied)) return false;
    if (!_left[slot].any(occupied)) return true;
    return !_right[slot].any(occupied);
  }
}

class BoardTile {
  BoardTile(this.id, this.pos, this.face);

  final int id;
  final Pos pos;
  TileFace face;
  bool removed = false;
}

class _Deal {
  _Deal(this.faces, this.solution);

  final List<TileFace> faces;
  final List<(int, int)> solution;
}

class Game {
  Game(this.layout) : _rng = Random(Random().nextInt(1 << 30)), geometry = BoardGeometry(layout.positions) {
    tiles = [
      for (var i = 0; i < layout.positions.length; i++)
        BoardTile(i, layout.positions[i], const TileFace(TileSuit.characters, 1)),
    ];
    _dealFresh();
  }

  final BoardLayout layout;
  final BoardGeometry geometry;
  final Random _rng;
  late final List<BoardTile> tiles;
  final List<(BoardTile, BoardTile)> history = [];
  int shuffles = 0;
  int hintsUsed = 0;
  int removedCount = 0;

  int get tilesLeft => tiles.length - removedCount;

  bool isFree(BoardTile t) => !t.removed && geometry.isFree(t.id, (i) => !tiles[i].removed);

  List<BoardTile> freeTiles() => [
        for (final t in tiles)
          if (!t.removed && geometry.isFree(t.id, (i) => !tiles[i].removed)) t,
      ];

  bool canMatch(BoardTile a, BoardTile b) =>
      a != b && a.face.matchKey == b.face.matchKey && isFree(a) && isFree(b);

  /// A currently available pair, or null when the player is stuck.
  (BoardTile, BoardTile)? findPair() {
    final free = freeTiles();
    for (var i = 0; i < free.length; i++) {
      for (var j = i + 1; j < free.length; j++) {
        if (free[i].face.matchKey == free[j].face.matchKey) return (free[i], free[j]);
      }
    }
    return null;
  }

  /// How many pairs could be taken right now.
  int get movesOpen {
    final counts = <String, int>{};
    for (final t in freeTiles()) {
      counts.update(t.face.matchKey, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts.values.fold(0, (sum, n) => sum + n ~/ 2);
  }

  bool match(BoardTile a, BoardTile b) {
    if (!canMatch(a, b)) return false;
    a.removed = b.removed = true;
    removedCount += 2;
    history.add((a, b));
    return true;
  }

  bool undo() {
    if (history.isEmpty) return false;
    final (a, b) = history.removeLast();
    a.removed = b.removed = false;
    removedCount -= 2;
    return true;
  }

  /// Redeals the remaining tiles into a solvable arrangement. Clears undo.
  bool shuffle() {
    final remaining = tiles.where((t) => !t.removed).toList();
    if (remaining.length < 2) return false;
    final deal = _generate(
      BoardGeometry([for (final t in remaining) t.pos]),
      [for (final t in remaining) t.face],
    );
    if (deal == null) return false;
    for (var i = 0; i < remaining.length; i++) {
      remaining[i].face = deal.faces[i];
    }
    history.clear();
    shuffles++;
    return true;
  }

  /// The removal order the deal was built from (slot ids), or null if
  /// generation fell back to a random deal.
  @visibleForTesting
  List<(int, int)>? dealtSolution;

  void _dealFresh() {
    final faces = fullTileSet();
    final deal = _generate(geometry, faces);
    dealtSolution = deal?.solution;
    final dealt = deal?.faces ?? (List.of(faces)..shuffle(_rng));
    for (var i = 0; i < tiles.length; i++) {
      tiles[i].face = dealt[i];
    }
  }

  _Deal? _generate(BoardGeometry geo, List<TileFace> faces) {
    if (geo.positions.length != faces.length || faces.length.isOdd) return null;
    for (var attempt = 0; attempt < 80; attempt++) {
      final deal = _tryGenerate(geo, faces);
      if (deal != null) return deal;
    }
    return null;
  }

  /// Plays a game backwards: repeatedly picks two slots that would be free
  /// if every unfilled slot still held a tile, and drops a matching pair
  /// into them. The order the pairs were placed in is a full solution.
  _Deal? _tryGenerate(BoardGeometry geo, List<TileFace> faces) {
    final n = geo.positions.length;
    final filled = List.filled(n, false);
    bool unfilled(int i) => !filled[i];
    final pairs = _pairUp(faces)..shuffle(_rng);
    final placed = List<TileFace?>.filled(n, null);
    final solution = <(int, int)>[];

    for (final pair in pairs) {
      final open = [
        for (var i = 0; i < n; i++)
          if (!filled[i] && geo.isFree(i, unfilled)) i,
      ];
      if (open.length < 2) return null;
      // Prefer the highest open slots so upper layers fill first, but keep
      // some randomness among the top few candidates.
      open.shuffle(_rng);
      _stableSortBy(open, (i) => -geo.positions[i].z);
      final pick = open.sublist(0, min(8, open.length))..shuffle(_rng);
      placed[pick[0]] = pair.$1;
      placed[pick[1]] = pair.$2;
      filled[pick[0]] = filled[pick[1]] = true;
      solution.add((pick[0], pick[1]));
    }
    if (placed.any((f) => f == null)) return null;
    return _Deal([for (final f in placed) f!], solution);
  }

  List<(TileFace, TileFace)> _pairUp(List<TileFace> faces) {
    final groups = <String, List<TileFace>>{};
    for (final f in faces) {
      groups.putIfAbsent(f.matchKey, () => []).add(f);
    }
    final pairs = <(TileFace, TileFace)>[];
    for (final group in groups.values) {
      group.shuffle(_rng);
      if (group.length.isOdd) return [];
      for (var i = 0; i + 1 < group.length; i += 2) {
        pairs.add((group[i], group[i + 1]));
      }
    }
    return pairs;
  }

  static void _stableSortBy(List<int> list, int Function(int) key) {
    final indexed = [for (var i = 0; i < list.length; i++) (i, list[i])];
    indexed.sort((a, b) {
      final c = key(a.$2).compareTo(key(b.$2));
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    for (var i = 0; i < list.length; i++) {
      list[i] = indexed[i].$2;
    }
  }
}
