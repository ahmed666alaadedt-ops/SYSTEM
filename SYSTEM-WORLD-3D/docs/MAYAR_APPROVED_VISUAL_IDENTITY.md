# Mayar — Approved Visual Identity

Status: approved visual target; implementation work-in-progress.

This specification records the user's approved reference image for Mayar. It is a visual target, not a replacement mesh and not evidence that the 3D model already matches it.

## Identity lock

- Preserve the approved face identity: soft oval facial outline, balanced delicate features, large warm brown eyes, softly defined brows, small straight nose, and natural rose-toned lips.
- Skin: fair, warm-neutral complexion with realistic variation and subtle subsurface scattering. Avoid porcelain/plastic skin.
- Hair: long, dark chestnut-brown, softly wavy, with layered volume and natural strand breakup.
- Expression: calm, welcoming, confident guide; keep facial proportions stable across expressions.
- Jewelry: elegant blue gemstone drop earrings and a matching blue jewel at the collar.
- Outfit: fitted black fantasy-guild dress/armor hybrid with restrained gold piping and hardware, blue gemstone accents, high collar, sheer pale cape/sleeve fabric, and coordinated dark thigh-high boots with gold detailing.
- Palette: black, antique gold, translucent ivory, and luminous sapphire blue.
- Overall presentation: cinematic high-fantasy realism; never cartoon, chibi, low-poly, or plastic-looking.

## Godot implementation requirements

1. Keep `ميار_base_female.glb` / the imported 163-joint GLB as the untouched source. All appearance work must use a separate derived working asset.
2. Preserve the exact 163-joint skeleton and existing verified bone names. Do not run an auto-rigger or replace the skeleton.
3. Build the face, hair, outfit, accessories, and materials as separate editable components where practical; bind compatible parts to the existing skeleton.
4. Use physically based materials. Skin needs restrained roughness/specular response and subtle subsurface scattering; eyes need layered iris/cornea highlights; hair needs layered strands or optimized hair cards with natural breakup; cloth and metal must have distinct roughness/metalness.
5. Keep facial animation bone-driven on the verified facial rig. Add corrective shapes only if they do not alter the skeleton or break the current facial tests.
6. Add LODs and texture budgets only after a high-quality source appearance is approved. Do not simplify the hero close-up prematurely.
7. Mayar remains a stationary guide by default; do not enable automatic player-following.

## Acceptance gates

- Structural: GLB imports in Godot 4.3 and retains exactly 163 joints.
- Functional: facial expressions, lip/jaw speech motion, bilateral blinking, idle breathing, and guide behavior pass automated tests.
- Visual: face, hair, outfit, and materials are reviewed against the approved reference in a rendered Godot scene.
- Device: Android APK is exported and visually/performance-tested on the user's phone. CI success alone does not satisfy this gate.

## Skin-weight audit

A direct read-only audit of the supplied GLB skin accessors found that 124 of the 163 joints influence at least one vertex. The facial driver now uses only 21 verified weighted face controls; previously referenced controls such as `oris02`, `oris06.L/R`, `levator02/03/04.L/R`, `risorius02.L/R`, and `oculi02.L/R` have no vertex influence in this source and are no longer used for visible facial motion. CI now checks the source GLB's actual `JOINTS_0` / `WEIGHTS_0` data so bone rotation alone cannot falsely pass as facial deformation.

## Source geometry audit (2026-12-08)

The source GLB was extracted from the GitHub Actions source-inspection artifact and parsed directly. It contains two glTF mesh objects: `base` with six primitives (about 71,695 vertices total) and `high-poly` with one primitive (1,076 vertices). Both objects reference the same single `base_female clay` material. The GLB has no embedded image textures and no separate hair, garment, cape, boot, or jewelry mesh objects. The six primitives are sub-parts of one mesh object; they must not be mistaken for six authored clothing/body components.

This confirms the current material library is only a palette until actual geometry and material slots are authored. Do not assign hair/cloth/metal materials across the entire base mesh as a visual shortcut. The extracted inspection artifact is a read-only copy; the source GLB and its 163-joint rig remain unchanged.

## Current known gaps

The supplied base GLB has one skin with 163 joints, two mesh objects, seven mesh primitives, one clay material, no embedded textures, and no animation clips. The current appearance is therefore only a rigged base, not the approved finished Mayar design. The approved reference image itself is stored separately from the GLB and must not be confused with a completed 3D character.
