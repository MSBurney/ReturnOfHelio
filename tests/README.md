# Tests

These play and measure the game automatically. Run them before you commit, and after changing jumps, enemies, levels, menus or battles.

You need Python 3.9 or newer and Godot 4.8. No extra Python packages. On Windows, write `py` instead of `python` if the latter is not found or opens the Microsoft Store.

```
python tests/run.py --quick          the short version, under a minute
python tests/run.py                  everything that needs no window
python tests/run.py --screens        also menus, stories and battles, in real windows
python tests/run.py checks routes    only tests whose name contains one of these words
python tests/run.py --list           show the names
```

**Your save is safe.** The tests run on a temporary copy of the project under another name. Starting a test scene directly in Godot does nothing, for the same reason.

If Godot is not found, set the `GODOT` environment variable to the full path of the program.

## What is tested

| Name | What it does |
|---|---|
| scripts compile | Loads every script and shader. If this fails, the rest is skipped |
| locks | Calculates whether anything behind a lock can be reached without its key, using the longest jumps |
| checks | Movement, fighting, objects, level editor, newer moves, level spots, difficulty, the magnet, aimed punches, whether every text that names a control finds its key and button, whether salt and nightweed on ledges tell the truth, the rules of the flying level, collisions with solid objects |
| routes | A bot finishes every level through every exit, with real button presses |
| flight | A simple pilot flies Omoa Skies alone and as two, on each difficulty. It must reach the end, with at most three falls on Easy and Normal |
| random | Mashes buttons in levels, battles and the flying level, looking for errors and dead ends |
| odds | Simulates each battle many times. Following the hints must win at least 85% on Easy and Normal |
| limits | Measures how high and far each form gets, and looks for climbing that should not work |
| screens | Drives the menus, stories, map and battles, listens whether the music is back at full volume after a restart, and saves pictures to look through |

The windows of `screens` open outside the visible screen. They run in real time, so a very busy computer can make one fail. Run that one again on its own before looking for a bug, for example `python tests/run.py "screens story"`.

## The browser version

```
python tools/release.py --web
node tests/web.mjs build/ReturnOfHelio-0.3.3-web              Edge or Chrome
node tests/web.mjs build/ReturnOfHelio-0.3.3-web --firefox
```

This needs Node 22 or newer. It starts the finished game in a real browser, inside a page like the one on itch.io, and plays from the title to the world map. It checks that music starts with the first click, gets quieter in the pause menu and comes back after a restart, that the game pauses when the page takes the keyboard away, and that the browser reports no errors. Then it reloads the page and goes on with a simulated gamepad. `--shots folder` saves pictures: look whether *Continue* is in the menu after the reload. `--slow 4` pretends that the processor is four times slower.

## When something fails

The lines under a failed test say what went wrong. Add `--keep` to keep the full logs; the folder is printed at the end.

If you changed something on purpose, such as jump height, the test may need the new number. Most are in `tests/godot/checks.gd`.

**Levels edited in the level editor:** `locks` and `routes` read `tools/levels/build.py`, not the level files. If you change a campaign level in the editor, make the same change there, or these two test the old layout.

## What the tests cannot tell you

Whether the game is fun, fair, good to look at or good to hear. The bots know every route and never get confused. Only people can judge that.

## Adding a test

Add a few lines to the matching function in `tests/godot/checks.gd`. `room([...])` builds a small test room from a list of objects, `press("jump")` presses a button, `fr(60)` waits a second, and `check("name", condition)` records the result.
