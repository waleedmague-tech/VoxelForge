# Notice: what is and isn't in this repository

This repository is a **review copy** of original code. To respect other people's licences and to keep private identifiers out of a public repo, the following were removed or altered before publishing.

## Removed

| Removed | Why |
|---|---|
| Particle layer data (`*Layers` modules and similar numeric tables) | Measured from licensed third-party VFX packs. The renderer code that *composes* them is mine; the pack data is not. |
| Third-party code and asset packs: a sound-effect library module, a voxel animal pack, a toolbox item | Not mine to redistribute. |
| Baked pose, geometry and voxel data blobs, legacy baked effects | Machine-generated data with no readable logic. |
| UI layout and art tables generated from a design tool | Asset references only. |
| Generated sound files, textures, models, videos | Binary content. |

## Altered

- Every Roblox asset ID (`rbxassetid://...` and bare 9-15 digit numbers) is replaced with `0`.
- Administrator user IDs, group IDs, place IDs, local file paths and credentials are not present. API keys are read from an untracked `.env` file at run time; `.env` is in `.gitignore`.

## Dependencies you would need to run the tools

- **Blender 4.2+** (developed on 5.x) for `tools/blender` and `tools/animation`.
- The **LihFolk Stud Voxel Pack** (`brick_rig`, the stud texture) for the creature generators, and the **R6 animator pack** for `tools/animation`. These are third-party and not included.
- An **ElevenLabs API key** for `tools/audio`. Generated audio is not included.
- **Python 3.10+**, NumPy, Pillow, OpenCV (`opencv-python`) and `python-dotenv`.

## Trademarks

Roblox and Roblox Studio are trademarks of Roblox Corporation. This project is not affiliated with or endorsed by Roblox.
