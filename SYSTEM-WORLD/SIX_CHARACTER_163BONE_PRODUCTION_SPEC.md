# SYSTEM WORLD — Six Realistic Humanoid Body Bases

Status: production requirements and validation gate only. This document does **not** claim that the five missing GLB models have been generated.

## Locked roster

1. Mayar — athletic female; canonical source: `ميار_base_female.glb`, 163-bone source supplied by the project owner. Keep the original immutable; work only on a copy.
2. Medium-build female.
3. Curvy / fuller-build female.
4. Slim male.
5. Muscular male.
6. Large / stocky male.

## Visual acceptance

- Human-proportioned, realistic, cinematic presentation; no cartoon, primitive mannequin, low-poly or placeholder bodies.
- Distinct facial anatomy, eyes, ears, hands and feet; detailed hair and separate wearable clothing/boots where appropriate.
- PBR materials with believable skin, hair and fabric response. Avoid a single flat material over the whole body.
- The five new bodies must be distinct silhouettes, not five renamed copies of one generic mesh.
- Shared animation compatibility is preferred, but every exported model must be checked for deformation at shoulders, elbows, wrists, hips, knees, ankles, neck and jaw.

## Rig and animation gate

Every approved GLB must contain exactly one skin with exactly 163 joints. Mesh primitives must include JOINTS_0 and WEIGHTS_0 and be attached to that skin. The required animation set is idle, walk, run, jump and attack. Extra facial clips are welcome but do not replace these five.

A matching joint count alone is insufficient: the hierarchy, skin weights, deformation, bind pose and animation playback must also be inspected in Blender/Godot.

## Free-first production route

1. Prefer Blender (GPL, free/open source) for mesh cleanup, retopology, rig edits, weight painting, animation and GLB export.
2. Reuse only source meshes whose license permits the intended game/commercial use; record the exact source and license before adoption.
3. Use free model-generation quotas only when the provider explicitly confirms the job is free. Do not submit a metered job, upload private assets to a third party, or use paid credits without owner approval.
4. If a free generator produces an unrigged mesh, label it as an unrigged work-in-progress. Do not present it as a game-ready character or claim it has 163 bones.
5. Validate each GLB with `tools/validate_character_163.py`, import it in Godot 4.3, inspect the showcase scene, then test on Android.

## Current truth

- Mayar's canonical 163-bone source is accepted and must remain untouched.
- The five other body bases are not marked complete by this specification.
- The repository's existing generic humanoid GLBs are not automatically accepted as the five requested body types; they must pass the strict rig gate and visual review.
- No paid generation is authorized by this workflow.
