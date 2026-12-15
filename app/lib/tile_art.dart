import 'dart:math';

import 'package:flutter/material.dart';

import 'models.dart';
import 'tile_sets.dart';

/// Paints the artwork for [face] inside [rect] (the tile face, minus margins).
void paintTileFace(Canvas canvas, Rect rect, TileFace face, TileSet set) {
  if (set.style == TileArtStyle.minimal) {
    _paintMinimal(canvas, rect, face, set.palette);
    return;
  }
  final p = set.palette;
  switch (face.suit) {
    case TileSuit.circles:
      _circles(canvas, rect, face.rank, p);
    case TileSuit.bamboo:
      _bamboo(canvas, rect, face.rank, p);
    case TileSuit.characters:
      _characters(canvas, rect, face.rank, p);
    case TileSuit.wind:
      _wind(canvas, rect, face.rank, p);
    case TileSuit.dragon:
      _dragon(canvas, rect, face.rank, p);
    case TileSuit.flower:
      _flower(canvas, rect, face.rank, p);
    case TileSuit.season:
      _season(canvas, rect, face.rank, p);
  }
}

// ---------------------------------------------------------------------------
// Helpers

Offset _at(Rect r, double fx, double fy) => Offset(r.left + fx * r.width, r.top + fy * r.height);

double _short(Rect r) => min(r.width, r.height);

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Paint _fill(Color color) => Paint()..color = color;

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

final _labelCache = <String, TextPainter>{};

/// Draws [text] centred on [center] with a cap height of roughly [size].
void _label(Canvas canvas, String text, Offset center, double size, Color color, FontWeight weight) {
  final key = '$text|${color.toARGB32()}|${weight.value}';
  final painter = _labelCache.putIfAbsent(key, () {
    if (_labelCache.length > 400) _labelCache.clear();
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: 100, fontWeight: weight, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  });
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(size / 100);
  painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
  canvas.restore();
}

/// Splits [r] into rows of cells; [counts] gives the cells per row.
List<Rect> _grid(Rect r, List<int> counts, double inset) {
  final rowH = r.height / counts.length;
  final cells = <Rect>[];
  for (var row = 0; row < counts.length; row++) {
    final cellW = r.width / counts[row];
    final top = r.top + row * rowH;
    for (var col = 0; col < counts[row]; col++) {
      final left = r.left + col * cellW;
      final d = min(cellW, rowH) * inset;
      cells.add(Rect.fromLTRB(left + d, top + d, left + cellW - d, top + rowH - d));
    }
  }
  return cells;
}

/// A ring of [petals] elliptical petals around [center] with a solid heart.
void _blossom(Canvas canvas, Offset center, double radius, int petals, Color petal, Color heart, double reach) {
  for (var i = 0; i < petals; i++) {
    final angle = -pi / 2 + i * 2 * pi / petals;
    canvas.save();
    canvas.translate(center.dx + cos(angle) * radius * 0.56 * reach, center.dy + sin(angle) * radius * 0.56 * reach);
    canvas.rotate(angle + pi / 2);
    final oval = Rect.fromCenter(center: Offset.zero, width: radius * 0.5, height: radius * 0.9 * reach);
    canvas.drawOval(oval, _fill(petal.withValues(alpha: 0.5)));
    canvas.drawOval(oval, _stroke(petal, radius * 0.07));
    canvas.restore();
  }
  canvas.drawCircle(center, radius * 0.22, _fill(heart));
}

/// The small index number in the top-left corner of flower and season tiles.
void _cornerNumber(Canvas canvas, Rect r, String text, Color color) {
  _label(canvas, text, Offset(r.left + r.width * 0.18, r.top + r.height * 0.13), r.height * 0.14, color,
      FontWeight.w800);
}

// ---------------------------------------------------------------------------
// Traditional faces

void _circles(Canvas canvas, Rect rect, int rank, InkPalette p) {
  final g = rect.deflate(_short(rect) * 0.06);
  if (rank == 1) {
    final s = _short(g) * 0.4;
    final c = g.center;
    canvas.drawCircle(c, s, _fill(p.red.withValues(alpha: 0.1)));
    canvas.drawCircle(c, s * 0.95, _stroke(p.red, s * 0.16));
    canvas.drawCircle(c, s * 0.66, _stroke(p.green, s * 0.14));
    canvas.drawCircle(c, s * 0.42, _stroke(p.blue, s * 0.14));
    canvas.drawCircle(c, s * 0.16, _fill(p.red));
    return;
  }
  const rows = {
    2: [1, 1],
    3: [1, 1, 1],
    4: [2, 2],
    5: [2, 1, 2],
    6: [2, 2, 2],
    7: [3, 2, 2],
    8: [2, 2, 2, 2],
  };
  var cells = _grid(g, rows[rank] ?? const [3, 3, 3], rank >= 7 ? 0.1 : 0.14);
  if (rank == 3) {
    cells = [
      for (var i = 0; i < cells.length; i++) cells[i].shift(Offset((i - 1) * cells[i].width * 0.55, 0)),
    ];
  }
  final colors = [p.blue, p.green, p.red];
  for (var i = 0; i < cells.length; i++) {
    final color = colors[i % 3];
    final c = cells[i].center;
    final s = _short(cells[i]) / 2;
    canvas.drawCircle(c, s, _fill(color.withValues(alpha: 0.16)));
    canvas.drawCircle(c, s * 0.9, _stroke(color, s * 0.26));
    canvas.drawCircle(c, s * 0.28, _fill(color));
  }
}

void _bamboo(Canvas canvas, Rect rect, int rank, InkPalette p) {
  final m = rect.deflate(_short(rect) * 0.06);
  if (rank == 1) {
    _bird(canvas, m, p);
    return;
  }
  const rows = {
    2: [1, 1],
    3: [1, 2],
    4: [2, 2],
    5: [2, 1, 2],
    6: [3, 3],
    7: [1, 3, 3],
    8: [4, 4],
  };
  final cells = _grid(m, rows[rank] ?? const [3, 3, 3], 0.08);
  final redIndex = switch (rank) { 5 => 2, 7 => 0, _ => -1 };
  for (var i = 0; i < cells.length; i++) {
    _stick(canvas, cells[i], i == redIndex ? p.red : p.green);
  }
}

void _stick(Canvas canvas, Rect cell, Color color) {
  final h = cell.height;
  final w = min(cell.width * 0.66, h * 0.36);
  final r = Rect.fromCenter(center: cell.center, width: w, height: h * 0.94);
  final rr = RRect.fromRectAndRadius(r, Radius.circular(w * 0.44));
  canvas.drawRRect(
    rr,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_mix(color, Colors.white, 0.4), color, _mix(color, Colors.black, 0.3)],
        stops: const [0, 0.5, 1],
      ).createShader(r),
  );
  canvas.drawRRect(rr, _stroke(_mix(color, Colors.black, 0.5), w * 0.13));
  final node = _stroke(_mix(color, Colors.black, 0.42), w * 0.11);
  for (final f in const [0.32, 0.68]) {
    final y = r.top + r.height * f;
    canvas.drawLine(Offset(r.left + w * 0.14, y), Offset(r.right - w * 0.14, y), node);
  }
}

void _bird(Canvas canvas, Rect b, InkPalette p) {
  final l = b.left, t = b.top, w = b.width, h = b.height;
  final body = Path()
    ..moveTo(l + w * 0.32, t + h * 0.32)
    ..cubicTo(l + w * 0.64, t + h * 0.24, l + w * 0.86, t + h * 0.52, l + w * 0.6, t + h * 0.78)
    ..cubicTo(l + w * 0.42, t + h * 0.94, l + w * 0.18, t + h * 0.7, l + w * 0.32, t + h * 0.32)
    ..close();
  canvas.drawPath(body, _fill(p.green.withValues(alpha: 0.24)));
  canvas.drawPath(body, _stroke(p.green, w * 0.055));

  final head = Offset(l + w * 0.36, t + h * 0.28);
  canvas.drawCircle(head, w * 0.135, _fill(p.green));
  canvas.drawCircle(head + Offset(w * 0.04, -h * 0.02), w * 0.035, _fill(p.ink.withValues(alpha: 0.9)));
  final beak = Path()
    ..moveTo(head.dx - w * 0.1, head.dy - h * 0.02)
    ..lineTo(head.dx - w * 0.3, head.dy + h * 0.05)
    ..lineTo(head.dx - w * 0.09, head.dy + h * 0.08)
    ..close();
  canvas.drawPath(beak, _fill(p.red));

  final wing = Path()
    ..moveTo(l + w * 0.42, t + h * 0.46)
    ..cubicTo(l + w * 0.64, t + h * 0.42, l + w * 0.7, t + h * 0.6, l + w * 0.5, t + h * 0.7);
  canvas.drawPath(wing, _stroke(p.green, w * 0.05));

  final tailRoot = Offset(l + w * 0.66, t + h * 0.68);
  for (final a in const [-0.3, 0.0, 0.3]) {
    canvas.drawLine(
      tailRoot,
      Offset(tailRoot.dx + cos(a) * w * 0.3, tailRoot.dy + sin(a) * h * 0.3 + h * 0.14),
      _stroke(p.red, w * 0.05),
    );
  }
  canvas.drawLine(Offset(l + w * 0.42, t + h * 0.82), Offset(l + w * 0.38, t + h * 0.93), _stroke(p.green, w * 0.04));
}

void _characters(Canvas canvas, Rect rect, int rank, InkPalette p) {
  final s = rect.deflate(_short(rect) * 0.08);
  final numeral = Rect.fromLTWH(s.left + s.width * 0.16, s.top + s.height * 0.02, s.width * 0.68, s.height * 0.42);
  _numeral(canvas, numeral, rank, p.ink);

  // The 萬 (wan) character, drawn in its simplified 万 form.
  final f = Rect.fromLTWH(s.left + s.width * 0.1, s.top + s.height * 0.52, s.width * 0.8, s.height * 0.46);
  final pen = _stroke(p.red, _short(f) * 0.11);
  canvas.drawLine(_at(f, 0.14, 0.26), _at(f, 0.86, 0.26), pen);
  final hook = Path()
    ..moveTo(_at(f, 0.72, 0.26).dx, _at(f, 0.72, 0.26).dy)
    ..lineTo(_at(f, 0.72, 0.64).dx, _at(f, 0.72, 0.64).dy)
    ..quadraticBezierTo(_at(f, 0.7, 0.84).dx, _at(f, 0.7, 0.84).dy, _at(f, 0.5, 0.84).dx, _at(f, 0.5, 0.84).dy);
  canvas.drawPath(hook, pen);
  final sweep = Path()
    ..moveTo(_at(f, 0.44, 0.26).dx, _at(f, 0.44, 0.26).dy)
    ..quadraticBezierTo(_at(f, 0.38, 0.6).dx, _at(f, 0.38, 0.6).dy, _at(f, 0.16, 0.88).dx, _at(f, 0.16, 0.88).dy);
  canvas.drawPath(sweep, pen);
}

/// Chinese numerals 一 to 九 drawn as brush strokes.
void _numeral(Canvas canvas, Rect b, int rank, Color color) {
  final pen = _stroke(color, _short(b) * 0.12);
  void line(double x1, double y1, double x2, double y2) => canvas.drawLine(_at(b, x1, y1), _at(b, x2, y2), pen);
  // A stroke starting at the first point, then quadratic curves (control, end).
  void curve(List<double> pts) {
    final path = Path()..moveTo(_at(b, pts[0], pts[1]).dx, _at(b, pts[0], pts[1]).dy);
    for (var i = 2; i + 3 < pts.length; i += 4) {
      final c = _at(b, pts[i], pts[i + 1]);
      final e = _at(b, pts[i + 2], pts[i + 3]);
      path.quadraticBezierTo(c.dx, c.dy, e.dx, e.dy);
    }
    canvas.drawPath(path, pen);
  }

  switch (rank) {
    case 1:
      line(0.12, 0.5, 0.88, 0.5);
    case 2:
      line(0.2, 0.33, 0.8, 0.33);
      line(0.1, 0.7, 0.9, 0.7);
    case 3:
      line(0.22, 0.22, 0.78, 0.22);
      line(0.3, 0.5, 0.7, 0.5);
      line(0.1, 0.78, 0.9, 0.78);
    case 4:
      final box = Path()
        ..moveTo(_at(b, 0.16, 0.18).dx, _at(b, 0.16, 0.18).dy)
        ..lineTo(_at(b, 0.84, 0.18).dx, _at(b, 0.84, 0.18).dy)
        ..lineTo(_at(b, 0.84, 0.82).dx, _at(b, 0.84, 0.82).dy)
        ..lineTo(_at(b, 0.16, 0.82).dx, _at(b, 0.16, 0.82).dy)
        ..close();
      canvas.drawPath(box, pen);
      curve([0.38, 0.28, 0.36, 0.56, 0.26, 0.62]);
      curve([0.62, 0.28, 0.64, 0.56, 0.74, 0.62]);
    case 5:
      line(0.16, 0.18, 0.84, 0.18);
      line(0.46, 0.18, 0.28, 0.54);
      line(0.28, 0.52, 0.7, 0.5);
      line(0.7, 0.5, 0.74, 0.8);
      line(0.1, 0.8, 0.9, 0.8);
    case 6:
      line(0.5, 0.08, 0.5, 0.22);
      line(0.12, 0.36, 0.88, 0.36);
      curve([0.36, 0.48, 0.3, 0.68, 0.14, 0.86]);
      curve([0.64, 0.48, 0.72, 0.68, 0.86, 0.86]);
    case 7:
      line(0.14, 0.36, 0.74, 0.3);
      curve([0.46, 0.12, 0.44, 0.6, 0.44, 0.7, 0.48, 0.8, 0.84, 0.78]);
    case 8:
      curve([0.4, 0.18, 0.32, 0.52, 0.12, 0.84]);
      curve([0.62, 0.18, 0.7, 0.52, 0.9, 0.84]);
    default:
      curve([0.32, 0.12, 0.22, 0.5, 0.18, 0.86]);
      final hook = Path()
        ..moveTo(_at(b, 0.14, 0.36).dx, _at(b, 0.14, 0.36).dy)
        ..lineTo(_at(b, 0.7, 0.32).dx, _at(b, 0.7, 0.32).dy)
        ..lineTo(_at(b, 0.72, 0.68).dx, _at(b, 0.72, 0.68).dy)
        ..quadraticBezierTo(_at(b, 0.74, 0.82).dx, _at(b, 0.74, 0.82).dy, _at(b, 0.88, 0.76).dx, _at(b, 0.88, 0.76).dy);
      canvas.drawPath(hook, pen);
  }
}

void _wind(Canvas canvas, Rect rect, int rank, InkPalette p) {
  final l = rect.deflate(_short(rect) * 0.08);
  final color = [p.red, p.green, p.blue, p.slate][rank];
  final center = Offset(l.center.dx, l.top + l.height * 0.4);
  final r = _short(l) * 0.44;
  canvas.drawCircle(center, r, _fill(color.withValues(alpha: 0.1)));
  canvas.drawCircle(center, r, _stroke(color, r * 0.1));

  final angle = const [0.0, pi / 2, pi, -pi / 2][rank];
  final tip = center + Offset(cos(angle), sin(angle)) * r * 0.88;
  final side = Offset(-sin(angle), cos(angle)) * r * 0.28;
  final arrow = Path()
    ..moveTo(tip.dx, tip.dy)
    ..lineTo(center.dx + side.dx, center.dy + side.dy)
    ..lineTo(center.dx - side.dx, center.dy - side.dy)
    ..close();
  canvas.drawPath(arrow, _fill(color.withValues(alpha: 0.28)));

  _label(canvas, windLetters[rank], center, r * 1.2, color, FontWeight.w800);
  _label(canvas, windCaptions[rank], Offset(l.center.dx, l.bottom - l.height * 0.08), l.height * 0.125,
      color.withValues(alpha: 0.8), FontWeight.w600);
}

void _dragon(Canvas canvas, Rect rect, int rank, InkPalette p) {
  final c = rect.deflate(_short(rect) * 0.1);
  final w = c.width, h = c.height;
  switch (rank) {
    case 0: // Red dragon: 中
      final pen = _stroke(p.red, min(w, h) * 0.13);
      final box = Rect.fromLTWH(c.left + w * 0.18, c.top + h * 0.28, w * 0.64, h * 0.42);
      canvas.drawRect(box, _fill(p.red.withValues(alpha: 0.1)));
      canvas.drawRect(box, pen);
      canvas.drawLine(_at(c, 0.5, 0.06), _at(c, 0.5, 0.94), pen);
    case 1: // Green dragon: a three-petal whorl
      final center = Offset(c.center.dx, c.center.dy + h * 0.04);
      final r = min(w, h) * 0.46;
      canvas.drawCircle(center, r, _stroke(p.green, r * 0.12));
      for (final a in const [-pi / 2, 0.5292036732051035, -3.6707963267948966]) {
        final dx = cos(a) * r, dy = sin(a) * r;
        final mid = Offset(center.dx + dx * 0.5, center.dy + dy * 0.5);
        final bulge = Offset(-sin(a) * r * 0.34, cos(a) * r * 0.34);
        final petal = Path()
          ..moveTo(center.dx, center.dy)
          ..quadraticBezierTo(mid.dx + bulge.dx, mid.dy + bulge.dy, center.dx + dx * 0.84, center.dy + dy * 0.84)
          ..quadraticBezierTo(mid.dx - bulge.dx, mid.dy - bulge.dy, center.dx, center.dy)
          ..close();
        canvas.drawPath(petal, _fill(p.green.withValues(alpha: 0.55)));
        canvas.drawPath(petal, _stroke(p.green, r * 0.08));
      }
      canvas.drawCircle(center, r * 0.13, _fill(p.green));
    default: // White dragon: a double frame
      final frame = Rect.fromCenter(center: c.center, width: w * 0.76, height: h * 0.8);
      canvas.drawRect(frame, _stroke(p.blue, w * 0.075));
      canvas.drawRect(frame.deflate(w * 0.11), _stroke(p.blue.withValues(alpha: 0.5), w * 0.038));
  }
}

void _flower(Canvas canvas, Rect rect, int rank, InkPalette p) {
  final g = rect.deflate(_short(rect) * 0.12);
  final cx = g.center.dx;
  final cy = g.center.dy + g.height * 0.03;
  final r = _short(g) * 0.5;
  switch (rank) {
    case 0: // Plum
      _blossom(canvas, Offset(cx, cy), r, 5, p.pink, p.gold, 1);
    case 1: // Orchid
      final base = g.bottom - g.height * 0.04;
      for (final o in const [-1.0, -0.4, 0.4, 1.0]) {
        final leaf = Path()
          ..moveTo(cx, base)
          ..quadraticBezierTo(cx + o * r * 0.95, cy - r * 0.15, cx + o * r * 1.1, g.top + g.height * (0.08 + o.abs() * 0.2));
        canvas.drawPath(leaf, _stroke(p.purple, r * 0.1));
      }
      _blossom(canvas, Offset(cx, cy - r * 0.05), r * 0.5, 5, p.purple, p.gold, 1);
    case 2: // Chrysanthemum
      _blossom(canvas, Offset(cx, cy), r, 12, p.gold, p.red, 0.92);
    default: // Bamboo
      final top = g.top + g.height * 0.16;
      for (final q in const [-0.3, 0.0, 0.3]) {
        canvas.drawLine(Offset(cx + q * r * 1.9, g.bottom), Offset(cx + q * r * 1.3, top), _stroke(p.green, r * 0.14));
      }
      final root = cy - r * 0.25;
      for (final a in const [-2.5, -0.6, 0.5]) {
        final leaf = Path()
          ..moveTo(cx, root)
          ..quadraticBezierTo(cx + cos(a) * r * 0.7, root + sin(a) * r * 0.7 - r * 0.3, cx + cos(a) * r * 1.25,
              root + sin(a) * r * 0.95);
        canvas.drawPath(leaf, _stroke(p.green, r * 0.11));
      }
  }
  _cornerNumber(canvas, rect, '${rank + 1}', p.gold);
}

void _season(Canvas canvas, Rect rect, int rank, InkPalette p) {
  final b = rect.deflate(_short(rect) * 0.14);
  final c = b.center;
  final r = _short(b) * 0.46;
  switch (rank) {
    case 0: // Spring: a sprouting stem
      canvas.drawLine(Offset(c.dx, b.bottom), Offset(c.dx, c.dy - r * 0.3), _stroke(p.green, r * 0.16));
      for (final side in const [-1.0, 1.0]) {
        final leaf = Path()
          ..moveTo(c.dx, c.dy + r * 0.1)
          ..quadraticBezierTo(c.dx + side * r * 1.05, c.dy - r * 0.1, c.dx + side * r * 0.35, c.dy - r * 0.85)
          ..quadraticBezierTo(c.dx + side * r * 0.2, c.dy - r * 0.2, c.dx, c.dy + r * 0.1)
          ..close();
        canvas.drawPath(leaf, _fill(p.green.withValues(alpha: 0.5)));
        canvas.drawPath(leaf, _stroke(p.green, r * 0.09));
      }
    case 1: // Summer: the sun
      canvas.drawCircle(c, r * 0.48, _fill(p.gold.withValues(alpha: 0.5)));
      canvas.drawCircle(c, r * 0.48, _stroke(p.gold, r * 0.11));
      for (var i = 0; i < 8; i++) {
        final a = i * pi / 4;
        final d = Offset(cos(a), sin(a)) * r;
        canvas.drawLine(c + d * 0.68, c + d, _stroke(p.gold, r * 0.12));
      }
    case 2: // Autumn: a falling leaf
      final x = c.dx - r * 0.08;
      final bottom = c.dy + r * 0.9;
      final leaf = Path()
        ..moveTo(x, bottom)
        ..quadraticBezierTo(c.dx - r * 1.05, c.dy, x, c.dy - r * 0.9)
        ..quadraticBezierTo(c.dx + r * 0.95, c.dy, x, bottom)
        ..close();
      canvas.drawPath(leaf, _fill(p.amber.withValues(alpha: 0.5)));
      canvas.drawPath(leaf, _stroke(p.rust, r * 0.09));
      canvas.drawLine(Offset(x, bottom), Offset(x, c.dy - r * 0.7), _stroke(p.rust, r * 0.07));
    default: // Winter: a snowflake
      final pen = _stroke(p.blue, r * 0.1);
      for (var i = 0; i < 6; i++) {
        final a = i * pi / 3;
        final ca = cos(a), sa = sin(a);
        canvas.drawLine(c, c + Offset(ca, sa) * r, pen);
        final o = c + Offset(ca, sa) * r * 0.6;
        canvas.drawLine(o, o + Offset(ca - sa, sa + ca) * r * 0.24, pen);
        canvas.drawLine(o, o + Offset(ca + sa, sa - ca) * r * 0.24, pen);
      }
  }
  _cornerNumber(canvas, rect, '${rank + 1}', p.blue);
}

// ---------------------------------------------------------------------------
// Minimal faces: a big glyph over a small suit mark.

(Color, String) _minimalLabel(TileFace face, InkPalette p) => switch (face.suit) {
      TileSuit.circles => (p.blue, '${face.rank}'),
      TileSuit.bamboo => (p.green, '${face.rank}'),
      TileSuit.characters => (p.red, '${face.rank}'),
      TileSuit.wind => ([p.red, p.green, p.blue, p.slate][face.rank], windLetters[face.rank]),
      TileSuit.dragon => ([p.red, p.green, p.blue][face.rank], dragonLetters[face.rank]),
      TileSuit.flower => (p.pink, '${face.rank + 1}'),
      TileSuit.season => (p.amber, '${face.rank + 1}'),
    };

void _paintMinimal(Canvas canvas, Rect rect, TileFace face, InkPalette p) {
  final s = rect.deflate(_short(rect) * 0.08);
  final (color, text) = _minimalLabel(face, p);
  final top = s.top + s.height * 0.02;
  final bottom = top + s.height * 0.6;
  final glyph = Rect.fromLTRB(s.left, top, s.right, bottom);
  final radius = s.width * 0.14;
  canvas.drawRRect(
    RRect.fromRectAndRadius(glyph.deflate(s.width * 0.02), Radius.circular(radius)),
    _fill(color.withValues(alpha: 0.12)),
  );
  _label(canvas, text, glyph.center, (bottom - top) * 0.82, color, FontWeight.w800);
  final mark = Rect.fromLTWH(s.left + s.width * 0.12, s.top + s.height * 0.68, s.width * 0.76, s.height * 0.26);
  _suitMark(canvas, mark, face, color.withValues(alpha: 0.85));
}

void _suitMark(Canvas canvas, Rect r, TileFace face, Color color) {
  final b = r.height;
  final c = r.center;
  switch (face.suit) {
    case TileSuit.circles:
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(Offset(r.left + r.width * (0.28 + i * 0.22), c.dy), b * 0.3, _stroke(color, b * 0.16));
      }
    case TileSuit.bamboo:
      for (var i = 0; i < 3; i++) {
        final x = r.left + r.width * (0.3 + i * 0.2);
        canvas.drawLine(Offset(x, r.top + b * 0.12), Offset(x, r.bottom - b * 0.12), _stroke(color, b * 0.2));
      }
    case TileSuit.characters:
      for (var i = 0; i < 3; i++) {
        final y = c.dy + (i - 1) * b * 0.28;
        final inset = r.width * (0.24 + (i == 1 ? 0.08 : 0));
        canvas.drawLine(Offset(r.left + inset, y), Offset(r.right - inset, y), _stroke(color, b * 0.15));
      }
    case TileSuit.wind:
      const dirs = [Offset(1, 0), Offset(0, 1), Offset(-1, 0), Offset(0, -1)];
      final d = dirs[face.rank];
      final tip = c + d * b * 0.42;
      final side = Offset(-d.dy, d.dx) * b * 0.3;
      final back = d * b * 0.2;
      final arrow = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(c.dx + side.dx - back.dx, c.dy + side.dy - back.dy)
        ..lineTo(c.dx - side.dx - back.dx, c.dy - side.dy - back.dy)
        ..close();
      canvas.drawPath(arrow, _fill(color));
    case TileSuit.dragon:
      switch (face.rank) {
        case 0:
          canvas.drawCircle(c, b * 0.36, _fill(color));
        case 1:
          final tri = Path()
            ..moveTo(c.dx, c.dy - b * 0.38)
            ..lineTo(c.dx + b * 0.38, c.dy + b * 0.3)
            ..lineTo(c.dx - b * 0.38, c.dy + b * 0.3)
            ..close();
          canvas.drawPath(tri, _fill(color));
        default:
          canvas.drawRect(Rect.fromCenter(center: c, width: b * 0.7, height: b * 0.7), _stroke(color, b * 0.16));
      }
    case TileSuit.flower:
      _blossom(canvas, c, b * 0.44, 5, color, color, 1);
    case TileSuit.season:
      for (var i = 0; i < 6; i++) {
        final a = i * pi / 3;
        canvas.drawLine(c, c + Offset(cos(a), sin(a)) * b * 0.4, _stroke(color, b * 0.14));
      }
  }
}
