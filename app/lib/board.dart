import 'dart:math';

import 'package:flutter/material.dart';

import 'game.dart';
import 'models.dart';
import 'tile_art.dart';
import 'tile_sets.dart';

/// Tile footprint in board units. Each layer is nudged up and to the right
/// so stacks read as 3D.
const _tileHeight = 1.32;
const _layerShift = 0.17;
const _depth = 0.115;

Rect tileRect(Pos p) {
  final x = p.x + p.z * _layerShift;
  final y = p.y * _tileHeight - p.z * _layerShift;
  return Rect.fromLTWH(x, y, 1, _tileHeight);
}

/// Per-tile animation state supplied by the game screen.
class TileVisual {
  const TileVisual({
    this.selected = false,
    this.hinted = false,
    this.shaking = false,
    this.dimmed = false,
    this.removal = 0,
  });

  final bool selected;
  final bool hinted;
  final bool shaking;
  final bool dimmed;

  /// 0 = on the board, 1 = gone; in between while the removal animation runs.
  final double removal;
}

/// Fits the board's bounding box into the available space.
class _BoardFrame {
  _BoardFrame(List<BoardTile> tiles) {
    var l = double.infinity, t = double.infinity, r = -double.infinity, b = -double.infinity;
    for (final tile in tiles) {
      final rect = tileRect(tile.pos);
      l = min(l, rect.left);
      t = min(t, rect.top);
      r = max(r, rect.right + _depth);
      b = max(b, rect.bottom + _depth);
    }
    bounds = Rect.fromLTRB(l - 0.25, t - 0.25, r + 0.25, b + 0.25);
  }

  late final Rect bounds;

  (double, Offset) fit(Size size) {
    final scale = min(size.width / bounds.width, size.height / bounds.height);
    return (
      scale,
      Offset(
        (size.width - bounds.width * scale) / 2 - bounds.left * scale,
        (size.height - bounds.height * scale) / 2 - bounds.top * scale,
      ),
    );
  }
}

class BoardView extends StatelessWidget {
  const BoardView({
    super.key,
    required this.game,
    required this.tileSet,
    required this.visualFor,
    required this.onTileTap,
    required this.onEmptyTap,
    required this.pulse,
    required this.shake,
  });

  final Game game;
  final TileSet tileSet;
  final TileVisual Function(BoardTile) visualFor;
  final void Function(BoardTile) onTileTap;
  final VoidCallback onEmptyTap;
  final double pulse;
  final double shake;

  @override
  Widget build(BuildContext context) {
    // Back to front: lower layers first, then top-to-bottom, left-to-right.
    final order = List.generate(game.tiles.length, (i) => i)
      ..sort((a, b) {
        final pa = game.tiles[a].pos, pb = game.tiles[b].pos;
        if (pa.z != pb.z) return pa.z.compareTo(pb.z);
        if (pa.y != pb.y) return pa.y.compareTo(pb.y);
        return pa.x.compareTo(pb.x);
      });
    final frame = _BoardFrame(game.tiles);

    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      final (scale, offset) = frame.fit(size);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) {
          final p = (details.localPosition - offset) / scale;
          for (final i in order.reversed) {
            final tile = game.tiles[i];
            if (tile.removed) continue;
            if (tileRect(tile.pos).contains(p)) {
              onTileTap(tile);
              return;
            }
          }
          onEmptyTap();
        },
        child: CustomPaint(
          size: size,
          painter: _BoardPainter(game, tileSet, order, frame, visualFor, pulse, shake),
        ),
      );
    });
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter(this.game, this.set, this.order, this.frame, this.visualFor, this.pulse, this.shake);

  final Game game;
  final TileSet set;
  final List<int> order;
  final _BoardFrame frame;
  final TileVisual Function(BoardTile) visualFor;
  final double pulse;
  final double shake;

  @override
  void paint(Canvas canvas, Size size) {
    final (scale, offset) = frame.fit(size);
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(scale);

    const radius = Radius.circular(0.11);
    final glowAlpha = 0.35 + 0.4 * pulse;
    final hintAlpha = 0.6 + 0.4 * pulse;
    final shakeOffset = sin(shake * pi * 6) * 0.07 * (1 - shake);

    for (final i in order) {
      final tile = game.tiles[i];
      final v = visualFor(tile);
      if (tile.removed && v.removal >= 1) continue;

      var rect = tileRect(tile.pos);
      final opacity = (1 - v.removal).clamp(0.0, 1.0);
      canvas.save();
      if (v.removal > 0) {
        // Removed tiles swell, rise and fade.
        final grow = 1 + v.removal * 0.25;
        final c = rect.center;
        canvas.translate(c.dx, c.dy);
        canvas.scale(grow, grow);
        canvas.translate(-c.dx, -c.dy);
        rect = rect.shift(Offset(0, -v.removal * 0.18));
      }
      if (v.shaking && shake > 0) rect = rect.shift(Offset(shakeOffset, 0));
      if (v.selected) rect = rect.shift(const Offset(0, -0.05));

      final face = RRect.fromRectAndRadius(rect, radius);
      final body = RRect.fromRectAndRadius(rect.shift(const Offset(_depth, _depth)), radius);
      final shadow = RRect.fromRectAndRadius(rect.shift(const Offset(_depth * 1.7, _depth * 1.7)), radius);

      canvas.drawRRect(shadow, Paint()..color = Colors.black.withValues(alpha: 0.3 * opacity));

      if (v.selected || v.hinted) {
        final glow = v.selected ? set.selected : set.hint;
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.inflate(0.1), radius),
          Paint()
            ..color = glow.withValues(alpha: glowAlpha * opacity)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.12),
        );
      }

      canvas.drawRRect(
        body,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [set.sideTop.withValues(alpha: opacity), set.sideBottom.withValues(alpha: opacity)],
          ).createShader(body.outerRect),
      );
      canvas.drawRRect(
        face,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [set.faceTop.withValues(alpha: opacity), set.faceBottom.withValues(alpha: opacity)],
          ).createShader(rect),
      );
      canvas.drawRRect(
        face,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.03
          ..color = set.border.withValues(alpha: opacity),
      );

      // Bevel highlight along the top and left edges.
      final bevel = Path()
        ..moveTo(rect.left + 0.077, rect.bottom - 0.07)
        ..lineTo(rect.left + 0.077, rect.top + 0.07)
        ..lineTo(rect.right - 0.07, rect.top + 0.07);
      canvas.drawPath(
        bevel,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.03
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.32 * opacity),
      );

      final art = Rect.fromLTWH(
        rect.left + rect.width * 0.09,
        rect.top + rect.height * 0.06,
        rect.width * 0.82,
        rect.height * 0.88,
      );
      if (opacity > 0.02) {
        canvas.saveLayer(art.inflate(0.2), Paint()..color = Colors.white.withValues(alpha: opacity));
        paintTileFace(canvas, art, tile.face, set);
        canvas.restore();
      }

      if (v.dimmed) {
        canvas.drawRRect(face, Paint()..color = const Color(0xFF2B2419).withValues(alpha: 0.34));
      }
      if (v.selected) {
        canvas.drawRRect(
          face,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.055
            ..color = set.selected.withValues(alpha: opacity),
        );
        canvas.drawRRect(face, Paint()..color = set.selected.withValues(alpha: 0.14 * opacity));
      } else if (v.hinted) {
        canvas.drawRRect(
          face,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.05
            ..color = set.hint.withValues(alpha: hintAlpha * opacity),
        );
      }
      if (v.shaking) {
        canvas.drawRRect(face, Paint()..color = const Color(0xFFE53935).withValues(alpha: 0.3 * (1 - shake)));
      }
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// Four sample tiles shown on each tile-set card.
class TileSetPreview extends StatelessWidget {
  const TileSetPreview(this.set, {super.key});

  final TileSet set;

  static const _faces = [
    TileFace(TileSuit.circles, 5),
    TileFace(TileSuit.bamboo, 1),
    TileFace(TileSuit.characters, 8),
    TileFace(TileSuit.dragon, 0),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final face in _faces)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: CustomPaint(size: const Size(100 / 3, 44), painter: _PreviewTilePainter(set, face)),
            ),
        ],
      ),
    );
  }
}

class _PreviewTilePainter extends CustomPainter {
  _PreviewTilePainter(this.set, this.face);

  final TileSet set;
  final TileFace face;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(size.width * 0.12));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [set.faceTop, set.faceBottom],
        ).createShader(rect),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = set.border,
    );
    paintTileFace(
      canvas,
      Rect.fromLTWH(size.width * 0.09, size.height * 0.06, size.width * 0.82, size.height * 0.88),
      face,
      set,
    );
  }

  @override
  bool shouldRepaint(_PreviewTilePainter old) => old.set != set || old.face != face;
}
