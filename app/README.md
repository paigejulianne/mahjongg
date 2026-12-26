# Mahjongg (Flutter)

Mahjong solitaire: nine boards, five tile sets, and every deal guaranteed solvable.
This is the Flutter source for the game; the compiled web build lives in the repo root.

## Layout

- `lib/models.dart` – tiles, board positions and the nine layouts
- `lib/game.dart` – free-tile rules, matching, undo, hints and the solvable deal generator
- `lib/tile_sets.dart` – tile sets and backdrops
- `lib/tile_art.dart` – vector artwork for every tile face
- `lib/board.dart` – board rendering, animations and hit testing
- `lib/game_screen.dart`, `lib/widgets.dart` – the game screen, dialogs and settings sheet

`flutter test` checks that every board deals a solvable game.
