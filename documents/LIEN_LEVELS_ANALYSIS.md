# Lien levels: isometric or behind the camera?

Written 2026-12-23 to help the owners decide.

> **Decided, 2026-12-23:** the isometric view stays. *Omoa Skies* now opens the game and is a stop on the world map. The notes below are history.
>
> **Update, 2026-12-23:** the owners chose the isometric version as an experiment, with the behind-the-camera view as the fallback. It is built. What it contains is described in section 4 of [PROJECT_STATE.md](PROJECT_STATE.md). The rest of this document is the analysis from before.
>
> **How to judge it:** play it once alone and once together, then answer three questions. Did you always know what would hit you? Did it feel like flying? Would you play it again?
>
> The story draft (`documents/Return of Helio - Story Draft.pdf`) answers part of question 3 below: *Omoa Skies* opens the game. It names Happyday as player 2 there and lists Pitlio as unconfirmed. The test follows it, and Pitlio is not built.

## What is already decided

- In a Lien level you fly Lien's dragon form like a spaceship, shoot what comes at you and survive to the end.
- They are transitions between worlds. There are only a few, and they can be replayed from the world map.
- Happyday and Pitlio are player 2 characters for co-op. They exist only in a few levels, pretend to help Lien escape, betray her, and do not come back.
- More generally, some characters belong to certain levels only, as in *Shrek 2* on GameCube and PS2.

## Recommendation

**Go isometric, but keep everyone at one flight height.** That is closer to *Viewpoint* than to *Zaxxon*. It is the easiest to read, the best for two players, and reuses most of what the game already has.

Choose the behind-the-camera view instead if the main purpose of these levels is to surprise. In that case aim for *Space Harrier*, not *Star Fox*: flat sprites that grow as they approach suit the NES look, while real 3D models would not.

Before building a full level, **play a short rough version of the isometric one**. If it does not feel like flying, try the other view before any more work goes into it.

## What the two would look like

Mock-ups made from sprites that are already in the game. The Ice Dragon stands in for Lien.

![Left: isometric. Right: behind the camera.](images/lien_mockups.png)

## Comparison

| | Isometric, one flight height | Behind the camera, sprites (*Space Harrier*) | Behind the camera, 3D (*Star Fox*) |
|---|---|---|---|
| **Reading danger** | Good. Shots move across the screen, so you see where they are going | Harder. Shots come straight at you, and their distance is a guess | Harder, for the same reason |
| **Aiming** | Easy: line up left and right | Natural: point at the target | Natural |
| **Seeing yourself** | Always clear | Lien hides part of what is ahead | The same |
| **Two players** | Good. Both have room | Tight. They cover each other and the target | Tight |
| **Fits the rest of the game** | Same view, same controls | A clear change of scene | A different art style |
| **Surprise** | Medium | High | High |
| **What can be reused** | Terrain, enemies, sprites, landing shadows, level editor, checks | Enemy sprites, menus, sound | Menus, sound |
| **New work** | Scrolling, shooting, enemy waves | All of that, plus a new way of drawing, a new level format and larger sprites | The same, plus 3D models of everything |
| **Browser speed** | As today | No problem expected | Needs testing |

## The known problem with *Zaxxon*

In *Zaxxon* you also climb and dive. On a flat screen, "higher" and "further back" look the same, so players crash into things they thought they had cleared. The original needed a height meter, and players watched that instead of the action.

Our platforming levels have the same problem and solve it with shadows and a landing ring. That works for one hero jumping. It would not work for twenty shots and enemies at once.

With one flight height the problem disappears: **if it looks like it hits you, it hits you.** The ground can still rise and fall below for show. Tall towers and gates can still stand in the way, as long as they are clearly taller than Lien flies.

## How an isometric Lien level could play

- The world scrolls by itself, toward the upper right. Lien moves freely on the screen.
- Hold attack to keep shooting. Let go after charging for a stronger shot.
- The dash button becomes a quick dodge.
- Lien has the hearts of the chosen difficulty. On Easy, being hit costs little and checkpoints are close.
- A level is a handful of enemy waves, one obstacle stretch and a large enemy at the end.
- Enemies come from the world you leave, then from the world you are heading to. That makes it a real transition.
- Lengths and speeds should come from playing, not from this document.

## Where the levels fit in the story

| Place | Player 1 | Player 2 | Notes |
|---|---|---|---|
| **Before World 1** | Lien | Happyday (Pitlio is an option) | The escape. It always ends with the betrayal and the capture. This would turn the present opening scene into something you play |
| **Between later worlds** | Lien | Still open | The design document suggests Helio in his grown-up drake form |

The first one works alone, too: Happyday can fly along, controlled by the game, so that the betrayal means something to a single player.

**One thing to check.** The design document (Part 6) says that only Happyday tricks Lien, and lists Pitlio as a spare player 2 character. The newer decision is that both fool her. This document follows the newer decision.

## What level-exclusive characters need

Today player 2 is always Anigi. To allow others, each entry in `data/campaign.json` could name who may be played there, for example `"players": ["lien", "happyday"]`. Levels without that line would keep working as they do now. The world map should show who is available before a level starts.

This is useful whichever view is chosen.

## Questions for the owners

1. One flight height, or is climbing and diving important to you?
2. Is the surprise of a new view worth the extra work and the harder reading?
3. Should the first Lien level replace the present opening scene, or come after it?
4. Do Happyday and Pitlio both appear in the same level, or one each?
5. Is a Lien level part of the vertical slice, or the first thing after it?

The vertical slice covers one world so far, so the only transition that would fit in it is the escape before World 1.
