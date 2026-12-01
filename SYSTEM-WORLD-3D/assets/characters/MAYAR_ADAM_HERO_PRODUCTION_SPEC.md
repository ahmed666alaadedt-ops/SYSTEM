# SYSTEM WORLD — Mayar & Adam Hero Character Production

Status: production specification and Godot acceptance gate. This document does not claim that either hero model is complete.

## Visual target
Build two original, realistic human hero characters at a visual-fidelity target comparable to Where Winds Meet. The benchmark applies to anatomy, facial construction, skin response, grooming, clothing construction, lighting and animation quality only. Do not copy its characters, likenesses, costumes, proprietary assets or distinctive designs.

Cartoon, anime, toy-like, robotic, low-poly, primitive-assembled or mannequin-like figures are rejected as final assets. A procedural capsule/ellipsoid body may be used only as a temporary technical placeholder and must never pass hero-character acceptance.

## Canonical working assets
- Mayar: `res://assets/assistants/hero_characters/SYSTEM_Mayar_Hero.glb`
- Adam: `res://assets/assistants/hero_characters/SYSTEM_Adam_Hero.glb`

Keep source files and working exports separate. Never overwrite source art. Keep previous ZIP/Blend/GLB candidates as review material; do not silently promote or delete them.

## Mayar source protection
The owner-approved `mayar_base_female.glb` (163-joint source) is protected. When available, copy it into a separate working directory before any modification. Preserve its original geometry, armature and weights; develop the hero result on a derived copy. Do not substitute a 45-joint generic female rig and call it the approved source.

## Character-specific identity
### Mayar
- Original female identity, realistic adult anatomy and natural facial proportions.
- Detailed face: skull/jaw, eyelids, tear line, lips, ears, nose, brows and subtle asymmetry.
- Natural skin shader with controlled roughness and subtle tonal variation.
- Groomed hair with believable hairline, layered volume and motion.
- Original contemporary/fantasy wardrobe with real fabric construction, seams, folds and fit.
### Adam
- Rebuild from the owner-approved Adam visual identity reference.
- Original male identity, realistic adult anatomy and natural facial proportions.
- Same face, skin, grooming, clothing and deformation quality gates as Mayar.

Do not add agal, shemagh, dishdasha or similar traditional Arab garments.

## Production requirements
1. Create and sculpt detailed human topology in a real character DCC workflow; do not attempt to reach hero quality by assembling primitive meshes in GDScript.
2. Build clean deformation topology and a production skeleton. Include hands/fingers, feet, spine, neck, head, jaw, eyes and facial controls.
3. Skin weights must be tested at shoulders, elbows, wrists, hips, knees, neck and face.
4. Produce high-quality PBR skin, eye, hair, fabric, leather and metal materials. Provide appropriate texture resolution and mipmaps.
5. Groom hair as layered strands/cards or an equivalent production groom, with camera-distance LODs.
6. Create layered, fitted clothing with thickness, seams, folds and rig-aware attachments. Avoid clipping during motion.
7. Include natural idle breathing, blink, gaze, facial speech, walk, run, turn, sit, interaction and combat clips.
8. Author close-up and full-body LODs suitable for Android. Keep hero close-up detail while profiling texture memory, triangle count, draw calls and frame time.
9. Export GLB 2.0, import in Godot 4.3, inspect all materials and animation tracks, and capture front/side/three-quarter/back/face-close-up/in-motion evidence.

## Godot integration
Keep each hero's identity and asset path separate. Runtime code must load the canonical GLB and report a clear error if it is missing; it must not silently replace a missing hero with a generic NPC or primitive figure.

## Acceptance gates
- Source integrity: original sources untouched and working copies separate.
- Structural: valid GLB, skinned meshes, skeleton, facial controls and animation library.
- Deformation: pose tests pass without broken joints, severe pinching or clipping.
- Visual: actual renders/in-engine captures pass human realism review from required angles.
- Runtime: Godot 4.3 import and Android performance profile pass.
- Final approval: owner review. No automated structural check alone can mark either character cinematic-complete.

## Current checkpoint
This file establishes the build contract and canonical asset destinations only. It does not create the sculpt, textures, groom, clothing, rig or animation data. Until real hero GLBs are produced and pass the gates above, both characters remain in production and are not complete.
