# SYSTEM WORLD — Humanoid Character Assets

## Mayar — 163-bone base (work-in-progress integration)

The supplied Mayar base model is preserved in the import package:
`Mayar_163Bone_Godot_Import_Package.zip`.

Verified source-file facts:
- GLB 2.0 container.
- One skin with exactly 163 joints.
- Two mesh objects and seven skinned primitives.
- 109,064 triangles (above the repository's 85,000-triangle mobile target).
- Zero embedded animation clips.

This is a base mesh, not a finished cinematic character. Face identity, hair, clothing, material refinement, animation authoring, visual review, and mobile optimization remain separate work items. Do not describe this base as a finished realistic character until those passes are complete.

## Facial rig integration — implemented, visual tuning pending

The Mayar production loader now attaches `scripts/mayar_facial_motion.gd` to the original 163-bone skeleton. It binds the verified facial joints for jaw, lips, tongue, eye direction, eyelid/orbicularis muscles, and cheek/smile muscles (42 facial joints found by the runtime test).

Implemented bone-driven controls:
- Expressions: neutral, happy, sad/concerned, surprised, serious, shy, and thinking.
- Procedural talking jaw/lip motion while dialogue is active.
- Automatic blink timing and independent eye-look direction.
- Personality controller forwards emotion and dialogue state to the facial driver.
- Production-scene CI verifies jaw articulation, smile-muscle movement, talking motion, eye direction, and return to neutral rest poses.

This is a skeletal expression layer, not a finished facial sculpt. Natural skin/eye shading, eyelid and lip surface deformation, facial blendshapes, phoneme/audio-synced lip sync, hair, and visual review on the target phone remain pending. Headless CI verifies the rig controls but cannot certify that the expressions look natural.

## Godot 4.3 integration

- Scene: `scenes/miyar_character.tscn`.
- Loader: `scripts/mayar_glb_model_loader.gd`.
- Preferred runtime asset: `res://assets/characters/Mayar_Base_Female.glb`.
- Supported fallback: the loader reads the exact GLB member directly from `res://assets/characters/Mayar_163Bone_Godot_Import_Package.zip` using ZIPReader and imports it through GLTFDocument. The ZIP is not unpacked or modified at runtime.
- The loader rejects the model if no Skeleton3D exists or if its bone count is not exactly 163. It does not synthesize a replacement avatar when the asset is absent or invalid.
- Mayar remains a stationary guide by default; following is not enabled automatically.

The runtime ZIP fallback means the checked-in import package can be used without manually uploading a second copy of the binary GLB. The isolated CI validator supports both the standalone GLB and the same ZIP member.

### Verification record

- GitHub Actions run #115 — **success** (Godot 4.3; commit `d6d1625`).
- All 13 workflow steps completed successfully.
- Standalone GLB import and exact 163-bone check — passed.
- ZIP-only fallback import and exact 163-bone check — passed.
- Production loader exercised against the ZIP fallback — passed.\n- Full production scene loaded in Godot 4.3; stationary-guide default and exact 163-bone runtime model — passed (`tools/test_mayar_production_scene.gd`).
- Approved PBR material palette definitions (skin, hair, black cloth, antique gold, sapphire, sheer cape, and boot leather) — passed (`tools/test_mayar_material_library.gd`).
- Material palette is currently a reusable library only; the source GLB has two mesh objects/seven skinned primitives but no authored hair/clothing component separation, so these materials are not yet assigned to final character parts.
- Android device visual/performance validation — not yet run.

## Remaining character work

The supplied base mesh is not the final cinematic Mayar. Face identity, hair, clothing, material refinement, animation authoring, visual review, and mobile optimization remain pending. The source currently contains no animation clips and exceeds the project's stated 85,000-triangle mobile target.

## Existing shared humanoid assets

The generic NPC/player base models remain:
- `SYSTEM_Humanoid_Male.glb`
- `SYSTEM_Humanoid_Female.glb`
- Child and elder variants.

Do not replace or delete these shared assets as part of Mayar's integration.
