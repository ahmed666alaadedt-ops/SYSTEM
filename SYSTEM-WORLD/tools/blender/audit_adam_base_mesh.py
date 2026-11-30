#!/usr/bin/env python3
"""Non-destructive structural and deformation-readiness audit of a character GLB."""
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
    parser.add_argument("--character", default="unnamed")
    parser.add_argument("--expected-bones", type=int, default=0)
    return parser.parse_args(argv)


def mesh_diagnostics(obj):
    mesh = obj.data
    weighted_vertices = 0
    zero_weight_vertices = 0
    weight_sum_outliers = 0
    vertices_over_four_influences = 0
    max_influences = 0
    for vertex in mesh.vertices:
        weights = [group.weight for group in vertex.groups if group.weight > 0.000001]
        if weights:
            weighted_vertices += 1
        else:
            zero_weight_vertices += 1
        influence_count = len(weights)
        max_influences = max(max_influences, influence_count)
        if influence_count > 4:
            vertices_over_four_influences += 1
        if weights and abs(sum(weights) - 1.0) > 0.02:
            weight_sum_outliers += 1
    degenerate_faces = sum(1 for poly in mesh.polygons if poly.area <= 1e-10)
    return {
        "name": obj.name,
        "vertices": len(mesh.vertices),
        "polygons": len(mesh.polygons),
        "triangles": sum(max(0, len(poly.vertices) - 2) for poly in mesh.polygons),
        "uv_layers": len(mesh.uv_layers),
        "shape_keys": len(mesh.shape_keys.key_blocks) if mesh.shape_keys else 0,
        "material_slots": len(obj.material_slots),
        "has_armature_modifier": any(mod.type == "ARMATURE" for mod in obj.modifiers),
        "weighted_vertices": weighted_vertices,
        "zero_weight_vertices": zero_weight_vertices,
        "weight_sum_outliers_over_0_02": weight_sum_outliers,
        "vertices_over_four_influences": vertices_over_four_influences,
        "max_vertex_influences": max_influences,
        "degenerate_faces": degenerate_faces,
    }


def main():
    args = parse_args()
    source = os.path.abspath(args.input)
    report = os.path.abspath(args.report)
    if not os.path.isfile(source):
        raise FileNotFoundError("Character base mesh not found: " + source)

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=source)
    objects = list(bpy.context.scene.objects)
    meshes = [obj for obj in objects if obj.type == "MESH"]
    armatures = [obj for obj in objects if obj.type == "ARMATURE"]
    if not meshes:
        raise RuntimeError("No mesh objects found in character GLB")

    mesh_reports = [mesh_diagnostics(obj) for obj in meshes]
    vertex_count = sum(item["vertices"] for item in mesh_reports)
    triangle_count = sum(item["triangles"] for item in mesh_reports)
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
        attached = []
        for obj in meshes:
            if any(mod.type == "ARMATURE" and mod.object == rig for mod in obj.modifiers):
                attached.append(obj.name)
        rig_reports.append({
            "name": rig.name,
            "bones": len(rig.data.bones),
            "deform_bones": sum(1 for bone in rig.data.bones if bone.use_deform),
            "bone_names": [bone.name for bone in rig.data.bones],
            "attached_meshes": attached,
        })

    image_reports = []
    for image in bpy.data.images:
        if image.source == "FILE" or image.packed_file:
            image_reports.append({
                "name": image.name,
                "width": int(image.size[0]),
                "height": int(image.size[1]),
                "channels": int(image.channels),
                "packed": bool(image.packed_file),
            })
    actions = []
    for action in bpy.data.actions:
        actions.append({
            "name": action.name,
            "frame_start": float(action.frame_range[0]),
            "frame_end": float(action.frame_range[1]),
        })

    rigged_mesh_names = {name for rig in rig_reports for name in rig["attached_meshes"]}
    weighted_mesh_count = sum(
        1 for item in mesh_reports
        if item["name"] in rigged_mesh_names and item["weighted_vertices"] > 0
    )
    report_data = {
        "character": args.character,
        "source": source,
        "source_modified": False,
        "mesh_object_count": len(meshes),
        "vertex_count": vertex_count,
        "triangle_count_estimate": triangle_count,
        "material_names": materials,
        "mesh_diagnostics": mesh_reports,
        "rigs": rig_reports,
        "images": image_reports,
        "animation_actions": actions,
        "bounds_world": {
            "min": list(bounds_min),
            "max": list(bounds_max),
            "height": bounds_max.z - bounds_min.z,
        },
        "structural_checks": {
            "has_mesh": bool(meshes),
            "has_armature": bool(armatures),
            "has_skinned_mesh": weighted_mesh_count > 0,
            "expected_bone_count_match": args.expected_bones == 0 or any(
                rig["bones"] == args.expected_bones for rig in rig_reports
            ),
            "all_meshes_have_uvs": all(item["uv_layers"] > 0 for item in mesh_reports),
            "degenerate_face_count": sum(item["degenerate_faces"] for item in mesh_reports),
            "unweighted_vertices_in_rigged_meshes": sum(
                item["zero_weight_vertices"] for item in mesh_reports
                if item["name"] in rigged_mesh_names
            ),
            "weight_sum_outliers_over_0_02": sum(
                item["weight_sum_outliers_over_0_02"] for item in mesh_reports
            ),
        },
        "visual_review_required": True,
        "deformation_pose_review_required": True,
        "android_performance_review_required": True,
        "status": "AUDIT_ONLY_NOT_CINEMATIC_APPROVAL",
    }
    os.makedirs(os.path.dirname(report) or ".", exist_ok=True)
    with open(report, "w", encoding="utf-8") as handle:
        json.dump(report_data, handle, ensure_ascii=False, indent=2)
    print(json.dumps(report_data, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
