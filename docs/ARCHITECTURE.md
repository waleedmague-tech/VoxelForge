# Architecture

This document explains how the pieces fit together and why they are built that way. File links are relative to the repository root.

## 1. The trust boundary

The client has exactly one way to change game state: a `RemoteFunction` named `Command`, called as `Command(name, args, revision)` ([`Server.server.luau`](../src/server/VoxelWorld/Server.server.luau)).

```
client ──Command(name, args, rev)──▶ CommandRequest.validate ──▶ per-player throttle ──▶ Rules.apply / Battle
```

- [`CommandRequest`](../src/server/VoxelWorld/CommandRequest.luau) is a vocabulary check: the command must be a known name, arguments must be a flat table of numbers, strings and booleans with bounded length and count, numbers must be finite, and the revision must be a safe integer. Domain rules then validate meaning (for example, "is this Voxel actually yours and not currently in use").
- Player-supplied text (nicknames) is filtered server-side with `TextService` before it is stored.
- The public command vocabulary is listed once in `CommandRequest`; `Rules` and `Social` handle the commands. A test case in the validation suite checks that client-shaped arguments are accepted and invalid shapes rejected.

## 2. Persistence

A player profile is a plain table (version 2) holding collection, party, bag, badges, battle state and settings. Saving is built around three ideas.

**Revision-checked transactions.** Every commit goes through `UpdateAsync` and only applies if the stored revision still equals the one the session read ([`Profiles.commit`](../src/server/VoxelWorld/Profiles.luau)). Each commit carries an operation ID (`lastOp`), so a retried commit whose first attempt actually succeeded is recognised and returns the saved value instead of applying twice.

**Session fencing.** Opening a profile stamps a session token into it. A commit from a session whose token no longer matches is refused and the old session is marked revoked ("fenced out"), so two servers cannot both believe they own a player.

**Deferred saves.** Battle turns change state many times a minute. They update the live profile in memory and flush in the background against the last confirmed revision, so a slow DataStore never stalls a turn ([`Sessions`](../src/server/VoxelWorld/Sessions.luau)).

Migrations are explicit: `P.migrate` upgrades version 1 profiles and completes older move decks without losing spent PP or move order.

Trades use a second store as a ledger ([`Social`](../src/server/VoxelWorld/Social.luau)) so a trade interrupted after one side settled can be recovered on reconnect rather than duplicating or deleting a creature.

## 3. Battle engine

[`Battle`](../src/server/VoxelWorld/Battle/init.luau) takes teams and per-round commands and returns an ordered list of **events** (`windup`, `strike`, `impact`, `damage`, `heal`, `status`, `faint`, `switch`, and so on).

- Turn order is sorted by priority, then effective speed (stat stages, status modifiers, ability bonuses), then a random tie-break.
- Moves are data ([`Content/Moves`](../src/server/VoxelWorld/Content/Moves)): element, class, power, accuracy, priority, uses, a `BehaviorId` and optional `Effects`. Behaviors live in [`MoveBehaviors`](../src/server/VoxelWorld/Battle/MoveBehaviors.luau), status/stat/weather effects in [`MoveEffects`](../src/server/VoxelWorld/Battle/MoveEffects.luau), and creature traits in [`Abilities`](../src/server/VoxelWorld/Battle/Abilities.luau).
- At module load, every move is checked: its behavior must exist, self-targeting moves must have a resolver or effects, and every referenced status, stat and weather must be defined. A typo in content fails at startup, not mid-battle.
- Wild encounters, trainer battles, raids (co-op) and duels (PvP) use the same engine with different team and ownership setups.

## 4. Content and its contract with presentation

Creatures ([`Content/Creatures`](../src/server/VoxelWorld/Content/Creatures)) and moves are registered in [`Content`](../src/server/VoxelWorld/Content/init.luau). The Studio-only [`PresentationContracts`](../src/server/VoxelWorld/Validation/PresentationContracts.luau) check walks that registry and verifies that each move has a renderer, an animation entry and sound cues. Adding a move without its presentation is caught by the test suite rather than by a player seeing nothing.

## 5. From events to what the player sees

```
battle events ──▶ MeadowTimeline.build ──▶ marks {at, kind, move, duration}
                                              │
                      ┌───────────────────────┼────────────────────────┐
                      ▼                       ▼                        ▼
            MeadowChoreography         MoveRenderers              VoxelMoveSFX
        (creature poses from        (registry: module name,     (cues at renderer times)
         AnimationCatalog beats)     context, own-sound flag)
```

- [`MeadowTimeline`](../src/shared/MeadowTimeline.luau) turns the server's event list into timed marks.
- [`MeadowChoreography`](../src/shared/MeadowChoreography.luau) poses creatures using **fractions of rig height** (`forward`, `lift`, `pitch`, `head`, `tail`, `lf`/`rf` legs and so on). Fields a body doesn't have are ignored, so one pose table works for every creature family and size.
- [`AnimationCatalog`](../src/shared/Presentation/Animations/AnimationCatalog.luau) records each move's beats (wind-up, release, contact, end). Each move's pose module (for example [`RiptidePoses`](../src/shared/Presentation/Animations/RiptidePoses.luau)) also exports a `Path` timing table, which the move's renderer imports. Animation and VFX therefore read the same numbers.
- [`MoveRenderers`](../src/shared/Presentation/VFX/MoveRenderers.luau) maps a move to a renderer module and declares its calling context.

### MoveKit

A renderer calls `Kit.new(parent, ctx, {name, life})` and then declares emitters, bursts, windows (an emitter that is on between two times), timed callbacks and per-frame functions. `K:run()` drives them from one clock and cleans up on completion or cancellation. Properties worth knowing:

- Emitters are built from compact measured records (`Kit.expand` turns short keys into `ParticleEmitter` properties), so look and timing stay data rather than code.
- `K.low` is true on weak devices or distant effects: particle rates drop and bursts shrink.
- `ctx.manual` returns a stepper instead of starting a clock, which allows frame-exact review and regression checks.
- `Kit.preloader` collects the textures a renderer needs so they can be loaded before first use.

### PodRig

Imported Blender models arrive as MeshParts joined by Motor6Ds. [`PodRig`](../src/shared/Presentation/VFX/Renderers/Riptide/PodRig.luau) reads those joints once, then solves the chain itself each frame (`partWorld = parentWorld * C0 * T * C1:Inverse()`), applying uniform scale. Individual joint frames can be overridden, which is how the Rip Eel's spine follows the trail of its head. Parts stay anchored, so there is no physics cost.

## 6. Client structure and quality

- **HUD API.** [`HudApi`](../src/shared/VoxelHud/HudApi.luau) is the single integration surface between gameplay code and the HUD: game code pushes state in and listens to request signals; the HUD never talks to remotes. The same pattern is used for menus (`ShopApi`, `JournalApi`, `MapApi`, ...).
- **Adaptive quality.** [`MeadowGraphicsPreference`](../src/client/Environment/MeadowGraphicsPreference.client.luau) samples actual render time and moves between quality tiers only after sustained load, recovering slowly to avoid flapping. An explicit quality setting always wins.
- **Accessibility.** Menus read `GuiService.ReducedMotionEnabled` and shorten or skip tweens.
- **Loading.** [`LoadingApi`](../src/first/VoxelLoading/LoadingApi.luau) reports only real progress and has a failsafe so a hung load can never trap a player on the loading screen.

## 7. Pipelines

**Models.** Python generators in [`tools/blender`](../tools/blender) run headless in Blender: occupancy and colour grids in NumPy are meshed into exposed faces with a stud texture, assigned to bones, rendered to review sheets, and exported as a rigged GLB with one mesh per bone and separate emissive pieces.

**Audio.** Prompt files go to a text-to-sound model; the result is trimmed, faded, normalised and measured for its onset ([`make_move_sfx.py`](../tools/audio/make_move_sfx.py)). In the game, each cue is level-matched by measured loudness and played from a pre-loaded voice, so timing does not depend on loading.

**Review.** Effects are checked in the running game: record a video through Studio, extract frames, and view them as a contact sheet ([`vframes.py`](../tools/video/vframes.py)). Frame sheets are how scale and composition problems were found in the [Riptide case study](CASE_STUDY_RIPTIDE.md).

## 8. Known trade-offs

- Older server modules are written in a dense style (short names, several statements per line). Newer modules (HUD, loading, Move Lab) use longer names and comments. Normalising the older ones would be worthwhile.
- Naming is uneven: several client libraries carry the `Meadow` prefix (the name of the first world).
- This is an extract: licensed particle data, audio and art are not included, so renderers cannot run without supplying equivalents.
