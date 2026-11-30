# Mayar and Adam — realistic cinematic character pipeline

## Non-negotiable art direction

Mayar and Adam must be original, realistic human 3D characters. The visual target is the fidelity level of *Where Winds Meet*: natural human proportions, believable facial anatomy, detailed skin and eyes, strand-based or carefully groomed hair, physically based fabrics and materials, and natural body/face animation.

No cartoon, anime, chibi, toy-like proportions, oversized facial parts, primitive armor silhouettes, or procedural sphere-based faces are accepted as final character art.

## Protected source asset

Mayar's owner-supplied female base mesh is the approved starting point. Its original binary must remain untouched and must never be overwritten by a generated replacement.

Expected source location when supplied to the build workspace:

`SYSTEM-WORLD/assets/characters/source/mayar_base_female.glb`

The repository also contains a **code-generated Mayar candidate** restored from `feature/system-character-creator-foundation-20261130` into this branch. Its editable Blender source and GLB are `SYSTEM_Mayar.blend` and `SYSTEM_Mayar.glb`. It is a usable integration candidate, not proof of cinematic approval; its procedural base construction still needs face, hair, clothing, deformation, and visual-quality review. It is not the user's protected 163-bone original source.

The repository also contains the non-destructive preparation script:

`SYSTEM-WORLD/tools/blender/prepare_mayar_base_mesh.py`

It only imports, audits, adds provenance metadata, and exports a separate candidate. It does not sculpt the face, change the rig, improve weights, create hair, add clothing, or create animation. Therefore, a successful preparation is not a cinematic-quality completion.

## Current verified repository state

- Cartoon assistant GLB/BLEND outputs and their previews were removed from the feature branch.
- Assistant scene/controller scripts remain preserved.
- Six generic humanoid GLBs remain in the character asset folders; they are not approved substitutes for the final Mayar or Adam models.
- The original owner-supplied Mayar base binary (`ميار_base_female.glb`, 163 bones) is not currently tracked; the restored `SYSTEM_Mayar.glb` is a separate generated candidate.
- The previous procedural assistant generator has been retired because its primitive-built characters do not meet the required art direction.
- Scene import, final visual approval, animation quality, and Android performance are still pending.

## Required production steps

1. Restore the exact untouched Mayar source GLB to the source location above.
2. Inspect the source mesh, UVs, materials, 163-bone rig, skin weights, face topology, and forward axis in Blender 4.3.
3. Create a separate working copy; sculpt realistic facial anatomy and refine topology without modifying the protected original.
4. Build detailed eyes, brows, eyelids, lips, ears, realistic skin shaders, groomed hair, and original modern clothing.
5. Create Adam from a verified realistic male base mesh; do not reuse a female base or invent a low-quality procedural substitute.
6. Retarget and author compatible idle, walk, run, talk, facial, and role-specific animations.
7. Export GLB candidates and validate in Godot 4.3, then inspect actual rendered close-ups and full-body views.
8. Profile texture memory, triangles, materials, draw calls, and animation cost on Android.

## Acceptance gate

A model is not called complete merely because a GLB exists, imports, or has a skeleton. Completion requires:
- visual review of face close-up, full body, hair, clothing, and neutral lighting;
- clean deformation at shoulders, elbows, wrists, hips, knees, neck, jaw, and facial controls;
- tested animation clips in Godot 4.3;
- no cartoon/stylized proportions;
- Android performance evidence.

Until these checks pass, status remains **in progress — not production approved**.

## Current integration blocker (verified on the feature branch)

The assistant directory now contains `SYSTEM_Mayar.glb` and its editable `SYSTEM_Mayar.blend`, restored from the dedicated assistant-generation branch. This resolves Mayar's missing scene resource path, but the asset remains a generated candidate pending visual/Godot review. `SYSTEM_Adam.glb` is still missing. Do not silently substitute generic NPC bases.

The six GLBs in `SYSTEM-WORLD-3D/assets/characters/` are age/sex comparison assets (adult male/female, child male/female, elder male/female). They do **not** establish the required six body-shape families (slim, athletic/muscular, broad/heavy male; athletic, medium, full female), and must not be represented as having completed that requirement.

The exact Mayar source binary has not been found in the feature branch. The source must be supplied/restored under `SYSTEM-WORLD/assets/characters/source/` with its original filename preserved (including `ميار_base_female.glb` if that is the uploaded filename). Never rename, overwrite, or replace the protected original as part of preparation.
