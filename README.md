# VoxelForge

**A server-authoritative game backend, a real-time VFX and animation framework, and an automated art-to-engine pipeline.**

![The Riptide cast: five rigged stud-voxel models built in Blender](docs/img/riptide_cast.jpg)

This repository is an extract of the systems and tooling from a multiplayer game I'm building. It covers the full stack, from a transactional server backend to the particle choreography of a single effect:

| Area | What it shows | Size |
|---|---|---|
| **Server** (`src/server`) | Server-authoritative battle engine, transactional profile saves, trading, raids, duels, a 39-case validation suite | 71 modules, ~4,600 lines |
| **Presentation** (`src/shared/Presentation`) | A data-driven VFX framework, 20 move renderers, 21 animation modules, a layered SFX mixer | ~15,500 lines |
| **Client UI** (`src/client`, `src/shared/VoxelHud`) | HUD, menus, battle UI, loading screen, adaptive quality, reduced-motion support | 42 scripts, ~11,000 lines |
| **Pipeline** (`tools/`) | Blender model generators, Open Cloud upload, SFX generation, frame-review tools | ~2,900 lines of Python |

In total: **210 Luau modules (about 38,000 lines)** plus the tooling. All of it is Luau or Python; none of it is generated game content.

> **Status:** active project, shared for review. It is an extract and will not run standalone: licensed art, audio and third-party packs are excluded (see [NOTICE.md](NOTICE.md)), and all asset IDs are zeroed.

## Highlights

### 1. A server that treats the client as hostile
The client only ever sends `Command(name, args, revision)`. Everything else is decided on the server.

- [`CommandRequest`](src/server/VoxelWorld/CommandRequest.luau) rejects unknown commands, oversized payloads, non-finite numbers and bad revisions before any game code runs.
- [`Profiles`](src/server/VoxelWorld/Profiles.luau) and [`Sessions`](src/server/VoxelWorld/Sessions.luau) save through revision-checked `UpdateAsync` transactions with idempotent operation IDs, session fencing (a second server cannot overwrite a live session) and versioned migrations.
- Slow DataStore writes never block a battle turn: changes are deferred and flushed against the last confirmed revision.
- [`Rules`](src/server/VoxelWorld/Rules.luau) and [`Battle`](src/server/VoxelWorld/Battle/init.luau) are plain Luau modules that operate on the profile table, so the validation suite can drive them directly with fake DataStores.

### 2. Tests that inject failures
[`Validation`](src/server/VoxelWorld/Validation/init.luau) runs 39 cases against fake DataStores that fail on demand. Examples: a lost write acknowledgement, a trade interrupted after one side settled, a raid member who disconnects mid-turn, a committed trade whose ledger write is lost. The same suite checks that every move definition has a renderer, an animation and sound cues ([`PresentationContracts`](src/server/VoxelWorld/Validation/PresentationContracts.luau)).

### 3. Data-driven battle engine
Moves are small data files ([`Content/Moves`](src/server/VoxelWorld/Content/Moves)) that name a behavior, effects and a class. The engine resolves priority, speed, accuracy, type matchups, status, weather and abilities, and **fails at load time** if a definition references something that doesn't exist. A battle turn returns a list of events; the client turns that list into a timeline of animation, VFX and sound.

### 4. A real-time VFX framework
[`MoveKit`](src/shared/Presentation/VFX/Renderers/MoveKit.luau) builds particle emitters from compact records, schedules them on one clock, moves projectiles, drives lights and cleans everything up. A renderer declares *what happens when*; the kit handles the rest.

- One **timing table per move** is shared by the animation module and the renderer, so a creature's wind-up and the effect it triggers cannot drift apart ([`RiptidePoses.Path`](src/shared/Presentation/Animations/RiptidePoses.luau), [`Riptide`](src/shared/Presentation/VFX/Renderers/Riptide/init.luau)).
- A **manual stepping mode** lets a script advance an effect frame by frame, which is how effects are reviewed and regression-checked.
- A **low-detail mode** scales particle counts down; it's switched automatically by a render-time sampler with hysteresis ([`MeadowGraphicsPreference`](src/client/Environment/MeadowGraphicsPreference.client.luau)).

### 5. A procedural rig solver
[`PodRig`](src/shared/Presentation/VFX/Renderers/Riptide/PodRig.luau) drives imported Blender rigs by hand: anchored parts, per-frame scale, and joint overrides, so an eel's spine can follow the path its head travelled instead of using canned keyframes. The [Riptide case study](docs/CASE_STUDY_RIPTIDE.md) shows how it was used and what went wrong first.

### 6. An art-to-engine pipeline
`Blender (voxel generators) → GLB (one mesh per bone) → Open Cloud Assets API upload → Studio import → PodRig → move timeline`. The generators in [`tools/blender`](tools/blender) build stud-voxel creatures procedurally from numpy grids, rig them, render review sheets and export for Roblox.

### 7. A sound pipeline
Prompt files → text-to-sound generation → automatic processing (fades, normalisation, onset detection) → [`VoxelMoveSFX`](src/shared/Presentation/SFX/VoxelMoveSFX.luau), which plays each cue from dedicated pre-loaded voices through a shared bus with EQ, compression, reverb and priority-based ducking. The generator is [`tools/audio/make_move_sfx.py`](tools/audio/make_move_sfx.py).

## Architecture

```mermaid
flowchart LR
  subgraph Client
    HUD["HUD and menus<br/>(VoxelHud API)"]
    PRES["Presentation<br/>(event list to timeline)"]
    VFX["VFX renderers<br/>(MoveKit)"]
    SFX["SFX mixer<br/>(VoxelMoveSFX)"]
  end
  subgraph Server
    CMD["CommandRequest<br/>validate and throttle"]
    RULES["Rules and Battle engine"]
    SOC["Social: trades, raids, duels"]
    SESS["Sessions and Profiles<br/>revision-checked saves"]
  end
  DS[("DataStores")]
  HUD -->|"Command(name, args, rev)"| CMD --> RULES --> SESS --> DS
  SOC --> SESS
  RULES -->|"battle events"| PRES
  PRES --> VFX
  PRES --> SFX
```

More detail in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Repository map

```
src/
  server/            ServerScriptService: VoxelWorld (rules, battle, saves, social, content, validation)
  shared/            ReplicatedStorage: Presentation (VFX, SFX, animations), VoxelHud, Meadow* client libraries
  client/            StarterPlayerScripts: menus, field HUD, battle HUD, environment, dev tools
  first/             ReplicatedFirst: loading screen
  server_storage/    development helpers
tools/
  blender/           stud-voxel creature generators (Riptide pod, Storm Wyrm, Gust, Conductor)
  animation/         Blender-to-Luau sword animation builders
  audio/             move SFX generator and quality checks
  video/             frame contact-sheet tool used to review effects
  vfx/               procedural texture generator
docs/                architecture, AI workflow, case study
```

The `src` tree mirrors the Roblox DataModel (Rojo-style names: `.server.luau`, `.client.luau`, `init.luau`).

## A ten-minute tour

1. [`CommandRequest.luau`](src/server/VoxelWorld/CommandRequest.luau) (38 lines): the trust boundary.
2. [`Profiles.luau`](src/server/VoxelWorld/Profiles.luau) + [`Sessions.luau`](src/server/VoxelWorld/Sessions.luau): saves that survive failures.
3. [`Battle/init.luau`](src/server/VoxelWorld/Battle/init.luau): the turn resolver.
4. [`Validation/init.luau`](src/server/VoxelWorld/Validation/init.luau): the failure-injection tests.
5. [`MoveKit.luau`](src/shared/Presentation/VFX/Renderers/MoveKit.luau): the VFX framework.
6. [`Riptide/init.luau`](src/shared/Presentation/VFX/Renderers/Riptide/init.luau) and [`PodRig.luau`](src/shared/Presentation/VFX/Renderers/Riptide/PodRig.luau): the framework used at full stretch.

## Built with an AI coding agent

I build this project with Claude Code. I set the design direction, review every result in the running game, and reject what isn't good enough; the agent writes most of the code and tooling. [docs/AI_WORKFLOW.md](docs/AI_WORKFLOW.md) describes how that works in practice, including the rework loop in the [Riptide case study](docs/CASE_STUDY_RIPTIDE.md).

## Tech

Luau (strict and nonstrict), Roblox Studio and Open Cloud, DataStores, ParticleEmitter/Beam/Trail, Motor6D, the Audio and SoundGroup APIs; Python, NumPy, Blender 5 (headless), OpenCV, Pillow.

## License

All rights reserved. The source is published so it can be read and reviewed; it isn't licensed for reuse. See [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md).
