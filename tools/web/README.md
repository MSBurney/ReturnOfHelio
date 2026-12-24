# The browser version

`python tools/release.py --web` builds it. These files are only used for that:

| File | What it is |
|---|---|
| `shell.html` | The page around the game: logo, loading bar, error messages, and a safety net for the engine's sound files |
| `midi_player.js` | Plays the MIDI files with the sound of the game, see below |
| `engine.zip` | Godot's browser engine without the parts this game does not use: 16 MB instead of 32 |
| `engine.txt` | The Godot version that `engine.zip` is made for |

## Music

The Windows version plays recorded music (`assets/audio/music/*.ogg`). The browser version gets the same songs as MIDI files (`assets/audio/midi/*.mid`, 74 KB for all 15) and plays them with `midi_player.js`. That player imitates the sound chip that `tools/audio` uses for the recordings: two pulse waves, a triangle wave and noise. Any program that can open MIDI files can play the files too, but with other instruments.

`tools/audio/gen_midi.py` writes the MIDI files from the same notes as the recordings. **After changing a song, run it as well,** or the two versions will differ. The build stops if a song is missing on one side.

Sound effects are ordinary recordings in both versions.

## When Godot is updated

`engine.zip` fits exactly one Godot version. With another one, `release.py` says so and uses Godot's standard engine. That works just as well, but the page has to load about 15 MB instead of 6.

To build a new small engine: get the Godot source code of that version and the matching Emscripten (for 4.8: tag `4.8-stable`, Emscripten 6.0.12), then

    scons platform=web target=template_release threads=no production=yes disable_3d=yes disable_physics_2d=yes disable_navigation_2d=yes disable_xr=yes disable_advanced_gui=yes minizip=no modules_enabled_by_default=no module_gdscript_enabled=yes module_freetype_enabled=yes module_text_server_fb_enabled=yes module_webp_enabled=yes module_ogg_enabled=yes module_vorbis_enabled=yes

Copy the zip file from `bin/` here as `engine.zip` and put the version into `engine.txt`.

**If the game later uses something that was left out** (3D, Godot's own physics or navigation, `RichTextLabel` and similar controls, other image or sound formats, regular expressions), it works in the editor and on Windows but not in the browser. Then build the engine again without the matching option, or delete `engine.zip`.

## Testing

    node tests/web.mjs build/ReturnOfHelio-0.3.3-web              Edge or Chrome
    node tests/web.mjs build/ReturnOfHelio-0.3.3-web --firefox

It opens the game in a real browser, in a page like the one on itch.io, plays from the title to the world map, reloads, and looks for errors. `--shots folder` saves pictures, `--slow 4` pretends that the processor is four times slower.
