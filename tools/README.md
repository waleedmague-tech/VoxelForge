# Tools

Pipeline scripts used to produce the game's art, animation and sound, and to review effects. They are developed on Windows. See [../NOTICE.md](../NOTICE.md) for external dependencies.

| Folder | What | Run |
|---|---|---|
| `blender/riptide_pod/` | Five rigged stud-voxel creatures (eel, minnow, conch, manta, sea star). `tidecore.py` holds the shared voxel toolkit; each creature is a short script on top of it. | `blender -b --factory-startup --python rip_eel.py -- render` |
| `blender/storm_wyrm_brick.py` | A long serpentine dragon with ~16 spine joints, a hinged jaw and whisker bones. | `blender -b --factory-startup --python storm_wyrm_brick.py -- render` |
| `blender/gust_voxel/`, `blender/conductor/` | Other creature generators; `GUST_BEATS.md` is the move's beat sheet. | `blender -b --factory-startup --python <file> -- render` |
| `animation/` | Blender builders for R6 sword animations that export native Roblox keyframe data. | `blender -b --python build_sword_combo.py` |
| `audio/make_move_sfx.py` | Generates a move's sound takes from a prompt file, processes them (fade-in/out, normalise, onset), and prints the onset table that the game's mixer needs. | `python make_move_sfx.py prompts.py <move>` |
| `audio/qc.py` | Reports clipping and loudness (RMS) of generated takes. | `python qc.py <out folder>` |
| `video/vframes.py` | Extracts a grid of frames from a screen recording into one contact sheet. | `python vframes.py clip.mp4 sheet.png 3.0 10.0 3 4 1800` |
| `vfx/make_ripple_tex.py` | Procedural textures for a water move: ripple rings, whirlpool disc, bloom flipbook, wave card, drop, pearl (NumPy + Pillow). | `python make_ripple_tex.py <outdir>` |

## Conventions in the Blender generators

- 1 grid cell is a fixed number of studs; the front of a model is `-Z`.
- Colours are authored as hex palettes with fixed jobs (light tops, main body, shaded sides, one accent).
- Each model is built from a NumPy occupancy grid, meshed to exposed faces, then split per bone so no mesh exceeds Roblox's triangle limit.
- Emissive parts are exported as separate pieces named `<bone>_glow<N>` so the engine can make them Neon.
