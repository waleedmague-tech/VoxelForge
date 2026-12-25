# Gust — voxel-first remake

Standalone Blender animation preview for VOXEL WORLD. All geometry, materials, and textures in this folder are original and built for this move. It does not import any existing move artwork or timing, and does not touch Roblox Studio.

## VFX Vault Pro references used

- `Effect Studies/Tornado burst recreation/Tornado burst recreation.md`, section 8, **Measured 2026-11-13**: staged charge, sustained layered wind sheets, staggered arcs, ground swirl, final expansion, and short dust tail. Roblox dimensions and asset values are not treated as Blender measurements; timing and visual hierarchy are adapted to this move.
- `Effect Studies/Tornado breakdown/Tornado breakdown.md` and its `tornado2_top.jpg` / `tornado2_side.jpg` images: tapered volume, dense curved wind bands, and a ground skirt. The Blender funnel keeps a clear view of the target and adds voxel markers for the requested style.
- `Effect Studies/Mint whirlwind cast/Mint whirlwind cast.md`: measured layering and sequencing for wind cones, arcs, charge glows, sparkles, and final burst. Its Roblox-specific assets and implementation are not copied into Blender.
- `Blender to Roblox Workflows/Blender to Roblox Workflow.md`: used only to keep Blender geometry and textures transferable later; no Roblox import or Studio integration was performed.

## Beat sheet (24 fps, 6.4 seconds)

| Time | Beat |
|---|---|
| 0.00–0.42 | Mint-and-ivory voxel wings assemble and flap; Fox lifts as stepped pressure ripples push across the floor. |
| 0.68–1.40 | Fox looks up; a mint-white, voxelized air core forms and grows at the muzzle. |
| 1.20–1.95 | Four small winged wisps enter in staggered order, circle faster, and send gold energy tiles into the core. |
| 1.95–2.28 | The sphere compresses and shifts cyan-blue; its wind bands tighten as Fox aims. |
| 2.28–2.90 | The voxel orb travels forward with an attached, synchronized layered gust wake and speed tiles. |
| 2.90–3.78 | A broadening, open-center vortex wraps around the target; the target turns and rises inside it. |
| 3.78–4.50 | A voxel pressure rupture blooms outward and up; the target is launched clear of the center. |
| 4.50–5.05 | The target arcs down, lands with block dust, and slumps. |
| 5.05–6.40 | The target recovers, wobbles with orbiting dizzy marks, shakes its head, and settles. |

## Adapted layer plan

| Beat role | Layers in this Blender build | Vault basis / transfer boundary |
|---|---|---|
| Lift and charge | Voxel wings, paw-pressure rings, textured mint core, four winged wind wisps, inward gold seeds | Original elements from the supplied Fox move brief; the measured whirlwind timing supports the staged charge, not its Roblox assets. |
| Launch | Cyan voxel core, textured wind envelope, directional voxel speed flecks | The measured wind-sheet and arc hierarchy in `Tornado burst recreation.md` informs direction and taper; original Blender geometry and textures. |
| Tornado | Breathing tapered volume, offset wind veils, segmented voxel helices, uneven orbiting chips, broken ground swirls, restrained dust | `Tornado breakdown.md` and `Mint whirlwind cast.md` inform the cone, curved bands, ground skirt, and staggered arcs; no Roblox IDs or code are reused. |
| Hit and recovery | Sideways voxel rupture fan, expanding pressure rings, impact dust/debris, target launch, fall, slump, dizzy orbit and head shake | The vault's final expansion / ground release timing informs the beat; target choreography follows the supplied prompt. |

The user brief determines the character actions and mint/ivory/cyan/gold palette. The VFX Vault references determine the wind layering and beat structure. All visual assets here are authored in Blender.
## Palette and production notes

- Mint, ivory, cyan-blue, deep green, and restrained gold; no red.
- Base-color textures and ordinary lit materials, not emissive shaders.
- Effects use curved textured wind sheets plus stepped voxel pieces, so the broad air silhouette stays readable while keeping the VOXEL WORLD block language.
- The scene includes a voxel Fox stand-in and a voxel opponent, not the live game models. The Blender effect is original work; it does not copy vault textures, meshes, asset IDs, or code. Use the same battle camera throughout.

## Rebuild

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --factory-startup --python '<local path>'
```




