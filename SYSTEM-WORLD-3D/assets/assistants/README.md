# Dedicated Mayar and Adam 3D assistant assets

This folder is reserved for the two named SYSTEM WORLD assistant characters. It is intentionally separate from `assets/characters/`, which contains generic age/gender NPC base models.

Generated outputs:
- `SYSTEM_Mayar.glb` and editable `SYSTEM_Mayar.blend`
- `SYSTEM_Adam.glb` and editable `SYSTEM_Adam.blend`

Both profiles use a light ivory-white skin material and separate modern cinematic clothing/hair palettes. The generation workflow reuses the existing humanoid skeleton and animation builder without changing the generic NPC assets.

The automated GLB check verifies container, skinned mesh, joint and animation structure. It does not certify exact likeness to the original face references, final cinematic quality, or Android visual performance. Those require Godot import/runtime and visual review.


## Generate and verify (Blender 4.3)

From the repository root:

```bash
blender --background --factory-startup --python-exit-code 1 \
  --python SYSTEM-WORLD/tools/blender/generate_mayar_adam.py -- \
  --output SYSTEM-WORLD-3D/assets/assistants
```

The generator runs the structural validator before returning success. To rerun
the validator independently:

```bash
python3 SYSTEM-WORLD/tools/blender/validate_mayar_adam_glb.py \
  SYSTEM-WORLD-3D/assets/assistants
```

The existing `scenes/miyar_character.tscn` and
`scenes/adam_character.tscn` already reference these exact GLB filenames.
After generation, import both scenes in Godot 4.3 and inspect facial appearance,
ivory skin under neutral/cinematic lighting, and all eight clips. Final likeness
approval and Android performance remain separate manual gates.
