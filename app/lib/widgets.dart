import 'package:flutter/material.dart';

import 'board.dart';
import 'models.dart';
import 'tile_sets.dart';

const cream = Color(0xFFF3E9D2);

String formatDuration(Duration d) {
  final minutes = d.inMinutes;
  final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
  if (minutes >= 60) return '${d.inHours}:${(minutes % 60).toString().padLeft(2, '0')}:$seconds';
  return '$minutes:$seconds';
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 26,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.4), offset: const Offset(2, 3), blurRadius: 6)],
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFCF2), Color(0xFFE5D6B0)],
            ),
          ),
          child: const Icon(Icons.spa_rounded, size: 17, color: Color(0xFFB3261E)),
        ),
        const SizedBox(width: 10),
        const Text(
          'Mahjongg',
          style: TextStyle(color: cream, fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: 0.4),
        ),
      ],
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: color ?? cream.withValues(alpha: 0.65),
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.4,
      ),
    );
  }
}

/// The current board name and difficulty; tap to choose another board.
class LayoutChip extends StatelessWidget {
  const LayoutChip(this.layout, {super.key, required this.onTap});

  final BoardLayout layout;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = layout.difficulty.color;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 7, 6, 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                layout.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: cream, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(6)),
              child: Text(
                layout.difficulty.label,
                style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
            const Icon(Icons.arrow_drop_down_rounded, color: cream),
          ],
        ),
      ),
    );
  }
}

class ActionButton extends StatelessWidget {
  const ActionButton(this.icon, this.label, this.onPressed, {super.key});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: TextButton.styleFrom(
          backgroundColor: Colors.white.withValues(alpha: 0.07),
          foregroundColor: cream,
          disabledForegroundColor: cream.withValues(alpha: 0.3),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

class Stat extends StatelessWidget {
  const Stat(this.label, this.value, {super.key, this.alert = false});

  final String label;
  final String value;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: cream.withValues(alpha: 0.55),
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: alert ? const Color(0xFFEF5350) : cream,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class BoardCard extends StatelessWidget {
  const BoardCard(this.layout, {super.key, required this.selected, required this.best, required this.onTap});

  final BoardLayout layout;
  final bool selected;
  final int? best;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = layout.difficulty.color;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 250,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: selected ? 0.14 : 0.06),
          border: Border.all(
            color: selected ? color : Colors.white.withValues(alpha: 0.1),
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Expanded(
                child: Text(layout.name,
                    style: const TextStyle(color: cream, fontSize: 15, fontWeight: FontWeight.w700)),
              ),
              if (selected) Icon(Icons.check_circle_rounded, color: color, size: 17),
            ]),
            const SizedBox(height: 4),
            Text(
              layout.description,
              style: TextStyle(color: cream.withValues(alpha: 0.62), fontSize: 12, height: 1.3),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Text('${layout.layers} layers', style: TextStyle(color: cream.withValues(alpha: 0.45), fontSize: 11)),
              if (best != null)
                Text(
                  '  ·  best ${formatDuration(Duration(seconds: best!))}',
                  style: TextStyle(color: color.withValues(alpha: 0.9), fontSize: 11, fontWeight: FontWeight.w600),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}

class TileSetCard extends StatelessWidget {
  const TileSetCard(this.set, {super.key, required this.selected, required this.onTap});

  final TileSet set;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 216,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: selected ? 0.14 : 0.05),
          border: Border.all(
            color: selected ? set.selected : Colors.white.withValues(alpha: 0.1),
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            TileSetPreview(set),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text(set.name, style: const TextStyle(color: cream, fontWeight: FontWeight.w700))),
              if (selected) Icon(Icons.check_circle_rounded, color: set.selected, size: 16),
            ]),
            Text(
              set.description,
              style: TextStyle(color: cream.withValues(alpha: 0.6), fontSize: 11, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}

class BackdropSwatch extends StatelessWidget {
  const BackdropSwatch(this.backdrop, {super.key, required this.selected, required this.onTap});

  final Backdrop backdrop;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: backdrop.name,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 42,
              decoration: BoxDecoration(
                border: Border.all(
                  color: selected ? cream : Colors.white.withValues(alpha: 0.18),
                  width: selected ? 2.5 : 1,
                ),
                borderRadius: BorderRadius.circular(10),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [backdrop.center, backdrop.edge],
                ),
              ),
              child: selected ? const Icon(Icons.check_rounded, size: 18, color: cream) : null,
            ),
            const SizedBox(height: 4),
            Text(
              backdrop.name,
              style: TextStyle(color: cream.withValues(alpha: selected ? 0.95 : 0.6), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class DialogAction {
  const DialogAction(this.label, this.onPressed, {this.primary = false});

  final String label;
  final VoidCallback onPressed;
  final bool primary;
}

/// The win, stuck and help dialogs.
class InfoDialog extends StatelessWidget {
  const InfoDialog({
    super.key,
    required this.background,
    required this.title,
    required this.icon,
    required this.accent,
    required this.lines,
    required this.actions,
  });

  final Color background;
  final String title;
  final IconData icon;
  final Color accent;
  final List<String> lines;
  final List<DialogAction> actions;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(children: [
        Icon(icon, color: accent),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: const TextStyle(color: cream))),
      ]),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(line, style: TextStyle(color: cream.withValues(alpha: 0.85), height: 1.4)),
              ),
          ],
        ),
      ),
      actions: [
        for (final a in actions)
          a.primary
              ? FilledButton(
                  onPressed: a.onPressed,
                  style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: const Color(0xFF10241C)),
                  child: Text(a.label),
                )
              : TextButton(
                  onPressed: a.onPressed,
                  style: TextButton.styleFrom(foregroundColor: cream),
                  child: Text(a.label),
                ),
      ],
    );
  }
}
