# Return of Helio

A fast isometric platformer in the spirit of *Snake Rattle 'n' Roll*, *Sonic 3D Blast*, *SegaSonic the Hedgehog* and *Sonic Labyrinth*. Built with Godot 4.8 (Compatibility renderer).

The demo has four levels, a flying level, two bosses, two secret exits, a walkable world map, three turn-based battles, two-player co-op and a built-in level editor.

**Working on this project, or helping someone who is? Read [documents/PROJECT_STATE.md](documents/PROJECT_STATE.md) first.** It explains the goals, the decisions so far, and what is outdated in the older design documents.

## Controls

Alone, you can use either set. In co-op, player 1 has the left set and player 2 the right one. Gamepads work too, and keys can be changed under Options > Controls. *How to Play* in the title, map and pause menus shows all controls.

| | Left set | Right set | Gamepad |
|---|---|---|---|
| Move | WASD | Arrow keys | Stick / D-pad |
| Jump, press again in the air to double jump or home in | J or Space | Z | A |
| Attack, hold to charge a blast | K | X | X or B |
| Dash (or Jump + Attack together), once per jump in the air | L or Shift | C | RB or Y |
| Map | Tab or M | | Back |
| Pause | Esc or P | | Start |
| Player 2 joins or leaves | F2 | | Start, then *Player 2 Joins* |
| Battles: previous / next party member | Q / E, also Page Up / Page Down or Tab | | LB / RB |
| Battles: map view on / off | M or V | | Y or Back |

- **Co-op slingshot:** run apart until the band between you is stretched and clicks, then one of you lets go of the direction. That one is shot past the other.
- **Ice blocks:** Phocid's ice freezes most enemies for a few seconds. Push them, stand on them, use them on floor switches, or let them float on water as a stepping stone. Punches, dashes and fire break them.
- **Bolted crates** only break when a hero is shot into them with the slingshot, so they need two players.
- **Every 100 coins** give an extra life. The count carries over from level to level.
- **Hidden things show through walls** as dotted, colored outlines: enemies and hazards, treasure, doors and switches each have their own color. Turn it off with *Options > See Through Walls*.

## Difficulty

New Game asks for Easy, Normal or Hard. It sets the levels and the battles, and both can be changed separately later under *Options > Difficulty*.

| | Hearts | Lives | Falling | Safe time after a hit | Breath under water |
|---|---|---|---|---|---|
| Easy | 5 | Endless | Does not hurt | 2.0 s | 4.0 s |
| Normal | 3 | 5 | Costs a heart | 1.1 s | 2.0 s |
| Hard | 2 | 5 | Costs a heart | 0.8 s | 1.5 s |

*No Damage in Levels* is for looking around without any risk. After a game over you can also continue on Easy. The numbers are in `DIFFICULTY` in `scripts/core/game_state.gd`.

Coins, hearts, keys and other pickups fly to a hero who comes within about three cells. The hero never turns when punching, but the fists are bigger than they look and lean a little toward an enemy the hero is already facing.

## Telling heights apart

- **White salt on a ledge:** you can jump up there. **Purple nightweed:** too high, find another way. As the Serpent you jump higher, so more ledges turn white.
- Ground below the heroes lies in the shade, higher ground in the light. Turn that off with *Options > Shade by Height*.
- In the flying level, nightweed grows around everything that is too tall to fly over.

## Omoa Skies: the flying level

A new game begins with it: Lien flies to Fort Omoa in dragon form. Afterwards it is a stop on the world map, south-west of Higuera Hills, and can be flown again for a better score.

- **Hold Attack** to shoot. **Dash** dodges, even through shots. **Jump** lets a big wave go when the blue bar is full.
- The dotted line shows where shots go. A red cross marks a wall in the way.
- With two players, or after **F2**, player 2 flies as Happyday.
- Falling costs no lives. The first time, *Skip Flight* in the pause menu goes on with the story.
- **Change the level:** `data/flights/omoa_skies.json`. The top of `scripts/flight/flight.gd` explains the format. Its place on the map is under `flights` in `data/campaign.json`.

## Secret character

On the title screen, before pressing start, enter **↑ ↑ ↓ ↓ ← → ← → B A** (arrow keys and letters, or a gamepad). Tiera Vulpes joins, and *Hero* appears in the main menu to switch between her and Helio. She plays exactly like Helio. Once found she stays unlocked, even after New Game. Until then, the end credits give the code away.

- **Change her name:** `HEROES` (short, for menus) and `SECRET_HERO_NAME` (full) in `scripts/core/game_state.gd`. Files and saves still call her `vixen`.
- **Change the code:** `SECRET_CODE` in `scripts/ui/title_screen.gd`, and the hint in `scripts/ui/demo_complete.gd`.
- **Change her look:** `VIXEN` (colors) and `vixen()` (shapes) in `tools/art/gen_sprites.py`.

## Controls in texts

No text names a key or button itself. Write `{jump}` and the game shows both, for example **J/Ⓐ**, with the player's own key and the labels of the gamepad in use (Xbox, PlayStation or Nintendo).

- Available: `{move}` `{jump}` `{attack}` `{dash}` `{ok}` `{back}` `{pause}` `{map}` `{prev}` `{next}`. They work in signs too, also in your own levels.
- In code: `InputManager.expand("PRESS {jump}")`. The button symbols are letters of the font, drawn in `tools/art/gen_ui.py`.
- The help pages are in `scripts/ui/how_to_play.gd`.

## Story scenes

New Game starts with a prologue, the flight to Fort Omoa and what happens there, then Helio and Anigi enter. Another scene follows the first level, when Lien joins, and the ending plays after King Ribbit. Jump continues, Esc or Start skips.

**Change or add scenes:** `data/story.json`. A scene is a list of shots, each with a small map, actors and steps (`say`, `move`, `face`, `show`, `hide`, `sfx`, `music`, `shake`, `flood`, `wait`). `play_story()` in `scripts/core/game_state.gd` starts one.

## Tactical battles

Once a path opens on the world map, an enemy patrols it. Jump over it, turn back, or touch it to start a turn-based battle. Winning gives a power-up of your choice for the next campaign level, and the enemy stays away until you finish a level. Losing or retreating costs nothing.

- **LB / RB**, or **Q / E**, jump between the party members who can still act.
- Move with the arrow keys, D-pad or mouse. **Jump** selects, **Attack** or right-click goes back. Hold **Jump** to speed up the enemy's turn.
- **The field is larger than the screen.** The camera follows the cursor; with the mouse, point at the edge of the screen. The small map at the top right shows where everybody is: blue is yours, red the enemy, gold the unit you picked.
- **Map view (M, or Y on a gamepad)** shows the whole field from straight above. You can give orders there too.
- There are three battles, one for each stretch of the map: defeat the leader (★), defeat everyone, or hold out for 5 turns. The goal is always at the top right, and losing Anigi loses the battle. Attacks never miss, and the forecast shows the exact result.
- **Attack** opens a menu with *Hint* (suggests a unit, a place and a target) and *Undo* (as many moves as you like, even past an enemy turn). After a defeat you can redo the last turn.
- While moving, blue cells are safe and purple ones can be attacked. **Red lines** lead from the enemies who could strike the cell under the cursor, the white arrow shows the way, and a "!" marks who could be attacked from there. Point at an enemy to see where it can go (yellow), what it can hit (red) and whom it threatens (lines). The panel at the bottom right shows the most health you could lose there.
- *Options > Difficulty > Battles* sets Easy, Normal or Hard. Hard uses the unit stats as written; the others weaken the enemies (`LEVELS` in `scripts/tactics/tactics_board.gd`).
- Units earn experience for hitting, for defeating enemies and for still standing at the end, about one level per won battle, up to level 5. Levels are saved. A dragon that joins later starts at the army's average.
- In co-op the players take turns commanding, one turn each.
- **Try it straight away:** open `scenes/battle.tscn` in Godot and press **F6**.
- **Change or add battles:** `data/battles.json` holds the map, both teams, the patrolled paths, and `"survive"` for hold-out battles. Without a leader (★) on the enemy side, everyone must be beaten. Map letters: `.` plain, `f` forest, `h` fort, `b` bridge, `w` water, `r` rock. Maps can have any size; about 12 cells for every unit on the field keeps it clear. `SPREAD` in `scripts/tactics/tactics_unit.gd` is the size of a cell.
- **Change unit stats:** `CLASSES` in `scripts/tactics/tactics_board.gd`. Growth per level is in `growth()`, experience in the `XP_` values.

## Level editor

Title screen > Level Editor. Pick something at the bottom and click to place it. Right-click erases.

- Click a placed object to change its settings, or drag it to move it.
- **R** turns ramps, conveyors, doors and enemies. **Q / E** set the height of new ground. **B** changes brush size.
- **F5** plays from the start, **F6** from the cursor. **Esc** returns to the editor.
- Doors pair up by number. Place two and they connect, in the same room or between rooms.
- Switches open gates and start platforms that share their channel number. With *Only while held*, a switch springs back as soon as no hero or frozen enemy stands on it.
- A jump clears 1 block and a double jump clears 2 (Serpent: 4). Nothing standing on a ledge adds to that: the homing attack only locks on to what is really within reach, with a clear path, on ground a double jump could get to. Lanterns are the exception; they are made for climbing.
- A gap of 3 cells is comfortable and 5 is the most to ask for. A running double jump clears up to 8, with an air dash up to 11, and Serpent or Dash Dust even more, so use height rather than a gap to keep players out.
- In the air the hero's shadow has a ring: yellow over ground, red over a pit or something that hurts. The smaller ring shows where the jump will land.
- *Menu > Check for Problems* finds missing starts, unpaired doors and missing keys.
- *Copy Share Code* turns a level into text that others can paste under *My Levels*.

Your levels are saved in `user://levels`. When the game is started from the Godot editor, the four campaign levels can be opened and saved in place as well (`data/levels/*.json`).

## Where things are

| Folder | Contents |
|---|---|
| `scripts/core` | Game state and saving, audio, input, transitions, base `Entity`, character puppets |
| `scripts/player`, `enemies`, `objects` | Everything that lives in a level |
| `scripts/level` | Level runtime, terrain drawing, file format, themes, object catalogue |
| `scripts/flight` | The flying level |
| `scripts/tactics` | Tactical battles: rules (`tactics_board.gd`), units and the battle screen |
| `scripts/editor`, `scripts/ui` | Level editor, menus, HUD, world map |
| `data` | Levels, world map, `campaign.json` (level order and secret exits), `flights` (flying levels), `battles.json` (tactical battles), `story.json` (story scenes) |
| `tools` | Python scripts that generate the art, audio and the four levels |
| `tests` | Automated tests, see below |

**Add an object or enemy:** write a script that extends `Entity` or `Enemy` and add one entry to `scripts/level/object_db.gd`. It then appears in the editor and in levels. Enemy scripts also need their name in `ENEMY_SCRIPTS`. If it should show through walls, add it to `REVEAL` in the same file.

**Add a level:** build it in the editor, put the file in `data/levels` and add it to `data/campaign.json`.

**Change a song:** edit `tools/audio/songs.py`, then run `gen_audio.py` (recordings) and `gen_midi.py` (MIDI files for the browser) in the same folder.

**Change art or sound:** edit the files in `assets` directly, or change a generator and run it again (needs `numpy`, `pillow` and `soundfile`). Generators overwrite their output, including `tools/levels/build.py`, which rewrites the four campaign levels.

## Tests

    python tests/run.py --quick        after every change, under a minute
    python tests/run.py                everything that needs no window
    python tests/run.py --screens      also menus, stories and battles, in real windows

They need Python and Godot. On Windows, write `py` instead of `python` if the latter is not found. They work on a temporary copy, so your save is safe. [tests/README.md](tests/README.md) explains them.

## Making a version to hand out

    python tools/release.py            Windows: a folder and a .zip in build/
    python tools/release.py --web      the browser version as well

It needs the export templates (in Godot: Editor > Manage Export Templates). It builds from a temporary copy, starts the result once to see that it runs, and adds a short READ ME for players. Raise `config/version` in `project.godot` first; the title screen shows it.

## The browser version for itch.io

`python tools/release.py --web` also makes `build/ReturnOfHelio-<version>-web.zip`. Upload that file as it is. [documents/itch/README.md](documents/itch/README.md) lists every setting of the itch.io page, and the page text, cover and screenshots are next to it.

It loads about 6 MB, because it has a smaller engine and plays its music from MIDI files. [tools/web/README.md](tools/web/README.md) explains both. *Project > Export* in Godot works too, but gives a larger version without them.

    node tests/web.mjs build/ReturnOfHelio-0.3.3-web      plays it in a real browser and looks for errors (needs Node 22 or newer)
