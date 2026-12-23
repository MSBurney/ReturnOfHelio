# Return of Helio

A fast isometric platformer in the spirit of *Snake Rattle 'n' Roll*, *Sonic 3D Blast*, *SegaSonic the Hedgehog* and *Sonic Labyrinth*. Built with Godot 4.8 (Compatibility renderer).

The demo has four levels, a boss, two secret exits, a walkable world map, two-player co-op and a built-in level editor.

## Controls

Alone, you can use either set. In co-op, player 1 has the left set and player 2 the right one. Gamepads work too, and keys can be changed under Options > Controls.

| | Left set | Right set | Gamepad |
|---|---|---|---|
| Move | WASD | Arrow keys | Stick / D-pad |
| Jump, press again in the air to double jump or home in | J or Space | Z | A |
| Attack, hold to charge a blast | K | X | X or B |
| Dash (or Jump + Attack together) | L or Shift | C | RB or Y |
| Map | Tab or M | | Back |
| Pause | Esc or P | | Start |
| Player 2 joins or leaves | F2 | | |

## Secret character

On the title screen, before pressing start, enter **↑ ↑ ↓ ↓ ← → ← → B A** (arrow keys and letters, or a gamepad). Vixen joins, and *Hero* appears in the main menu to switch between her and Helio. She plays exactly like Helio. Once found she stays unlocked, even after New Game. Until then, the end credits give the code away.

- **Rename her:** `HEROES` in `scripts/core/game_state.gd`.
- **Change the code:** `SECRET_CODE` in `scripts/ui/title_screen.gd`, and the hint in `scripts/ui/demo_complete.gd`.
- **Change her look:** `VIXEN` (colors) and `vixen()` (shapes) in `tools/art/gen_sprites.py`.

## Level editor

Title screen > Level Editor. Pick something at the bottom and click to place it. Right-click erases.

- Click a placed object to change its settings, or drag it to move it.
- **R** turns ramps, conveyors, doors and enemies. **Q / E** set the height of new ground. **B** changes brush size.
- **F5** plays from the start, **F6** from the cursor. **Esc** returns to the editor.
- Doors pair up by number. Place two and they connect, in the same room or between rooms.
- Switches open gates and start platforms that share their channel number.
- A jump clears 1 block and a double jump clears 2. A gap of 3 cells is comfortable, 5 is the limit.
- *Menu > Check for Problems* finds missing starts, unpaired doors and missing keys.
- *Copy Share Code* turns a level into text that others can paste under *My Levels*.

Your levels are saved in `user://levels`. When the game is started from the Godot editor, the four campaign levels can be opened and saved in place as well (`data/levels/*.json`).

## Where things are

| Folder | Contents |
|---|---|
| `scripts/core` | Game state and saving, audio, input, transitions, base `Entity`, character puppets |
| `scripts/player`, `enemies`, `objects` | Everything that lives in a level |
| `scripts/level` | Level runtime, terrain drawing, file format, themes, object catalogue |
| `scripts/editor`, `scripts/ui` | Level editor, menus, HUD, world map |
| `data` | Levels, world map, `campaign.json` (level order and secret exits) |
| `tools` | Python scripts that generate the art, audio and the four levels |

**Add an object or enemy:** write a script that extends `Entity` or `Enemy` and add one entry to `scripts/level/object_db.gd`. It then appears in the editor and in levels. Enemy scripts also need their name in `ENEMY_SCRIPTS`.

**Add a level:** build it in the editor, put the file in `data/levels` and add it to `data/campaign.json`.

**Change art or sound:** edit the files in `assets` directly, or change a generator and run it again (needs `numpy`, `pillow` and `soundfile`). Generators overwrite their output, including `tools/levels/build.py`, which rewrites the four campaign levels.

## Export for itch.io

1. In Godot: Editor > Manage Export Templates, and install the templates for your version.
2. Project > Export > Web > Export Project, into `build/web`.
3. Zip the contents of `build/web`, upload it to itch.io and tick "This file will be played in the browser". Thread support is off, so no special settings are needed. A viewport of 1278 x 720 fits.
