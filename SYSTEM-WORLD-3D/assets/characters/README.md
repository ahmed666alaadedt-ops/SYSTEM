# SYSTEM WORLD — Humanoid Character Assets

## Mayar — 163-bone base (work-in-progress integration)

Target runtime asset: `Mayar_Base_Female.glb` in this folder.

Verified source-file facts from the supplied GLB:
- GLB 2.0 container.
- One skin with exactly 163 joints.
- Two mesh objects and seven skinned primitives.
- 109,064 triangles (above the repository's 85,000-triangle mobile target).
- Zero embedded animation clips.

The model is a base mesh, not a finished cinematic character. Face identity, hair, clothing, material refinement, animation authoring, visual review, and mobile optimization remain separate work items. Do not describe this base as a finished realistic character until those passes are complete.

## Godot 4.3 integration

- Scene: `scenes/miyar_character.tscn`.
- Loader: `scripts/mayar_glb_model_loader.gd`.
- Expected runtime path: `res://assets/characters/Mayar_Base_Female.glb`.
- The loader checks for a Skeleton3D and logs its bone count. It does not synthesize a replacement avatar when the asset is absent.
- Mayar remains a stationary guide by default; following is not enabled automatically.

The binary GLB must be present at the target runtime path before the scene can display the model. A missing file is reported as a warning; the rest of the scene remains loadable.

## Existing shared humanoid assets

The generic NPC/player base models remain:
- `SYSTEM_Humanoid_Male.glb`
- `SYSTEM_Humanoid_Female.glb`
- Child and elder variants.

Do not replace or delete these shared assets as part of Mayar's integration.
