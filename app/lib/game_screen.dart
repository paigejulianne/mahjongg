import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'board.dart';
import 'game.dart';
import 'models.dart';
import 'settings.dart';
import 'tile_sets.dart';
import 'widgets.dart';

const _helpLines = [
  'Clear the board by removing matching pairs of tiles.',
  'A tile can only be taken when nothing rests on top of it and either its left or its right long side is clear.',
  'Tiles match when they show the same face. The four flowers match each other, and so do the four seasons.',
  'Every deal is generated so that at least one full solution exists — but you can still play into a dead end, so shuffle or undo when you run out of moves.',
  '',
  'Keys:  N new game   U undo   H hint   S shuffle   Esc deselect',
];

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  BoardLayout _layout = layoutNamed(null);
  late Game _game;
  TileSet _tileSet = tileSets.first;
  Backdrop _backdrop = backdrops.first;
  bool _dimBlocked = false;
  Map<String, int> _bests = {};
  Settings? _settings;

  int? _selected;
  Set<int> _hinted = {};
  Set<int> _removing = {};
  int? _shaking;
  bool _won = false;

  final _clock = Stopwatch();
  Timer? _ticker;

  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 850));
  late final _removal = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  Color get _panel => Color.lerp(_backdrop.center, Colors.black, 0.35)!;

  @override
  void initState() {
    super.initState();
    _game = Game(_layout);
    _restartClock();
    _loadSettings();
    _removal.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finishRemoval();
    });
    _shake.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) setState(() => _shaking = null);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _pulse.dispose();
    _removal.dispose();
    _shake.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final settings = await Settings.load();
    if (!mounted) return;
    final saved = layoutNamed(settings.getString('layout'));
    setState(() {
      _settings = settings;
      _dimBlocked = settings.getBool('dimBlocked') ?? false;
      _tileSet = tileSetNamed(settings.getString('tileSet'));
      _backdrop = backdropNamed(settings.getString('backdrop'));
      _bests = {
        for (final l in layouts)
          if (settings.getInt('best_${l.name}') != null) l.name: settings.getInt('best_${l.name}')!,
      };
      // Switch to the last board played, unless a game is already under way.
      if (saved.name != _layout.name && _game.history.isEmpty) {
        _layout = saved;
        _game = Game(saved);
      }
    });
    _restartClock();
  }

  void _restartClock() {
    _clock
      ..reset()
      ..start();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  int get _elapsedSeconds => _clock.elapsed.inSeconds;

  void _newGame([BoardLayout? layout]) {
    setState(() {
      _layout = layout ?? _layout;
      _game = Game(_layout);
      _selected = null;
      _hinted = {};
      _removing = {};
      _shaking = null;
      _won = false;
    });
    _pulse.reset();
    _restartClock();
    _settings?.set('layout', _layout.name);
  }

  void _onTileTap(BoardTile tile) {
    if (_won) return;
    setState(() => _hinted = {});
    _pulse.reset();
    if (!_game.isFree(tile)) {
      _shakeTile(tile);
      return;
    }
    if (_selected == tile.id) {
      setState(() => _selected = null);
      _pulse.reset();
      return;
    }
    final previous = _selected == null ? null : _game.tiles[_selected!];
    if (previous == null || !_game.canMatch(previous, tile)) {
      if (previous != null && previous.face.matchKey != tile.face.matchKey) _shakeTile(tile);
      setState(() => _selected = tile.id);
      _pulse.repeat(reverse: true);
      return;
    }
    if (_removal.isAnimating) _finishRemoval();
    _game.match(previous, tile);
    setState(() {
      _removing = {previous.id, tile.id};
      _selected = null;
    });
    _pulse.reset();
    _removal.forward(from: 0);
  }

  void _shakeTile(BoardTile tile) {
    setState(() => _shaking = tile.id);
    _shake.forward(from: 0);
  }

  void _finishRemoval() {
    if (_removing.isEmpty || !mounted) return;
    setState(() => _removing = {});
    if (_game.tilesLeft == 0) {
      _clock.stop();
      _ticker?.cancel();
      setState(() => _won = true);
      _recordBest();
      WidgetsBinding.instance.addPostFrameCallback((_) => _showWin());
    } else if (_game.findPair() == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showStuck());
    }
  }

  void _recordBest() {
    final seconds = _elapsedSeconds;
    final best = _bests[_layout.name];
    if (best != null && best <= seconds) return;
    setState(() => _bests = {..._bests, _layout.name: seconds});
    _settings?.set('best_${_layout.name}', seconds);
  }

  void _undo() {
    if (_won || _game.history.isEmpty) return;
    if (_removal.isAnimating) _finishRemoval();
    setState(() {
      _game.undo();
      _selected = null;
      _hinted = {};
    });
    _pulse.reset();
  }

  void _hint() {
    if (_won) return;
    final pair = _game.findPair();
    if (pair == null) {
      _toast('No moves left — try a shuffle.');
      return;
    }
    _game.hintsUsed++;
    setState(() {
      _hinted = {pair.$1.id, pair.$2.id};
      _selected = null;
    });
    _pulse.repeat(reverse: true);
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => _hinted = {});
      if (_selected == null) _pulse.reset();
    });
  }

  void _shuffle() {
    if (_won) return;
    if (_removal.isAnimating) _finishRemoval();
    final shuffled = _game.shuffle();
    setState(() {
      _selected = null;
      _hinted = {};
    });
    _pulse.reset();
    _toast(shuffled ? 'Shuffled into a fresh solvable board. Undo history was cleared.' : 'Nothing left to shuffle.');
  }

  void _deselect() {
    if (_selected == null) return;
    setState(() => _selected = null);
    _pulse.reset();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: _panel,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        width: 420,
      ));
  }

  TileVisual _visualFor(BoardTile tile) {
    final removing = _removing.contains(tile.id);
    return TileVisual(
      selected: _selected == tile.id,
      hinted: _hinted.contains(tile.id),
      shaking: _shaking == tile.id,
      dimmed: _dimBlocked && !removing && !_game.isFree(tile),
      removal: removing ? _removal.value : (tile.removed ? 1 : 0),
    );
  }

  // -------------------------------------------------------------------------
  // Dialogs and sheets

  Future<void> _showWin() async {
    if (!mounted) return;
    final seconds = _elapsedSeconds;
    final best = _bests[_layout.name];
    final newBest = best != null && best >= seconds;
    await showDialog<void>(
      context: context,
      builder: (context) => InfoDialog(
        background: _panel,
        title: 'Board cleared',
        icon: Icons.emoji_events_rounded,
        accent: const Color(0xFFFFC107),
        lines: [
          '${_layout.name} · ${_layout.difficulty.label}',
          'Time: ${formatDuration(Duration(seconds: seconds))}',
          if (newBest)
            'A new best time for this board.'
          else if (best != null)
            'Best: ${formatDuration(Duration(seconds: best))}',
          'Hints used: ${_game.hintsUsed}   Shuffles: ${_game.shuffles}',
        ],
        actions: [
          DialogAction('Another board', () {
            Navigator.of(context).pop();
            _chooseBoard();
          }),
          DialogAction('Play again', () {
            Navigator.of(context).pop();
            _newGame();
          }, primary: true),
        ],
      ),
    );
  }

  Future<void> _showStuck() async {
    if (!mounted || _won) return;
    await showDialog<void>(
      context: context,
      builder: (context) => InfoDialog(
        background: _panel,
        title: 'No moves left',
        icon: Icons.block_rounded,
        accent: const Color(0xFFEF5350),
        lines: [
          'Every remaining pair is blocked.',
          '${_game.tilesLeft} tiles are still on the board.',
          'Shuffle to redeal them into a solvable board, or undo a move.',
        ],
        actions: [
          DialogAction('Undo', () {
            Navigator.of(context).pop();
            _undo();
          }),
          DialogAction('Shuffle', () {
            Navigator.of(context).pop();
            _shuffle();
          }, primary: true),
        ],
      ),
    );
  }

  Future<void> _showHelp() async {
    await showDialog<void>(
      context: context,
      builder: (context) => InfoDialog(
        background: _panel,
        title: 'How to play',
        icon: Icons.help_outline_rounded,
        accent: const Color(0xFF4DD0E1),
        lines: _helpLines,
        actions: [DialogAction('Got it', () => Navigator.of(context).pop(), primary: true)],
      ),
    );
  }

  Future<void> _chooseBoard() async {
    final chosen = await showDialog<BoardLayout>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: _panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620, maxHeight: 640),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Row(children: [
                  Icon(Icons.grid_view_rounded, color: cream),
                  SizedBox(width: 10),
                  Text('Choose a board', style: TextStyle(color: cream, fontSize: 19, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 4),
                Text(
                  'Every board uses all 144 tiles and is always dealt solvable.',
                  style: TextStyle(color: cream.withValues(alpha: 0.6)),
                ),
                for (final difficulty in Difficulty.values) ...[
                  const SizedBox(height: 18),
                  SectionLabel(difficulty.label, color: difficulty.color),
                  const SizedBox(height: 8),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    for (final layout in layouts.where((l) => l.difficulty == difficulty))
                      BoardCard(
                        layout,
                        selected: layout.name == _layout.name,
                        best: _bests[layout.name],
                        onTap: () => Navigator.of(context).pop(layout),
                      ),
                  ]),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (chosen != null) _newGame(chosen);
  }

  Future<void> _showAppearance() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      builder: (context) => StatefulBuilder(builder: (context, setSheetState) {
        void apply(VoidCallback change) {
          change();
          setSheetState(() {});
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  const Icon(Icons.palette_outlined, color: cream),
                  const SizedBox(width: 10),
                  const Text('Appearance',
                      style: TextStyle(color: cream, fontSize: 19, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: cream),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ]),
                const SizedBox(height: 6),
                const SectionLabel('Tile set'),
                const SizedBox(height: 10),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final set in tileSets)
                    TileSetCard(
                      set,
                      selected: set.name == _tileSet.name,
                      onTap: () => apply(() => _setTileSet(set)),
                    ),
                ]),
                const SizedBox(height: 22),
                const SectionLabel('Backdrop'),
                const SizedBox(height: 10),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final b in backdrops)
                    BackdropSwatch(
                      b,
                      selected: b.name == _backdrop.name,
                      onTap: () => apply(() => _setBackdrop(b)),
                    ),
                ]),
                const SizedBox(height: 14),
                SwitchListTile(
                  value: _dimBlocked,
                  onChanged: (v) => apply(() => _setDimBlocked(v)),
                  activeThumbColor: _tileSet.selected,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Dim blocked tiles', style: TextStyle(color: cream)),
                  subtitle: Text(
                    'Shade every tile that cannot be taken right now',
                    style: TextStyle(color: cream.withValues(alpha: 0.6)),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  void _setTileSet(TileSet set) {
    setState(() => _tileSet = set);
    _settings?.set('tileSet', set.name);
  }

  void _setBackdrop(Backdrop b) {
    setState(() => _backdrop = b);
    _settings?.set('backdrop', b.name);
  }

  void _setDimBlocked(bool v) {
    setState(() => _dimBlocked = v);
    _settings?.set('dimBlocked', v);
  }

  // -------------------------------------------------------------------------
  // Layout

  @override
  Widget build(BuildContext context) {
    final movesOpen = _game.movesOpen;
    final narrow = MediaQuery.sizeOf(context).width < 780;
    final pad = narrow ? 6.0 : 18.0;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN): _newGame,
        const SingleActivator(LogicalKeyboardKey.keyU): _undo,
        const SingleActivator(LogicalKeyboardKey.keyH): _hint,
        const SingleActivator(LogicalKeyboardKey.keyS): _shuffle,
        const SingleActivator(LogicalKeyboardKey.escape): _deselect,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.3),
                radius: 1.15,
                colors: [_backdrop.center, _backdrop.edge],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _topBar(narrow),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(pad, 8, pad, 8),
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_pulse, _removal, _shake]),
                        builder: (context, _) => BoardView(
                          game: _game,
                          tileSet: _tileSet,
                          visualFor: _visualFor,
                          onTileTap: _onTileTap,
                          onEmptyTap: _deselect,
                          pulse: _pulse.value,
                          shake: _shake.value,
                        ),
                      ),
                    ),
                  ),
                  _statsBar(narrow, movesOpen),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _actionButtons() => [
        ActionButton(Icons.undo_rounded, 'Undo', _game.history.isEmpty || _won ? null : _undo),
        ActionButton(Icons.lightbulb_outline_rounded, 'Hint', _won ? null : _hint),
        ActionButton(Icons.shuffle_rounded, 'Shuffle', _won ? null : _shuffle),
        ActionButton(Icons.refresh_rounded, 'New', _newGame),
      ];

  Widget _topBar(bool narrow) {
    return Padding(
      padding: EdgeInsets.fromLTRB(narrow ? 10 : 20, 10, narrow ? 6 : 16, 6),
      child: Row(
        children: [
          if (!narrow) ...[const AppLogo(), const SizedBox(width: 14)],
          Flexible(child: LayoutChip(_layout, onTap: _chooseBoard)),
          const Spacer(),
          if (!narrow) ..._actionButtons(),
          IconButton(
            icon: const Icon(Icons.palette_outlined, color: cream),
            tooltip: 'Tiles and backdrop',
            onPressed: _showAppearance,
          ),
          IconButton(
            icon: const Icon(Icons.help_outline_rounded, color: cream),
            tooltip: 'How to play',
            onPressed: _showHelp,
          ),
        ],
      ),
    );
  }

  Widget _statsBar(bool narrow, int movesOpen) {
    final best = _bests[_layout.name];
    final left = _game.tilesLeft;
    return Container(
      margin: EdgeInsets.fromLTRB(narrow ? 10 : 20, 0, narrow ? 10 : 20, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: _panel.withValues(alpha: 0.86),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: narrow ? 16 : 30,
            runSpacing: 8,
            children: [
              Stat('Time', formatDuration(Duration(seconds: _elapsedSeconds))),
              Stat('Tiles left', '$left'),
              Stat('Pairs', '${left ~/ 2}'),
              Stat('Moves open', '$movesOpen', alert: movesOpen == 0 && left > 0),
              if (best != null) Stat('Best', formatDuration(Duration(seconds: best))),
            ],
          ),
          if (narrow) ...[
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.center, runSpacing: 4, children: _actionButtons()),
          ],
        ],
      ),
    );
  }
}
