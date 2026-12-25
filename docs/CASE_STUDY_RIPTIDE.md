# Case study: reworking the "Riptide" move

*A move in the tide element, about 8.8 seconds long. Three iterations.*

## The brief

A tier-3 water move. The first version was built from the water layers of the earlier tide moves, and I rejected it: it "doesn't feel like it has its own identity."

## Iteration 1: give it a cast

The idea: a rip current is something alive, so build characters for it. Five rigged stud-voxel models were generated in Blender ([`tools/blender/riptide_pod`](../tools/blender/riptide_pod)):

- **Rip Eel**: the current itself. Bursts from the slam, arcs over the arena, coils up the target.
- **Tide Minnows**: a school that escorts the eel and then orbits.
- **Whirl Conch**: the eye of the whirlpool.
- **Tide Manta**: circles above the arena.
- **Sea Stars**: pop out of mini whirlpools and dance.

![The five models](img/riptide_cast.jpg)

I approved the models. Then I played the move.

## Iteration 2: right models, wrong staging

My feedback was that the models were good but "how they are used and the animations suck". Rather than guess, I recorded the move and extracted frames at fixed intervals ([`tools/video/vframes.py`](../tools/video/vframes.py)).

![Version 2, a frame about every 0.9 s (video timestamps)](img/riptide_v2_too_big.jpg)

Three problems were obvious in the frames:

1. **Scale.** Creatures were sized from the *caster* (2.1 studs tall). The target was 6.4 studs tall and the two stand 15 studs apart, so everything was two to four times too large.
2. **No composition.** Creatures flew independent paths. There was no single picture that said "riptide".
3. **Foam.** Large white floor effects, scaled by the same wrong number, hid the models.

## Iteration 3: one picture, one scale

**Composition.** The move becomes a living whirlpool funnel around the target. Eel 1 bursts out of the floor at the slam, arcs over the arena and climbs the funnel wall. A second eel bursts out behind the target and forms a double helix. Minnows escort the first eel, then form three counter-rotating rings. The conch hangs in the eye, and at the finale everything spirals up and out.

**One scale.** Every size derives from one number, `u`, the target's height:

| Element | Size |
|---|---|
| Funnel height | `clamp(1.55 u, 5, 10)` studs |
| Funnel radius (base / top) | `0.5 u + 0.7` / `0.95 u + 1.2` |
| Eel length | `3.2 u` |
| Minnow / manta / conch / star | `0.085 u` / `0.10 u` / `0.065 u` / `0.075 u` |

A new target size now rescales the whole move.

**One clock.** The renderer imports its timing from the animation module (`RiptidePoses.Path`), so the caster's slam, the eel's burst and the foe's reaction land together.

**Motion that reads as alive** ([`PodRig`](../src/shared/Presentation/VFX/Renderers/Riptide/PodRig.luau) and the renderer):

- The eel's spine follows the trail of its head, so the body goes where the head went.
- A body wave travels down the spine and the joints lean into turns.
- Water ribbon trails attach to heads, tails, wingtips and minnows.

**Less clutter.** Floor foam rings and ground bursts were reduced and kept below the model line, so the characters read.

![Version 3, a frame about every 0.7 s (video timestamps)](img/riptide_v3_funnel.jpg)

## How it was checked

- **Loads in the engine.** After the final edit, the module is required in Studio, and the move is played in a test arena. No script errors; the effect's folder is empty after the move (nothing leaked).
- **Frames.** Video capture, then contact sheets as above. The camera had to be set in the same call that triggers the move (Studio resets it between calls), which took some trial and error to find.
- **Not yet verified.** Motion smoothness at full frame rate (the capture tool records about 10 fps), the exact particle and part budget, and whether the second eel's colour tint is visible enough. Sound is intentionally not started until the visuals are approved.

## What I took from it

- Derive sizes from the thing the effect is *about* (the target), not from whoever is casting.
- Establish one composition first; add detail only after it reads.
- Review from recorded frames at a fixed interval. Whole-effect problems (scale, clutter) are invisible while you are inside the effect and obvious on a contact sheet.
- When feedback is vague, ask what changed between the version you liked and the one you didn't, and diagnose from evidence.
