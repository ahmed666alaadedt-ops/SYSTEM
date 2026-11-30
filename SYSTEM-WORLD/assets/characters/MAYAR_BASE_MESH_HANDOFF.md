# Mayar Base Mesh — Owner Asset Handoff

## Approved source

The owner supplied the original female base mesh GLB as the starting mesh for
Mayar. Preserve this source. Do not replace it with the procedural
SYSTEM_Mayar_Cinematic.glb or another generated character.

The extracted source was inspected as glTF 2.0:
- 1 armature / skin with 163 joints.
- 2 mesh definitions; the base mesh has 6 primitives and the high-poly mesh has 1.
- 1 material.
- 0 embedded animation clips.
- Approximate file size: 4.50 MB.

The source preview is a flat, clay-like base mesh, not a finished cinematic
character. Exact visual review and Godot import still need to be completed.

## Install source asset

Place the exact owner-supplied GLB at:

SYSTEM-WORLD/assets/characters/source/mayar_base_female.glb

Keep the original filename and a separate untouched copy outside the export
folder. The binary source is not committed by this code-only handoff.

## Prepare a runtime candidate

With Blender 4.3 installed, run:

    blender --background --python SYSTEM-WORLD/tools/blender/prepare_mayar_base_mesh.py -- --input SYSTEM-WORLD/assets/characters/source/mayar_base_female.glb --output SYSTEM-WORLD/assets/characters/SYSTEM_Mayar_Base_Female.glb

The preparation script checks the single armature, 163 bones, armature binding,
non-zero vertex weights, mesh and polygon counts, and animation actions. It
adds only provenance metadata and exports a candidate; it does not sculpt or
change the mesh, rig, weights, materials, or animation.

## Runtime selection

The canonical NPC loader now recognizes profiles with is_mayar: true or
character_id: "mayar". It uses
res://assets/characters/SYSTEM_Mayar_Base_Female.glb when that file exists.
Until the asset is installed, the existing female humanoid model remains the
fallback. Other NPCs and the six-body roster are unchanged.

Example profile:

    var mayar_profile := {
        "name": "Mayar",
        "gender": "female",
        "age": 25,
        "age_group": "adult",
        "character_id": "mayar",
        "is_mayar": true
    }

## Acceptance still required

- Blender 4.3 preparation and exported GLB structural validation.
- Godot 4.3 import and skeleton/skin inspection.
- Confirm the model faces the expected forward axis and has correct scale.
- Test representative joint poses for shoulder, elbow, wrist, hip, knee, ankle,
  neck, jaw, eyes and brows; inspect deformation/weight artifacts.
- Add a compatible animation set; the supplied source contains no clips.
- Create the cinematic face, skin, hair and wardrobe as additive, separately
  reviewable work while keeping the untouched source recoverable.
- Android memory, triangle, material and draw-call review on target devices.

Do not mark the asset production-ready until these checks are evidenced.
