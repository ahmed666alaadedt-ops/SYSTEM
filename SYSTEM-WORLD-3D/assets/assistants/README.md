# Mayar & Adam — Cinematic Hero Asset Status

## Art direction

Mayar and Adam are original, realistic human characters. The visual-fidelity target is comparable to *Where Winds Meet* in anatomy, face construction, skin response, grooming, clothing construction, lighting and animation quality. This is a quality benchmark only; do not copy its characters, likenesses, costumes or proprietary assets.

Cartoon, anime, toy-like, robotic, mannequin-like, low-poly or primitive-assembled figures are not acceptable final hero assets. Primitive/procedural bodies may be used only as temporary technical placeholders.

## Protected and approved references

- **Mayar source:** owner-approved `mayar_base_female.glb`, 163-joint GLB. The exact binary is not currently present in this branch. Expected protected source path: `SYSTEM-WORLD/assets/characters/source/mayar_base_female.glb`. Preserve the original byte-for-byte and create a separate working copy before any work.
- **Adam reference:** `ADAM_APPROVED_VISUAL_REFERENCE.md` records the approved young-adult male identity: naturally tousled black hair, neat dark beard, realistic face, black/navy combat coat and armor, restrained gold hardware and cyan SYSTEM insignia. It is a design description, not a mesh.
- **Hero destinations:** `SYSTEM_Mayar_Hero.glb` and `SYSTEM_Adam_Hero.glb` under `SYSTEM-WORLD-3D/assets/assistants/hero_characters/`. The destination folder and both GLBs are currently absent.

## Verified branch inventory (2026-12-01)

- Present: this pipeline document and the Adam visual-reference document.
- Present: six generic humanoid GLBs under `SYSTEM-WORLD-3D/assets/characters/` (adult male/female, child male/female, elder male/female). These are general age/gender bases, not approved Mayar/Adam hero models and not the six requested body-shape families.
- Present: `MAYAR_BASE_MESH_HANDOFF.md` and `prepare_mayar_base_mesh.py` in `SYSTEM-WORLD/`. The script audits and exports a separate candidate; it does not sculpt or improve the source.
- Present: the hero production specification and Godot structural validator.
- Missing: protected 163-joint Mayar source binary, hero GLB outputs, and Adam production mesh.
- Not verified: Godot 4.3 import, hero deformation, visual acceptance, or Android performance for these hero assets.

Do not treat an older procedural Mayar/Adam candidate, a generic humanoid, a design image, or a passing structural check as cinematic completion.

## Production pipeline

1. Restore and checksum the exact Mayar source GLB. Never overwrite it.
2. Inspect topology, UVs, materials, skeleton, skin weights and forward axis in Blender 4.3.
3. Create a separate Mayar working copy; sculpt realistic facial anatomy and produce production topology.
4. Build realistic eyes, eyelids, brows, lips, ears, skin materials, groomed hair and original contemporary/fantasy clothing.
5. Build Adam from a suitable realistic male source mesh while matching the approved identity and outfit reference.
6. Rig body, fingers, face, hair and clothing attachments; test shoulders, elbows, wrists, hips, knees, neck, jaw and eyes.
7. Create natural idle, blink, gaze, speech, walk, run, turn, interaction and role-specific animations.
8. Export separate GLB 2.0 hero assets with close-up and Android LODs.
9. Import into Godot 4.3; inspect close-up, front, side, three-quarter, back and in-motion views.
10. Profile texture memory, triangles, draw calls and frame time on Android.

## Acceptance gates

A hero is complete only after all gates pass:

- Source integrity and provenance are documented.
- Valid skinned mesh, skeleton, face controls and animation library.
- Clean deformation and no severe clipping/pinching.
- Human realism passes visual review in actual renders and Godot.
- Godot 4.3 import and scene instantiation pass.
- Android performance is measured.
- Owner approves the final result.

## Current status

**In progress — neither Mayar nor Adam is production-approved.** The next asset-dependent step is to restore the exact Mayar source binary. Adam's approved identity is documented, but a suitable male source mesh and the actual hero GLB still need to be produced. Keep all existing assets and branches intact; do not merge to `main` as part of this work.
