# Return of Helio: state and direction of the project

Last updated: 2026-12-24. Game version 0.3.2 plus the battle changes of 2026-12-24, which are in no build yet. Godot 4.8.

This document is for everyone working on the game, and for any AI assistant helping them. It says what the game is meant to be, what exists today, what has been decided and why, and what comes next.

**If you are an AI assistant, read this whole file before changing anything.** Then read `README.md` for controls and how-to steps.

---

## 1. Which document to trust

When sources disagree, trust them in this order:

1. The people working on the project, in the current conversation
2. The game itself (code and data)
3. This file
4. `README.md`
5. The design documents, `documents/GDD_Part*.md`

The design documents (GDD) date from March 2026. The game was rebuilt from scratch on 2026-12-21, so **their file names, class names, code samples and level counts no longer match the project**. They are still useful for ideas, story and long-term ambition. Section 9 goes through them part by part.

---

## 2. The game in short

Return of Helio is a fast isometric platformer with an NES look. You play Helio, a small round dragon, through levels made of several connected rooms. A homing attack makes isometric jumping manageable: jump near an enemy, jump again, and Helio flies into it.

Between levels you walk around a small world map. Enemies patrol its paths, and touching one starts a short turn-based battle, as with the wandering enemies in *Super Mario Bros. 3*.

**The current goal is a vertical slice:** a small, complete and polished version of the whole game that can be played in the browser on itch.io. The project then grows from there.

### What it should feel like

| Influence | What we take from it |
|---|---|
| *Snake Rattle 'n' Roll* | **The most important one.** Checkerboard isometric worlds, height, reaching the end of a tricky level |
| *Sonic 3D Blast*, *SegaSonic*, *Sonic Labyrinth* | Speed, springs, momentum, isometric action |
| *Wario Land* | Levels that reward exploring, with secrets and more than one way out |
| Metroidvania games | Rooms that connect and loop back, with a map screen |
| *Super Mario Bros. 3* | World map with wandering enemies |
| *Fire Emblem* | The turn-based battles, much shorter and simpler |
| *Mario Maker* | The level editor: pick something, click, play |
| *Rayman* | Characters built from separate floating parts |

### Principles

- **The aim is to reach the end of long, interesting levels.** This is not a collect-a-thon, and collecting is never required to progress. Keys and locked doors are fine now and then.
- **Movement is free in all directions.** Do not lock it to diagonals.
- **Exploring is rewarded** with secret exits, shortcuts, hidden doors and relics.
- **It looks and sounds like an NES game but plays like a modern one:** limited palettes, 8-bit pixel art, chiptune music, along with forgiving jumps, checkpoints and comfort options.
- **The battles must work for people who do not play tactical RPGs.** See section 5.

---

## 3. How we got here

| When | What happened |
|---|---|
| January to March 2026 | First prototype: movement, homing attack, co-op, a boss, many World 1 levels. The GDD was written in March. |
| 2026-12-21 | **Full rebuild** as a four-level demo with new art, music, editor, menus and world map. The movement numbers from the first prototype were kept. |
| 2026-12-22 | Secret character Tiera Vulpes added. First tactical battle added. |
| 2026-12-23 | Battles made friendlier for beginners: difficulty choice, hints, undo, danger colors. |
| 2026-12-23 | Fixed unintended level skips, menus racing with an analogue stick, and the missing landing shadow over gaps. |
| 2026-12-23 | Two more battles, so every stretch of the world map has one. Units now gain levels. |
| 2026-12-23 | Compared the game with the design documents and added what was missing most: air dash, co-op band and slingshot, story opening with Lien, angels and demons in battles, ice blocks, extra lives for coins. Also hidden things showing through walls, and quick switching between party members. |
| 2026-12-23 | Gave the new moves a place in the levels, wrote an ending that matches the opening, added difficulty for the platforming, gave the battle dragons their own look, and moved the automated tests into the project. |
| 2026-12-23 | Pickups now fly to the hero and punches reach farther and aim. First flying level, *Omoa Skies*, built as an experiment. |
| 2026-12-23 | Punches reworked after playing: the hero no longer turns toward the enemy, instead the fists grow and lean toward it. |
| 2026-12-23 | Version 0.3.0. Salt, nightweed and shading show heights. *Omoa Skies* became the beginning of the game and a stop on the world map. The storm scene is gone. A script builds a Windows version to hand out. |
| 2026-12-23 | Story documents changed: *Lien's Companions* in GDD part 6, story draft and Godai database moved to `documents/`, *Helio Series Bible* added. |
| 2026-12-23 | Version 0.3.1. Browser version for itch.io: loads 6 MB instead of 15, plays its music from MIDI files, runs well on slow computers. Page text, pictures and checklist are ready in `documents/itch/`. Fixed the music staying quiet after *Restart Level*. |
| 2026-12-23 | Version 0.3.2. Every prompt, hint and sign names both the key and the gamepad button, and *How to Play* shows all controls. Signs in the first level now say how to run, jump and punch. |
| 2026-12-24 | Battles made readable: cells twice as wide, larger maps, a camera that follows, rings in team colors, name tags, lines to the enemies who could strike, and a map view from above. |

---

## 4. What exists today: platforming

### Levels

Four levels, 19 rooms, three relics per level (12 in total).

| Level | Rooms | Main idea | Normal exit leads to | Secret exit leads to |
|---|---|---|---|---|
| Higuera Hills | Checker Meadow, Old Burrow, Serpent Hollow, Windmill Rise | Teaches jumping, homing, swimming and keys | Copperline Mine | Frostbell Peaks |
| Copperline Mine | Station Yard, Flooded Cut, The Long Rail, Deep Works, Lift Shaft, Crystal Vault | Minecart ride, conveyors, crushers, Metalsaur | Frostbell Peaks | Tempura Keep |
| Frostbell Peaks | Frostbell Slopes, Echo Grotto, The Ice House, Frostbell Tower, Hearth Room | Ice, swimming as Phocid, updraft fans | Tempura Keep | none |
| Tempura Keep | Burning Gate, Grinding Halls, Sun Tower, Throne of Ribbit | Hazards, then the boss King Ribbit | Ending and credits | none |

### Where the newer moves are used

All of these are extras. No relic, key or exit needs them.

| Move | Place |
|---|---|
| Air dash | Checker Meadow: a treasure isle south of the start, with a spring back. Burning Gate: a gap beside the flames, as a faster way past them |
| Slingshot (two players) | One bolted crate per level: Checker Meadow (with a sign), Station Yard, Frostbell Slopes, Burning Gate |
| Ice blocks | The Ice House, a side room off Echo Grotto: freeze an enemy and push it onto a switch that springs back |
| Dash Dust | Frostbell Slopes, just before the ice run |
| Time Stone (turns you back to normal) | Deep Works, next to the locked door, for those who are still Metalsaur |

### Difficulty

New Game asks for Easy, Normal or Hard, for levels and battles alike. Both can be changed separately under *Options > Difficulty*, at any time.

| | Hearts | Lives | Falling | Safe time after a hit | Breath under water |
|---|---|---|---|---|---|
| Easy | 5 | Endless | Does not hurt | 2.0 s | 4.0 s |
| Normal (as before) | 3 | 5 | Costs a heart | 1.1 s | 2.0 s |
| Hard | 2 | 5 | Costs a heart | 0.8 s | 1.5 s |

There is also *No Damage in Levels*, and "Try Again on Easy" after a game over. The levels themselves are the same on every setting.

### Showing how high things are

Heights are hard to judge in this view, so the world itself shows them. The idea behind it: the water of Yaqar is disappearing.

![Purple nightweed on a cliff that is too high, white salt on a ledge that can be reached](images/heights.png)

- **White salt** lies on ledges a double jump can reach. The water left it when it sank.
- **Dark purple nightweed**, Tempura's creeper, grows on cliffs that are too high.
- Both compare a ledge with the ground in front of it, also across a gap of up to 3 cells. Nobody has to place them: `scripts/level/terrain.gd` works them out, in the level editor too. For the Serpent, which jumps 4 blocks, higher ledges turn white.
- **Light and shade:** ground below the heroes gets darker, ground above them lighter, in colors that fit each theme (`shade` and `light` in `scripts/level/themes.gd`). It follows landings, not jumps, and can be turned off under *Options > Shade by Height*.
- **Flying levels:** nightweed rings everything that is too tall to fly over, and low land lies in the shade.

The test `checks ledges` really jumps at ledges of every height, with every kind of jump, from ground, from water and across gaps, and compares the result with the color. Run it after changing jumps.

### Collecting and hitting are generous on purpose

Judging distance is hard in this view, so the game helps:

- **Magnet:** every pickup flies to a hero within about 3 cells, like the lightning shield in *Sonic 3*. It does not work through walls or gates, and keys and relics must be on about the same level as the hero. Hearts wait until one is needed. Form orbs are left out, because changing form by accident can be a nuisance.
- **Punches** never turn the hero. The fist reaches almost 3 cells by itself. If the hero is already facing roughly toward an enemy (within 45 degrees to either side), the fist is drawn to it: up to almost 4 cells far and at most 30 degrees sideways. Enemies come before crates. A flying fist is drawn about half again as big as a resting hand, its hit area is larger still, and it hits everything it touches on its way. Punches do not go through walls. Fire and ice shots aim within the same angle, also without turning the hero. The numbers are the `PUNCH_*`, `FIST_SIZE` and `SHOT_CONE` constants in `scripts/player/player.gd`.

It was checked by calculation that the magnet opens nothing that was locked before.

### Moves

Jump, double jump, homing attack, stomp, three-hit punch combo, charged blast, dash, and one air dash per jump. Hearts and lives depend on the difficulty, and rooms have checkpoints. Every 100 coins give an extra life; the count carries over between levels.

### Forms and power-ups

| Pickup | Effect |
|---|---|
| Serpent | Jumps higher; hold jump to glide |
| Burning Bush | Attack throws fire; burns bramble and melts ice |
| Phocid | Swims freely, never slips; attack freezes enemies |
| Metalsaur | Spike-proof, dash smashes cracked rock, but it is slow and sinks |
| Rock Dust | Short invincibility |
| Dash Dust | Short speed boost |
| Time Stone | Turns you back to normal |

### Enemies

Nibbler, Hopper, Buzzfly, Spitter, Spikeback and Shield Knight, plus the boss **King Ribbit** (three phases, three hits each).

### Ice blocks

Phocid's ice turns most enemies into a block of ice for 7 seconds. The first hit freezes without hurting. A block can be pushed and stood on, holds down floor switches, and floats on water level with the shore. It melts on lava, and an enemy that thaws in water is defeated. Punches, dashes and fire shatter it. Jumping off a block never gets you higher than jumping from the ground.

### Seeing through walls

Anything important that is hidden behind a wall or raised ground shows through it as a dotted, colored outline: pink for enemies, orange for hazards, gold for treasure (also keys and forms), green for ways onward (doors, gates, switches, signs, goals), sky blue for springs, lanterns, platforms and other gadgets. The heroes show too, and doors and similar things on the floor get dotted marks. Things in plain view are drawn as before. It can be turned off under *Options > See Through Walls*.

What shows, and in which color, is the `REVEAL` table in `scripts/level/object_db.gd`. **Add new objects there.** Doors marked as secret are left out on purpose, so the effect does not give them away.

### Story scenes

- **Prologue** (New Game): Lien finds another dry river, with only salt left where the water was, and sets off for Fort Omoa. The flight follows, then Lien's capture (`omoa_solo` or `omoa_duo`).
- **Opening:** Helio and Anigi hear the call for help and give chase.
- **Rescue** (after the first level): Lien is freed and joins as a small ball of light that follows the players and flies ahead to a form orb that is near. Lien is a companion only and cannot fight.
- **Ending** (after King Ribbit): he gives back the water he drank. Lord Tempura appears and demands Lien, who drives him off. He says he already has the other four Godai, and the rivers flow again. Tempura is not defeated, so he stays the villain for later worlds.

All can be skipped. Text and staging are in `data/story.json`. The wording is a first draft based on Part 6 of the GDD.

### Everything else

- **World map** you walk around on, with paths that open as you find exits.
- **Two-player co-op**, on the same screen: player 2 is Anigi and can join or leave at any time. A visible elastic band pulls the players together, and a player left far behind is brought back. **Slingshot:** both run apart until the band clicks, then the one who stops pulling is shot past the other. Lives are shared.
- **Level editor** with playtesting, a problem checker and share codes.
- **Room map, options, key rebinding**, results screen, game over screen, credits.
- **Secret character:** Tiera Vulpes, a white fox, unlocked with a code on the title screen. She plays exactly like Helio.

- **Bolted crates** break only when a hero is shot into them by the slingshot.
- **Switches that spring back** (*Only while held* in the editor) stay down only under a hero or a frozen enemy.

### Movement and level rules

Treat these as promises to the level designer. Check them again after any change to jumping, homing or ledges.

| Rule | Value |
|---|---|
| Single jump clears | 1 block |
| Double jump clears | 2 blocks (Serpent: 4) |
| Comfortable gap | 3 cells |
| Widest gap to ask for | 5 cells |
| What a running double jump can really cross | about 8 cells |
| The same with an air dash | about 11 cells |
| Co-op slingshot with a double jump | about 11 to 12 cells, but it starts so far behind the edge that it crosses no more than a normal jump |

- **Use height, not gaps, to keep players out of somewhere.** The air dash adds distance but no height.
- The air dash and the slingshot were checked by calculation against all four levels: they open no exit, key or door that was locked before. The slingshot uses up the air dash, because the two together would have reached a secret exit.
- An enemy on a ledge must not let the player climb higher than a double jump would. The homing attack only locks on to things that are close, not behind a wall, and on ground a double jump could reach.
- Two exceptions: **lanterns** are made for climbing, and the **boss** has no homing limits, because limiting it seemed to make the fight harder.
- In the air there is always a shadow with a ring: yellow over ground, red over a pit or something that hurts. A smaller ring shows where the jump will land.

### Intentional shortcut: do not "fix" it

In Tempura Keep's first room, Burning Gate, a ledge with a hidden door (cell 31, 14) can be reached with ordinary jumps. The door leads to the key in Grinding Halls without using the switch. **This is a deliberate secret, and the decision is to keep it.**

---

### Omoa Skies: the first Lien level

A new game begins with it, and afterwards it is a stop on the world map, south-west of Higuera Hills, where it can be flown again for a better score. Best time, score, coins and fewest hits are saved, and its coins count toward extra lives.

![Omoa Skies](images/omoa_skies.png)

- **What it is:** an isometric shoot-em-up at one flight height, about two minutes long: islands, then Fort Omoa with its cannons, then the boss Buzzlebub, who flees when beaten. It ends with Lien's capture, following the story draft.
- **Controls:** hold Attack to shoot, Dash to dodge, Jump for a big wave when the blue bar is full. Shots lean toward targets.
- **Players:** Lien, and in co-op Happyday, who turns out to be a traitor. A fallen partner returns after four seconds. Alone, Happyday appears only at the end. Pitlio is not in it.
- **Difficulty** follows *Options > Difficulty > Levels*. Falling means starting again from the section or the boss, and costs no lives.
- **Where it is:** `scripts/flight`, `data/flights/omoa_skies.json`, and the scenes `omoa_solo` and `omoa_duo` in `data/story.json`.
- **State:** the owner played it and decided to keep the isometric view. Automated pilots finish it on every setting. The first time it can be skipped from the pause menu or after a fall, so nobody gets stuck at the very beginning.

---

## 5. What exists today: tactical battles

Once a path opens on the world map, an enemy patrols it. The player can jump over it, turn back, or touch it to fight.

| Battle | Where | Goal | Your side |
|---|---|---|---|
| Bridge Ambush | Paths out of Higuera Hills | Defeat the Shield Knight | Helio, Anigi, Fire Dragon, Ice Dragon |
| Tunnel Brawl | Paths out of Copperline Mine | Defeat everyone (demons and their helpers) | The same, plus Stone Dragon |
| Frozen Stand | Frostbell Peaks to Tempura Keep | Hold out for 5 turns against angels (defeating everyone also wins) | The same, plus Wind Dragon |

### Angels and demons

| Unit | Side | Special |
|---|---|---|
| Guardian Angel | Angels | Sturdy |
| Archangel | Angels | Wind element, strikes from up to 2 cells away |
| Cherub | Angels | Flies, heals others by 6, weak itself |
| Wrath Demon | Demons | Fire element, hits harder below half health |
| Sloth Demon | Demons | Slow, whoever it hits misses a turn |

### Rules

- Boards of 11 by 11 to 12 by 12 cells, with room between the units at the start. Each unit moves once per turn, then acts. Your side goes first.
- **There is no luck.** Attacks always hit, and the forecast shows exactly what will happen.
- Fire beats ice, ice beats wind, wind beats fire (1.5 times the damage; 0.75 times the other way round).
- A target that survives and can reach the attacker hits back at half strength. Spikeback hits back at full strength when attacked from the next cell.
- LB / RB, or Q / E, jump between the party members who can still act.
- Forests and forts protect, and forts also heal. Flying units cross anything but get no protection.
- Anigi can rally: a neighbor that has already acted may act again. The Ice Dragon freezes what it hits, so the target misses a turn.
- **Losing Anigi loses the battle.**

### Experience

- 12 points for a hit or a rally, 25 more for defeating someone (50 for a leader), 30 for still standing at the end of a won battle.
- 100 points make a level, up to level 5. That is roughly one level per won battle.
- Levels add health, attack and defense. They are saved with the game and cleared by New Game.
- A unit that joins later starts at the army's average.

### Keeping the field readable

The first boards had 8 by 8 cells of 32x16 pixels, while the characters are about 30 pixels wide and 35 tall. Everyone filled a cell and covered the one behind, and the owner could no longer tell who stood where. What other games do about it, and what was taken over:

| Seen in | Idea | Here |
|---|---|---|
| Fire Emblem, Triangle Strategy | Blue cells for moving, red for attacking, purple for danger | Kept, with stronger colors and outlined cells |
| Triangle Strategy | Red lines from the enemies who could attack | The same, also when pointing at an enemy |
| The *Final Fantasy Tactics* and *Tactics Ogre* remasters | A second view from straight above | Map view, M or Y |
| Most of the genre | Maps larger than the screen, few units for the space | About 7 to 8% of the cells are taken, before 13 to 19% |

- **A cell is 64x32 pixels** (2 by 2 level cells). It is the largest size at which the whole move of a unit still fits on the screen.
- Trees stand at the sides of a cell and rocks stay low, so scenery hides nobody.
- Blue rings are yours, red the enemy's, gray has acted, gold is picked. The unit under the cursor shows its name.

### Help for beginners

- Easy, Normal and Hard, chosen at New Game or under *Options > Difficulty > Battles*. Normal is the default.
- A hint button, unlimited undo, cells colored by danger, and a retry of the last turn after a defeat.
- Losing or retreating costs nothing.

**Why it is like this:** the first version was judged decent and true to the genre, but too hard for someone who rarely plays these games. The easier version was received much better. Design new battles for a newcomer, and leave the difficulty for experts to Hard.

### Rewards

The winner picks a form to start the next level with. A defeated enemy stays away until a level is finished.

### How the balance was checked

By simulated players of different skill, not by people. The larger maps of 2026-12-24 have **not been played by a person yet**. Win rates on Normal:

| Battle | Follows the hints | Careless player | Army at that point |
|---|---|---|---|
| Bridge Ambush | 100% | 80% | Level 1 |
| Tunnel Brawl | 100% | 85% | Level 2 |
| Frozen Stand | 98% | 95% | Level 3 |
| Frozen Stand, earlier battles skipped | 96% | 23% | Level 1 |

---

## 6. Decisions and why they were made

"Decided" means the project owner said so. "Working choice" means it was picked during development and nobody has objected; it can be changed, but talk about it first.

| Decision | Status | Reason |
|---|---|---|
| Release on itch.io first, then grow the game over time | Decided | Get something playable out early |
| Four full levels rather than 13 short ones | Decided | Long, connected levels suit the exploration idea |
| Free movement in all directions | Decided | Feels better than diagonal-only movement |
| **Lien levels are shoot-em-ups between worlds.** You fly Lien's dragon form like a spaceship and survive to the end. There are only a few, and they can be replayed from the world map | Decided | They are the transitions between worlds |
| **Isometric view for them.** It began as an experiment; after playing it the owner decided to keep it | Decided | See *Omoa Skies* in section 4 and [LIEN_LEVELS_ANALYSIS.md](LIEN_LEVELS_ANALYSIS.md) |
| Omoa Skies is part of the game, on the world map | Decided | The flying works well |
| A new game begins with Omoa Skies, and its first flight can be skipped | Working choice | It follows the story draft and replaces a second version of Lien's capture. Skipping keeps people who dislike shooters from getting stuck |
| Heights are shown by white edges (reachable) and dark purple ones (not), as part of the scenery | Decided | The owner found heights hard to read. Salt and nightweed as the explanation are a working choice |
| The demo contains everything built so far. Tiera Vulpes stays a secret | Decided | No "test" entries on the title screen; nothing given to players mentions her, except the hint in the end credits |
| All pickups are magnetic, and punches are generous: big fists that lean toward an enemy the hero already faces | Decided | Precision is hard in an isometric view. A first version turned the hero toward the enemy; the owner rejected that, so the hero must never turn by itself |
| Form orbs are not magnetic | Working choice | Changing form by accident can be a nuisance |
| Buzzlebub is the boss of Omoa Skies and flees | Working choice | The story draft has him later on, so he had to get away |
| **Happyday and Pitlio are player 2 characters, in co-op only.** They fool Lien, betray her and lead her to capture. They exist in a few levels and then never again | Decided | Part of the story. The GDD gives this role to Happyday alone; this decision replaces it |
| Some characters can be played only in certain levels | Decided | As in *Shrek 2* on GameCube and PS2 |
| Work toward a version that can be handed out; nothing is published yet | Decided | Replaces "no release work yet" |
| Special stages are parked | Decided | Not now; may return later |
| Battles are turn-based, a full tactical RPG mode | Decided | Chosen over short action fights |
| Story is not a priority for the vertical slice | Decided | Gameplay comes first. A short opening and a matching ending were added on 2026-12-23 at the owner's request |
| Important hidden things must show through walls, without spoiling the graphics | Decided | Players lost track of doors, enemies and themselves |
| The browser version plays its music from MIDI files with a player of its own | Decided; how it sounds is a working choice | It loads faster. The player imitates the sound chip of the recordings, so both versions sound alike |
| In the browser the game pauses when the page takes the keyboard away | Working choice | Otherwise the hero dies while someone reads the comments |
| Controls are always shown for keyboard and gamepad together | Decided | The game supports both, but its texts hardly mentioned the gamepad |
| Button names follow the gamepad (Xbox, PlayStation, Nintendo) | Working choice | An X means a different button on each of them |
| Shoulder buttons and extra keys switch between party members in battles | Decided | Quicker than moving the cursor |
| Beginner-friendly battles | Decided | See section 5 |
| Battlefields must be readable: units spread out, larger maps | Decided; the size of cells and maps is a working choice | On the small boards nobody could tell the units apart |
| Keep the Tempura Keep shortcut | Decided | It is a good secret |
| The fox is called Tiera Vulpes | Decided | Menus show "Tiera" |
| Map enemies never block the only way forward | Decided (part of the approved plan) | Players who dislike battles can skip them |
| Battle prizes are power-ups instead of coins | Decided (part of the approved plan) | Useful in the next level |
| Enemies have elements too | Decided (part of the approved plan) | Makes the triangle matter |
| Helio fights alongside Anigi | Decided (part of the approved plan) | The GDD has Anigi commanding only dragons |
| Units level up, up to level 5 | Working choice | Gives battles a lasting reward |
| Different goals per battle | Working choice | Keeps three battles from feeling the same |
| In the platforming levels Lien only accompanies the players, from the second level on | Working choice | Lien's own levels are separate, see above |
| Difficulty is asked at New Game and starts on Normal | Working choice | Normal is the game as it was; Easy is for people new to platformers |
| Extras may need the newer moves; relics, keys and exits never do | Working choice | Nobody gets stuck, and one player can still find everything that counts |
| Lord Tempura survives the ending | Working choice | He is needed later in the story |
| The slingshot uses up the air dash | Working choice | Prevents level skips |

---

## 7. How the project is built

Godot 4.8, typed GDScript, Compatibility renderer, 426 x 240 pixels scaled up.

| Folder | Contents |
|---|---|
| `scripts/core` | Saving, audio, input, transitions, base `Entity` class, character drawing |
| `scripts/player`, `enemies`, `objects` | Everything that lives in a level |
| `scripts/level` | Running a level, drawing terrain, file format, themes, object catalog |
| `scripts/flight` | The flying level |
| `scripts/tactics` | Battles |
| `scripts/editor`, `scripts/ui`, `scripts/fx` | Level editor, menus and world map, effects |
| `data` | Levels, world map, campaign order, battles, flying levels, story scenes (all JSON) |
| `assets` | Images and sound |
| `tools` | Python scripts that generate art, audio and the four levels |
| `tests` | Automated tests; `tests/README.md` explains them |
| `tools/web` | Loading page, MIDI player and small engine of the browser version; its `README.md` explains them |
| `documents/itch` | Page text, pictures and checklist for itch.io |
| `build` | Finished versions made by `tools/release.py`. Not in Git |
| `references` | Concept art and sprites from an earlier game, for looking at. Not used by the game and not exported |

Always loaded: `GameState` (progress, settings, changing scenes), `AudioManager`, `InputManager`, `TransitionManager`.

### Ideas to understand first

- **Coordinates.** A position is `(x, y, z)`. x and y are world units, with 2 units per cell. z is height in pixels, with 16 per block. On screen: `((x - y) * 8, (x + y) * 4 - z)`.
- **Everything in a room is an `Entity`.** The level updates them in a fixed order through `tick()`.
- **`scripts/level/object_db.gd` is the catalog.** An object listed there appears in levels and in the editor.
- **Levels are JSON.** Rooms are grids with one character for the type and one for the height of each cell. Doors pair up by number.
- **Characters are loose parts** posed in code (`puppet.gd`, `hero_pose.gd`). There are no frame-by-frame animation sheets.
- **All sprites share one sheet,** `assets/gfx/sprites.png`, with positions in `sprites.json`.
- **Battle rules are separate from the battle screen.** `tactics_board.gd` holds the rules and draws nothing, so whole battles can be simulated. `tactics_battle.gd` is the screen.

### Where to change common things

| To change | Go to |
|---|---|
| Jump, speed, homing, dash | Constants at the top of `scripts/player/player.gd` |
| Level order, secret exits, map paths, flying levels on the map | `data/campaign.json`, written by `tools/levels/build.py` |
| How salt and nightweed look, where they grow | `ledge_face()` and `ledge_edge()` in `tools/art/gen_terrain.py`; `_growth()` in `scripts/level/terrain.gd` |
| A battle's map, units, place or goal | `data/battles.json` |
| Size of a battle cell, camera, map view, colors of cells and rings | `SPREAD` in `scripts/tactics/tactics_unit.gd`; the rest in `scripts/tactics/tactics_battle.gd` |
| Story scenes and their text | `data/story.json`, shown by `scripts/ui/story_scene.gd` |
| Difficulty of the levels | `DIFFICULTY` in `scripts/core/game_state.gd` |
| How the battle dragons look | `dragons()` in `tools/art/gen_sprites.py`, posed by `scripts/player/dragon_pose.gd` |
| What shows through walls | `REVEAL` in `scripts/level/object_db.gd`, `shaders/entity.gdshader` |
| Magnet reach | Constants at the top of `scripts/objects/pickup.gd` |
| A flying level: enemies, land, text | `data/flights/omoa_skies.json`; its format is explained at the top of `scripts/flight/flight.gd` |
| Unit stats, experience, difficulty | Top of `scripts/tactics/tactics_board.gd` |
| A new object or enemy | A script extending `Entity` or `Enemy`, plus an entry in `object_db.gd` |
| How controls are named in texts, gamepad labels | `expand()` and `PADS` in `scripts/core/input_manager.gd`; help pages in `scripts/ui/how_to_play.gd` |
| Room themes and their music | `scripts/level/themes.gd` |
| Menu options | `scripts/ui/options_panel.gd` |

---

## 8. Working together without breaking things

### Traps

1. **The generators overwrite their output.** `tools/levels/build.py` rewrites all four campaign levels, the world map and `campaign.json`, including edits made in the level editor. The art scripts do the same to images. Before running one, check whether the files were edited by hand. As of this writing, the sprite and level generators reproduce the shipped files exactly.
2. **Testing can overwrite your save.** The save is `user://progress.json`, chosen by the project name. `tests/run.py` avoids this by working on a renamed copy. Do the same for tests of your own.
3. **The fox is called `vixen` in code, sprites and saves.** Do not rename it, or existing saves lose her.
4. **Do not follow file paths or class names from the GDD.** Things like `IsoEntity`, `level_loader.gd` and `GameManager` are gone.
5. **The browser version uses a cut-down engine.** 3D, Godot's own physics and navigation, `RichTextLabel` and regular expressions are missing there, although they work in the editor. `tools/web/README.md` says how to add them back.
6. **A song exists twice:** as a recording and as a MIDI file. After changing `tools/audio/songs.py`, run `gen_audio.py` and `gen_midi.py`.
7. **Objects redraw only when needed.** `Entity.sync()` skips what is outside the picture, and `sync_as(number)` draws again only when the number changes. If something looks frozen, the number is missing a detail.
8. **Never write a key or button into a text.** Write `{jump}`, `{attack}` and so on; `InputManager.expand()` fills in both. The list is in `README.md`.
9. **`isometric_platformer_prototype/` and `resources/`** are empty leftovers.

### Tests

`python tests/run.py --quick` (on Windows perhaps `py` instead of `python`) takes under a minute and catches most breakage: scripts that do not compile, changed jump heights, levels that can no longer be finished, locks that can be skipped. Run it before every commit. Without `--quick` it is more thorough, and `--screens` adds the menus, stories and battles. **A level change needs no extra work:** the routes for the bots are planned anew on every run, but from `tools/levels/build.py`, so they do not know about edits made in the level editor.

### Suggested habits for two people

These are suggestions, not yet agreed.

- Pull before starting, and commit and push in small steps.
- **Tell each other before editing `sprites.png`, `sprites.json` or a level file.** Git cannot merge images, and merges of level grids are painful. One person at a time per file.
- Decide per level whether it is maintained in the editor or in `build.py`. Mixing them loses work.
- When something is decided, add it to section 6 in the same commit. When something is built, update sections 4, 5 and 10.

### Notes for AI assistants

- Read the code before proposing changes, and follow its style: typed GDScript, `class_name`, short comments that explain why.
- Extend what is there. Do not add a second system for something that exists.
- Do not rebuild or restructure without being asked.
- Do not commit or push unless asked.
- Say plainly what you tested and what you did not. Several things here have only been checked by automated play.
- If a request conflicts with section 6, point it out before going ahead.

---

## 9. The design documents compared with today

| Part | Still useful for | Outdated or changed |
|---|---|---|
| 1 Overview | Pillars, audience, comparable games | 9 worlds with 13 levels each, schedule, Godot 4.5, file list |
| 2 Mechanics | The thinking behind homing, dash and forms | Code samples; some numbers |
| 2-5 Tactical RPG | Overall idea and tone of the battles | Coin rewards, enemies without elements, Anigi commanding only dragons |
| 3 Enemies | Enemy ideas for later worlds | Class structure and code |
| 4 Levels | World themes and gimmick ideas | File format, segment sizes, 13-level structure |
| 5 Progression | Accessibility ideas | Unlocking (secret exits now skip ahead), save format |
| 6 Story | Characters and world; it links to a fuller story document | It says itself that parts may be inaccurate |
| 7 Audio and visuals | Palettes and mood per world | Player design ("Pip"), particle scenes |
| 8 Multiplayer | Camera that zooms out when players drift apart (not built) | Architecture, console plans |
| 9 Roadmap | Test checklists | Tasks and dates |

### Story in brief

The world of Yaqar is losing its water. The demon Lord Tempura wants to control what is left. Five elemental beings, the Godai, keep the balance; the water one, Lien, is young and has run away to stop him. **Helio**, a cocky treasure-loving dragon, and **Anigi**, a dragon priestess who leads the dragon armies, rescue Lien and travel to free the others. The tone is dark fantasy with humor.

**The Helio Series Bible** (`documents/Helio Series Bible.docx.pdf`) is the fullest source for characters and world, across all planned games. It is full of spoilers and says of itself that it is only for people working on the series, so do not quote it in public texts. What matters for this game:

- Helio cannot speak by himself. He speaks through an amulet that Anigi made.
- Fort Omoa is the home of Helio and Anigi.
- Lien is half angel and half dragon, the child of Hyōri (ice) and Ka-Hi (fire). GDD part 6 now says the same about Ka-Hi.
- Never reveal whether the Gemfather exists.
- One point to clear up: it also lists "Lien's Father: Evil serpentine dragon" among the villains, which does not fit Ka-Hi.

Nothing in the demo contradicts it so far.

**A newer story draft** is in `documents/Return of Helio - Story Draft.pdf`, with a database of the Godai next to it. The game does not follow it everywhere yet:

| Story draft | Game today |
|---|---|
| Starts with *Omoa Skies*, where Lien is captured at Fort Omoa | The same |
| Helio's first level is Fort Omoa, where Lien is rescued | The first level is Higuera Hills, and Lien is rescued after it |
| Lien also has a human form | Lien is a dragon or a small ball of light |
| Regions can be played in any order, with Space Gates between them guarded by Witches | One path with secret exits |
| Certain levels have playable characters of their own | Only *Omoa Skies* does |

**Only the beginning is in the game:** the opening, the rescue of Lien, the first angels and demons in battles, and an ending in which Lord Tempura shows himself. The other Godai are only mentioned. The battle dragons follow the concept art: Fire is modelled on Seraph, Ice on Wyvern, Stone on Hydrone and Wind on Yacuwawa.

### In the design documents but not in the game

| Area | Missing |
|---|---|
| **Lien levels** | One exists. Missing: Pitlio, the levels between later worlds |
| Playable characters | Characters who belong to certain levels, beyond Omoa Skies |
| Moves and co-op | Camera zoom in co-op; fire and ice bursts when dashing as Burning Bush or Phocid |
| Pickups | Silver coins, gems and anything to spend them on. |
| Comfort options | Colorblind and high-contrast modes, HUD size, aim assist |
| Story | Fighting Tempura, the other Godai, scenes between later levels, 35 lore collectibles |
| Battles | The other angels (Seraph, Throne) and demons (Pride, Greed, Envy, Gluttony, Lust), charm, the Wind Dragon's push, a healer on the player's side |
| Size of the game | 4 of 117 planned levels, 1 of about 10 bosses, 6 of 27 or more enemy types |
| Around the game | Ambient sounds, speedrun mode, leaderboards, achievements |

---

## 10. The vertical slice

**Proposed definition, to be confirmed:** someone who has never seen the game opens it in a browser, understands it without help, plays four levels and three battles to the credits, and wants more.

### Done

- [x] Four levels with a boss, and an ending
- [x] World map, secret exits, saving
- [x] All core moves, including the air dash, and four forms with ice blocks
- [x] A battle on every stretch of the map, with lasting progress
- [x] Difficulty choice for levels and battles, and help in battles
- [x] Places in the levels for the air dash, slingshot, ice blocks, Dash Dust and Time Stone
- [x] An ending that closes the story begun in the opening
- [x] Battle dragons with a look of their own
- [x] Automated tests in the project
- [x] Magnetic pickups and aimed punches
- [x] A flying level that opens the game and can be replayed from the world map
- [x] Heights shown by the scenery
- [x] A Windows version to hand out (`python tools/release.py`)
- [x] Co-op with a visible band and a slingshot
- [x] A short opening, and Lien joining after the first level
- [x] First angels and demons in battles
- [x] Important things show through walls
- [x] Level editor
- [x] Battlefields where everyone can be told apart
- [x] Music and sound for every screen
- [x] Options, key rebinding, comfort settings
- [x] Web version exports, runs smoothly and keeps progress after a reload (checked in Microsoft Edge and Firefox)
- [x] Controls explained for keyboard, mouse and gamepad everywhere
- [x] Browser version ready to upload (`python tools/release.py --web`), and everything for the itch.io page in `documents/itch/`

### Still open

- [ ] **Played from start to finish by people who did not make it.** This matters most: difficulty and fun have hardly been judged by humans.
- [ ] The larger battle maps and leveling played by a person
- [ ] A new build with the battle changes, and a new battle picture for the itch.io page (`screenshot_3_battle.png`)
- [ ] The additions of 2026-12-23 tried by people: air dash, slingshot (two players), ice blocks, story scenes, seeing through walls, Easy and Hard, the new spots in the levels
- [ ] Omoa Skies as the very first thing a new player sees: does it work as a beginning? Also played by two people
- [ ] Salt, nightweed and shading judged by someone who does not know what they mean
- [ ] A physical gamepad tried in menus, levels and battles
- [ ] Music and sound judged by ear
- [ ] Browser version tried in Safari and Chrome, and on a computer that is really slow (so far only a simulated one)
- [ ] itch.io page created from `documents/itch/README.md`, first as a draft

### Suggested order

1. Both of you play the whole thing once and write down what annoys you.
2. Fix those things.
3. Give the Windows version to a few people who have never seen the game, and watch them play the first ten minutes.
4. Create the itch.io page as a draft with the checklist in `documents/itch/README.md`, then let a few people try it.
5. Then decide whether to deepen the battles or add levels.

### Later, not for the slice

Special stages, the remaining angels and demons, more worlds and bosses, lore collectibles, a shop, leaderboards, consoles, translations.

### Open questions

- Is the definition above the right finish line?
- Are the battles a side activity, or should they become half the game?
- Should the first Helio level become Fort Omoa, as in the story draft, or does the draft adapt to Higuera Hills?
- Will campaign levels be maintained in the editor or in `build.py` from now on?
