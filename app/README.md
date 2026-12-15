# Mahjongg (Flutter)

Mahjong solitaire: nine boards, five tile sets, and every deal guaranteed solvable.
This is the Flutter source for the game; the compiled web build lives in the repo root.

## Build for Windows

Needs the Flutter SDK and Visual Studio 2022 (or Build Tools) with the
"Desktop development with C++" workload.

```
flutter build windows --release
```

The app is written to `build\windows\x64\runner\Release\`. Ship that whole
folder (`Mahjongg.exe`, `flutter_windows.dll` and `data\`).

Settings and best times are saved to `%APPDATA%\Mahjongg\settings.json`.

## Layout

- `lib/models.dart` – tiles, board positions and the nine layouts
- `lib/game.dart` – free-tile rules, matching, undo, hints and the solvable deal generator
- `lib/tile_sets.dart` – tile sets and backdrops
- `lib/tile_art.dart` – vector artwork for every tile face
- `lib/board.dart` – board rendering, animations and hit testing
- `lib/game_screen.dart`, `lib/widgets.dart` – the game screen, dialogs and settings sheet

`flutter test` checks that every board deals a solvable game.
