# Mayar external base-mesh acquisition and import

Status: source selected; binary download/import is still pending. Do not mark Mayar complete.

## Selected source

- Asset: Female base mesh - 3D Person, Rigged A-pose
- Page: https://www.innerscene.com/tools/library/3d-parts/female-base-mesh-3d-person-rigged-a-pose-dba97ed5
- Download filename reported by source: `female-base-mesh-base_female.glb`
- Format/size: GLB, approximately 4.3 MB
- License: CC0
- Reported structure: adult female neutral A-pose, 163-bone skeleton, skin weights, embedded textures, approximately 109k triangles.
- Source lineage: MakeHuman CC0 assets adapted by Innerscene.

## Install without replacing any existing asset

1. Download the GLB from the source page.
2. Preserve the downloaded file unchanged at:
   `SYSTEM-WORLD/assets/characters/source/mayar_base_female_source.glb`
3. Record its SHA-256 before any conversion.
4. Run the existing Blender preparation script to produce a separate candidate:
   `blender --background --python SYSTEM-WORLD/tools/blender/prepare_mayar_base_mesh.py -- --input SYSTEM-WORLD/assets/characters/source/mayar_base_female_source.glb --output SYSTEM-WORLD/assets/characters/SYSTEM_Mayar_Base_Female.glb`
5. Validate the candidate in Blender and Godot 4.3: armature/bone count, skin weights, mesh/material import, A-pose, facial bones, and deformation tests.
6. Keep `SYSTEM_Mayar_Cinematic.glb` and all original files untouched until the candidate passes review.

## Required artistic work after import

The downloaded mesh is only a neutral base. It is not Mayar's finished appearance. Build a distinct realistic face, eyes/eyelids, skin shader and maps, groomed hair, complete modern wardrobe, facial expressions, body animation and retargeted locomotion. Avoid stylized/cartoon output. Keep Android performance in mind and create LODs only after the high-quality source is validated.

## Honest completion gates

- [ ] Source GLB downloaded and SHA-256 recorded
- [ ] Source binary preserved unchanged
- [ ] Blender import and export candidate succeeded
- [ ] 163-bone hierarchy and weights verified
- [ ] Godot 4.3 import succeeded
- [ ] Skin deformation and facial rig tested
- [ ] Cinematic face, skin, hair, clothing and animation completed
- [ ] Android performance validated

A source page being identified is not proof that the asset has been downloaded or integrated.
