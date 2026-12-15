import 'package:flutter/material.dart';

/// Pigments used to draw tile faces.
class InkPalette {
  const InkPalette({
    required this.ink,
    required this.red,
    required this.green,
    required this.blue,
    required this.gold,
    required this.purple,
    required this.pink,
    required this.slate,
    required this.amber,
    required this.rust,
  });

  final Color ink;
  final Color red;
  final Color green;
  final Color blue;
  final Color gold;
  final Color purple;
  final Color pink;
  final Color slate;
  final Color amber;
  final Color rust;
}

enum TileArtStyle { traditional, minimal }

class TileSet {
  const TileSet({
    required this.name,
    required this.description,
    required this.style,
    required this.palette,
    required this.faceTop,
    required this.faceBottom,
    required this.sideTop,
    required this.sideBottom,
    required this.border,
    required this.selected,
    required this.hint,
  });

  final String name;
  final String description;
  final TileArtStyle style;
  final InkPalette palette;
  final Color faceTop;
  final Color faceBottom;
  final Color sideTop;
  final Color sideBottom;
  final Color border;
  final Color selected;
  final Color hint;
}

class Backdrop {
  const Backdrop(this.name, this.center, this.edge);

  final String name;
  final Color center;
  final Color edge;
}

const tileSets = <TileSet>[
  TileSet(
    name: 'Ivory',
    description: 'Traditional faces on bone-white tiles',
    style: TileArtStyle.traditional,
    palette: InkPalette(
      ink: Color(0xFF23262B),
      red: Color(0xFFB3261E),
      green: Color(0xFF17703C),
      blue: Color(0xFF1E4FA8),
      gold: Color(0xFFB8860B),
      purple: Color(0xFF6B3FA0),
      pink: Color(0xFFC94F7C),
      slate: Color(0xFF3B4552),
      amber: Color(0xFFD97706),
      rust: Color(0xFF9A4A08),
    ),
    faceTop: Color(0xFFFFFCF2),
    faceBottom: Color(0xFFEADDBD),
    sideTop: Color(0xFFDCC8A0),
    sideBottom: Color(0xFFB0925F),
    border: Color(0xFFAD9463),
    selected: Color(0xFFFFB300),
    hint: Color(0xFF4DD0E1),
  ),
  TileSet(
    name: 'Jade',
    description: 'Traditional faces carved into green stone',
    style: TileArtStyle.traditional,
    palette: InkPalette(
      ink: Color(0xFFFBF3DE),
      red: Color(0xFFFF8A80),
      green: Color(0xFFB9F6CA),
      blue: Color(0xFF9FD3FF),
      gold: Color(0xFFFFD97D),
      purple: Color(0xFFD7BBFF),
      pink: Color(0xFFFFB3D1),
      slate: Color(0xFFE3EAF2),
      amber: Color(0xFFFFC46B),
      rust: Color(0xFFFFE0A8),
    ),
    faceTop: Color(0xFF2E6B54),
    faceBottom: Color(0xFF17453A),
    sideTop: Color(0xFF17493A),
    sideBottom: Color(0xFF0B2A24),
    border: Color(0xFF0D3229),
    selected: Color(0xFFFFD54F),
    hint: Color(0xFF80FFEA),
  ),
  TileSet(
    name: 'Rosewood',
    description: 'Traditional faces inlaid in dark wood',
    style: TileArtStyle.traditional,
    palette: InkPalette(
      ink: Color(0xFFF6E7C8),
      red: Color(0xFFFF9A8B),
      green: Color(0xFF9FE0A8),
      blue: Color(0xFF9EC7F0),
      gold: Color(0xFFFFD277),
      purple: Color(0xFFCDB4F0),
      pink: Color(0xFFF7AEC6),
      slate: Color(0xFFEADCC0),
      amber: Color(0xFFFFC46B),
      rust: Color(0xFFFFDFA6),
    ),
    faceTop: Color(0xFF7B4A2D),
    faceBottom: Color(0xFF4E2C1A),
    sideTop: Color(0xFF4A2A19),
    sideBottom: Color(0xFF2B160C),
    border: Color(0xFF321A0F),
    selected: Color(0xFFFFC107),
    hint: Color(0xFF66D9E8),
  ),
  TileSet(
    name: 'Modern',
    description: 'Flat glyphs and bold suit colours',
    style: TileArtStyle.minimal,
    palette: InkPalette(
      ink: Color(0xFF161A20),
      red: Color(0xFFE02020),
      green: Color(0xFF00A05A),
      blue: Color(0xFF1565FF),
      gold: Color(0xFFE0A008),
      purple: Color(0xFF7C3AED),
      pink: Color(0xFFEC4899),
      slate: Color(0xFF334155),
      amber: Color(0xFFF97316),
      rust: Color(0xFFC2410C),
    ),
    faceTop: Color(0xFFFFFFFF),
    faceBottom: Color(0xFFE9EDF3),
    sideTop: Color(0xFFCFD6E0),
    sideBottom: Color(0xFF98A3B3),
    border: Color(0xFF9AA5B4),
    selected: Color(0xFFFFB300),
    hint: Color(0xFF00BCD4),
  ),
  TileSet(
    name: 'Midnight',
    description: 'Neon glyphs on slate tiles',
    style: TileArtStyle.minimal,
    palette: InkPalette(
      ink: Color(0xFFE8F4FF),
      red: Color(0xFFFF4D6D),
      green: Color(0xFF39FF9E),
      blue: Color(0xFF4CC9FF),
      gold: Color(0xFFFFD447),
      purple: Color(0xFFC77DFF),
      pink: Color(0xFFFF7AC6),
      slate: Color(0xFFA8C0D6),
      amber: Color(0xFFFFA94D),
      rust: Color(0xFFFFCB8A),
    ),
    faceTop: Color(0xFF2A3444),
    faceBottom: Color(0xFF161D28),
    sideTop: Color(0xFF161D28),
    sideBottom: Color(0xFF080C12),
    border: Color(0xFF0B1119),
    selected: Color(0xFFFFD447),
    hint: Color(0xFF4CC9FF),
  ),
];

const backdrops = <Backdrop>[
  Backdrop('Emerald', Color(0xFF14432E), Color(0xFF07211A)),
  Backdrop('Sapphire', Color(0xFF17325C), Color(0xFF081428)),
  Backdrop('Burgundy', Color(0xFF5A1B27), Color(0xFF250910)),
  Backdrop('Charcoal', Color(0xFF34383F), Color(0xFF14161A)),
  Backdrop('Teal', Color(0xFF10484C), Color(0xFF052124)),
  Backdrop('Plum', Color(0xFF43265C), Color(0xFF1B0F27)),
  Backdrop('Sand', Color(0xFF7A6039), Color(0xFF33280F)),
  Backdrop('Ink', Color(0xFF1B2430), Color(0xFF05080D)),
];

TileSet tileSetNamed(String? name) =>
    tileSets.firstWhere((s) => s.name == name, orElse: () => tileSets.first);

Backdrop backdropNamed(String? name) =>
    backdrops.firstWhere((b) => b.name == name, orElse: () => backdrops.first);
