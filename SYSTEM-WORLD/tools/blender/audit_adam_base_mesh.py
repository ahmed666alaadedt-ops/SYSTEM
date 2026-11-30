#!/usr/bin/env python3
"""Non-destructive audit for the approved Adam male base mesh.

Run:
  blender --background --python SYSTEM-WORLD/tools/blender/audit_adam_base_mesh.py -- \
    --input SYSTEM-WORLD-3D/assets/characters/SYSTEM_Humanoid_Male.glb \
    --report build/adam_base_audit.json

This tool DOES NOT edit, resculpt, overwrite, or export the source mesh.
It reports whether the supplied base is suitable for the next character-art
stage. A passing structural audit is not visual or production approval.
"""
import argparse
import json
import os
import sys
import bpy
from mathutils import Vector


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--report", required=True)
    parser.add_argument("--expected-bones", type=int, default=0)
    return parser.parse_args(argv)


def main():
    args = parse_args()
    source = os.path.abspath(args.input)
    report = os.path.abspath(args.report)
    if not os.path.isfile(source):
        raise FileNotFoundError("Adam base mesh not found: " + source)

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=source)
    objects = list(bpy.context.scene.objects)
    meshes = [obj for obj in objects if obj.type == "MESH"]
    armatures = [obj for obj in objects if obj.type == "ARMATURE"]
    if not meshes:
        raise RuntimeError("No mesh objects found in Adam base GLB")

    vertex_count = sum(len(obj.data.vertices) for obj in meshes)
    polygon_count = sum(len(obj.data.polygons) for obj in meshes)
    triangle_count = sum(sum(max(0, len(poly.vertices) - 2) for poly in obj.data.polygons) for obj in meshes)
    materials = sorted({mat.name for obj in meshes for mat in obj.data.materials if mat})
    bounds_min = Vector((float("inf"),) * 3)
    bounds_max = Vector((float("-inf"),) * 3)
    for obj in meshes:
        for corner in obj.bound_box:
            point = obj.matrix_world @ Vector(corner)
            bounds_min = Vector(tuple(min(bounds_min[i], point[i]) for i in range(3)))
            bounds_max = Vector(tuple(max(bounds_max[i], point[i]) for i in range(3)))

    rig_reports = []
    for rig in armatures:
        weighted_meshes = []
        for obj in meshes:
            has_armature_modifier = any(mod.type == "ARMATURE" and mod.object == rig for mod in obj.modifiers)
            weighted_vertices = sum(1 for vertex in obj.data.vertices if any(g.weight > 0 for g in vertex.groups))
            if has_armature_modifier:
                weighted_meshes.append({
                    "mesh": obj.name,
                    "vertices": len(obj.data.vertices),
                    "weighted_vertices": weighted_vertices,
                    "vertex_groups": len(obj.vertex_groups),
                })
        rig_reports.append({
            "name": rig.name,
            "bones": len(rig.data.bones),
            "weighted_meshes": weighted_meshes,
        })

    actions = sorted(action.name for action in bpy.data.actions)
    report_data = {
        "character": "adam",
        "source": source,
        "source_modified": False,
        "mesh_objects": [obj.name for obj in meshes],
        "mesh_object_count": len(meshes),
        "vertex_count": vertex_count,
        "polygon_count": polygon_count,
        "triangle_count_estimate": triangle_count,
        "material_names": materials,
        "rigs": rig_reports,
        "animation_actions": actions,
        "bounds_world": {
            "min": list(bounds_min),
            "max": list(bounds_max),
            "height": bounds_max.z - bounds_min.z,
        },
        "structural_checks": {
            "has_mesh": bool(meshes),
            "has_armature": bool(armatures),
            "has_skinned_mesh": any(r["weighted_meshes"] for r in rig_reports),
            "expected_bone_count_match": (
                args.expected_bones == 0
                or any(r["bones"] == args.expected_bones for r in rig_reports)
            ),
        },
        "visual_review_required": True,
        "status": "AUDIT_ONLY_NOT_CINEMATIC_APPROVAL",
    }
    os.makedirs(os.path.dirname(report) or ".", exist_ok=True)
    with open(report, "w", encoding="utf-8") as handle:
        json.dump(report_data, handle, ensure_ascii=False, indent=2)
    print(json.dumps(report_data, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
