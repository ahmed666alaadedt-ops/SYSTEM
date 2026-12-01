"""Read-only GLB audit for SYSTEM WORLD Mayar and Adam hero sources.

Run with Blender 4.3:
blender --background --python SYSTEM-WORLD-3D/tools/blender/audit_mayar_adam_sources.py -- \
  --mayar PATH/TO/mayar_base_female.glb --adam PATH/TO/SYSTEM_Adam_Hero.glb \
  --report /tmp/mayar_adam_asset_audit.json

This script imports assets for inspection only. It does not export, save, rename,
modify, or overwrite any source file.
"""
import argparse
import hashlib
import json
import os
import sys
import bpy


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--mayar", default="")
    parser.add_argument("--adam", default="")
    parser.add_argument("--report", default="mayar_adam_asset_audit.json")
    parser.add_argument("--expected-mayar-bones", type=int, default=163)
    parser.add_argument("--minimum-adam-bones", type=int, default=30)
    return parser.parse_args(argv)


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for action in list(bpy.data.actions):
        if action.users == 0:
            bpy.data.actions.remove(action)


def inspect_asset(label, path, expected_bones=0, minimum_bones=1):
    result = {
        "character": label,
        "source_path": os.path.abspath(path) if path else "",
        "exists": bool(path and os.path.isfile(path)),
        "source_sha256": None,
        "status": "missing",
        "errors": [],
        "warnings": [],
    }
    if not result["exists"]:
        result["errors"].append("Source GLB is missing; no substitute was loaded.")
        return result

    result["source_sha256"] = sha256_file(path)
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(path))
    imported = list(bpy.context.scene.objects)
    armatures = [obj for obj in imported if obj.type == "ARMATURE"]
    meshes = [obj for obj in imported if obj.type == "MESH"]
    actions = list(bpy.data.actions)

    bone_count = sum(len(obj.data.bones) for obj in armatures)
    vertex_count = sum(len(obj.data.vertices) for obj in meshes)
    polygon_count = sum(len(obj.data.polygons) for obj in meshes)
    uv_map_count = sum(len(obj.data.uv_layers) for obj in meshes)
    shape_key_count = sum(
        len(obj.data.shape_keys.key_blocks) - 1
        for obj in meshes if obj.data.shape_keys
    )
    material_names = sorted({
        slot.material.name
        for obj in meshes for slot in obj.material_slots if slot.material
    })
    weighted_meshes = []
    weighted_vertices = 0
    for obj in meshes:
        armature_modifiers = [
            mod for mod in obj.modifiers
            if mod.type == "ARMATURE" and mod.object in armatures
        ]
        if armature_modifiers:
            weighted_meshes.append(obj.name)
        group_ids = {group.index for group in obj.vertex_groups}
        for vertex in obj.data.vertices:
            if any(item.group in group_ids and item.weight > 0.0
                   for item in vertex.groups):
                weighted_vertices += 1

    result.update({
        "status": "inspected",
        "armature_count": len(armatures),
        "bone_count": bone_count,
        "mesh_object_count": len(meshes),
        "vertex_count": vertex_count,
        "polygon_count": polygon_count,
        "uv_layer_count": uv_map_count,
        "shape_key_count_excluding_basis": shape_key_count,
        "material_names": material_names,
        "armature_bound_meshes": weighted_meshes,
        "vertices_with_nonzero_weights": weighted_vertices,
        "animation_action_names": [action.name for action in actions],
    })

    if len(armatures) != 1:
        result["errors"].append(
            "Expected exactly one armature; found %d." % len(armatures)
        )
    if bone_count < minimum_bones:
        result["errors"].append(
            "Rig has %d bones; minimum expected is %d."
            % (bone_count, minimum_bones)
        )
    if expected_bones and bone_count != expected_bones:
        result["errors"].append(
            "Expected exactly %d bones; found %d."
            % (expected_bones, bone_count)
        )
    if not meshes:
        result["errors"].append("No mesh objects were imported.")
    if not weighted_meshes or weighted_vertices == 0:
        result["errors"].append(
            "No armature-bound mesh with non-zero vertex weights was found."
        )
    if uv_map_count == 0:
        result["warnings"].append("No UV maps found; inspect material readiness.")
    if not material_names:
        result["warnings"].append("No material slots found.")
    if not actions:
        result["warnings"].append("No animation actions found.")
    if shape_key_count == 0:
        result["warnings"].append(
            "No facial/body shape keys found; inspect facial rig controls."
        )
    if result["errors"]:
        result["status"] = "failed_structural_audit"
    elif result["warnings"]:
        result["status"] = "structurally_inspected_with_warnings"
    else:
        result["status"] = "structurally_inspected"

    # Discard only the imported inspection scene; source file remains untouched.
    clear_scene()
    return result


def main():
    args = parse_args()
    report = {
        "tool": "SYSTEM WORLD read-only Mayar/Adam GLB audit",
        "blender_version": bpy.app.version_string,
        "source_files_modified": False,
        "visual_quality_assessed": False,
        "godot_import_tested": False,
        "android_performance_tested": False,
        "assets": [
            inspect_asset(
                "Mayar", args.mayar,
                expected_bones=args.expected_mayar_bones,
                minimum_bones=args.expected_mayar_bones,
            ),
            inspect_asset(
                "Adam", args.adam,
                expected_bones=0,
                minimum_bones=args.minimum_adam_bones,
            ),
        ],
    }
    output = os.path.abspath(args.report)
    parent = os.path.dirname(output)
    if parent:
        os.makedirs(parent, exist_ok=True)
    with open(output, "w", encoding="utf-8") as handle:
        json.dump(report, handle, ensure_ascii=False, indent=2)
    print(json.dumps(report, ensure_ascii=False, indent=2))
    if any(item["status"] in ("missing", "failed_structural_audit")
           for item in report["assets"]):
        raise SystemExit(2)


if __name__ == "__main__":
    main()
