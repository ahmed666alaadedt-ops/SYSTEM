"""Prepare the owner's Mayar GLB without rebuilding or replacing its mesh.
Run with Blender 4.3:
blender --background --python SYSTEM-WORLD/tools/blender/prepare_mayar_base_mesh.py -- --input SOURCE.glb --output SYSTEM-WORLD/assets/characters/SYSTEM_Mayar_Base_Female.glb
"""
import argparse
import json
import os
import sys
import bpy

def arguments():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--report", default="")
    parser.add_argument("--expected-bones", type=int, default=163)
    return parser.parse_args(argv)

def main():
    args = arguments()
    source = os.path.abspath(args.input)
    output = os.path.abspath(args.output)
    report_path = os.path.abspath(args.report or output + ".audit.json")
    if not os.path.isfile(source):
        raise FileNotFoundError("Mayar source GLB not found: " + source)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=source)
    imported = list(bpy.context.scene.objects)
    armatures = [obj for obj in imported if obj.type == "ARMATURE"]
    meshes = [obj for obj in imported if obj.type == "MESH"]
    if len(armatures) != 1:
        raise RuntimeError("Expected exactly one armature; found %d" % len(armatures))
    if not meshes:
        raise RuntimeError("No mesh objects were imported")
    armature = armatures[0]
    bone_count = len(armature.data.bones)
    if bone_count != args.expected_bones:
        raise RuntimeError("Rig changed: expected %d bones, found %d" % (args.expected_bones, bone_count))
    weighted_meshes = []
    total_vertices = 0
    total_polygons = 0
    vertices_with_weights = 0
    for mesh_obj in meshes:
        total_vertices += len(mesh_obj.data.vertices)
        total_polygons += len(mesh_obj.data.polygons)
        if any(mod.type == "ARMATURE" and mod.object == armature for mod in mesh_obj.modifiers):
            weighted_meshes.append(mesh_obj.name)
        group_ids = {group.index for group in mesh_obj.vertex_groups}
        for vertex in mesh_obj.data.vertices:
            if any(item.group in group_ids and item.weight > 0.0 for item in vertex.groups):
                vertices_with_weights += 1
    if not weighted_meshes:
        raise RuntimeError("No mesh is bound to the imported armature")
    if vertices_with_weights == 0:
        raise RuntimeError("No non-zero vertex weights were found")
    # Provenance only: no mesh, bone, transform, material, or weight edits.
    armature["system_character_id"] = "mayar"
    armature["system_source_asset"] = os.path.basename(source)
    armature["system_source_preserved"] = True
    armature["system_expected_bone_count"] = args.expected_bones
    os.makedirs(os.path.dirname(output), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in imported:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.export_scene.gltf(filepath=output, export_format="GLB", use_selection=True,
                              export_skins=True, export_animations=True, export_apply=False)
    actions = [action.name for action in bpy.data.actions]
    result = {
        "character_id": "mayar", "source": source, "output": output,
        "source_preserved_non_destructively": True, "armature_count": len(armatures),
        "bone_count": bone_count, "mesh_object_count": len(meshes),
        "weighted_meshes": weighted_meshes, "vertex_count": total_vertices,
        "polygon_count": total_polygons, "vertices_with_nonzero_weights": vertices_with_weights,
        "animation_action_count": len(actions), "animation_actions": actions,
        "status": "prepared_candidate_not_yet_godot_or_visual_approved"
    }
    os.makedirs(os.path.dirname(report_path), exist_ok=True)
    with open(report_path, "w", encoding="utf-8") as handle:
        json.dump(result, handle, ensure_ascii=False, indent=2)
    print(json.dumps(result, ensure_ascii=False, indent=2))

if __name__ == "__main__":
    main()
