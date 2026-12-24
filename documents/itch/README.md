# Putting the demo on itch.io

Everything the page needs is here, except the game itself, which is built into `build/` (not in Git).

| File | Where it goes |
|---|---|
| `build/ReturnOfHelio-0.3.3-web.zip` | Uploads. Upload it as it is, do not unpack it |
| `build/ReturnOfHelio-0.3.3-windows.zip` | Uploads, optional: a download for people who prefer that |
| [PAGE.md](PAGE.md) | Short description and page text |
| `cover.png` (630 x 500) | Cover image |
| `screenshot_1` to `screenshot_5` (1278 x 720) | Screenshots, in this order |
| `gameplay.gif` | Screenshots as well, best as the first one |

To build the two zip files again: `python tools/release.py --web`. Raise `config/version` in `project.godot` first.

## Settings, from top to bottom

1. **Create new project** in the itch.io dashboard.
2. **Title:** Return of Helio. **Project URL:** `return-of-helio`, if it is free.
3. **Classification:** Games. **Kind of project:** HTML.
4. **Release status:** *Prototype* or *In development*.
5. **Pricing:** *$0 or donate*, or *No payments*. Games played in the browser cannot have a fixed price.
6. **Uploads:** add the web zip and tick *This file will be played in the browser*. If you add the Windows zip, tick *Windows* for it.
7. **Embed options:**
   - *Embed in page*, size **1278 x 720**
   - *Fullscreen button*: **on**
   - *Mobile friendly*: **off**, there are no touch controls
   - *Automatically start on page load*: **off**. The first click also starts the sound
   - *Enable scrollbars*: **off**
   - *SharedArrayBuffer support*: **off**, it is not needed
8. **Description:** copy the text from [PAGE.md](PAGE.md). If the table does not survive copying, use *Edit HTML* or a plain list.
9. **Genre:** Platformer.
10. **Tags** (at most 10): `isometric`, `pixel-art`, `retro`, `8-bit`, `2d`, `local-multiplayer`, `co-op`, `level-editor`, `dragons`, `godot`
11. **AI disclosure:** itch.io asks whether generative AI was used, and for what. The programs that draw the graphics and write the music were written with an AI assistant, as were code and texts. So: *Yes*, with *Graphics*, *Sound*, *Text & Dialog* and *Code*. Please read this over: only you know how the parts that came from elsewhere were made.
12. **Community:** *Comments*, so that people can say what they think.
13. **Visibility:** leave it on **Draft** first, then *Restricted* with a password for a few testers, then *Public*. Drafts and restricted pages do not appear in search.

The names of a few settings may differ slightly, because itch.io changes its pages now and then.

## Before it goes public

- [ ] Open the draft page and start the game there. Is there music after the first click?
- [ ] Play to the world map, reload the page. Does the menu say *Continue*?
- [ ] Try the full screen button.
- [ ] Try a gamepad.
- [ ] Let someone play who has never seen the game, and watch without helping.
- [ ] The credits in the game name characters and levels, but nobody who made it. Add names in `scripts/ui/demo_complete.gd` if you want them there.

## Uploading a new version

Upload the new zip, tick *This file will be played in the browser*, and delete the old one. Saves stay, as long as the page address and the name of the game stay the same.

## What the page should not give away

The secret character. The end credits of the game show how to find her, and that is where players should learn it.
