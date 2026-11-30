"""Generate identity-separated first-pass Miyar and Adam GLB prototypes.

Run with Blender 4.x:
  blender --background --python tools/generate_leader_prototypes.py

These are rigged blockout assets for pipeline validation, NOT final cinematic
face likenesses. Replace/refine the sculpt and hair against approved references
before marking either leader visually complete.
"""
import bpy
import math
import os
import json
import struct
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "leaders")


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.armatures, bpy.data.actions):
        for block in list(datablocks):
            if block.users == 0:
                datablocks.remove(block)


def material(name, color, metallic=0.0, roughness=0.48, alpha=1.0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, alpha)
    mat.use_nodes = True
    bs = mat.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, alpha)
    bs.inputs["Metallic"].default_value = metallic
    bs.inputs["Roughness"].default_value = roughness
    if alpha < 1.0:
        bs.inputs["Alpha"].default_value = alpha
        if hasattr(mat, "surface_render_method"):
            mat.surface_render_method = "DITHERED"
        else:
            mat.blend_method = "BLEND"
    return mat


def uv_part(name, location, scale, mat, segments=24, rings=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


def cylinder_part(name, a, b, radius, mat, vertices=16):
    start, end = Vector(a), Vector(b)
    direction = end - start
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=direction.length, location=(start + end) / 2)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = direction.to_track_quat("Z", "Y")
    obj.data.materials.append(mat)
    bevel = obj.modifiers.new("Soft tailored edges", "BEVEL")
    bevel.width = min(radius * 0.18, 0.035)
    bevel.segments = 2
    obj.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
    return obj


def build_rig(prefix):
    arm_data = bpy.data.armatures.new(prefix + "_HumanoidRig")
    rig = bpy.data.objects.new(prefix + "_Rig", arm_data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bones = {
        "root": ((0, 0, 0.05), (0, 0, 0.95), None),
        "spine": ((0, 0, 0.95), (0, 0, 1.52), "root"),
        "chest": ((0, 0, 1.52), (0, 0, 1.83), "spine"),
        "neck": ((0, 0, 1.83), (0, 0, 2.02), "chest"),
        "head": ((0, 0, 2.02), (0, 0, 2.43), "neck"),
        "upper_arm.L": ((0.22, 0, 1.72), (0.48, 0, 1.40), "chest"),
        "forearm.L": ((0.48, 0, 1.40), (0.53, 0, 1.08), "upper_arm.L"),
        "hand.L": ((0.53, 0, 1.08), (0.53, 0, 0.98), "forearm.L"),
        "upper_arm.R": ((-0.22, 0, 1.72), (-0.48, 0, 1.40), "chest"),
        "forearm.R": ((-0.48, 0, 1.40), (-0.53, 0, 1.08), "upper_arm.R"),
        "hand.R": ((-0.53, 0, 1.08), (-0.53, 0, 0.98), "forearm.R"),
        "thigh.L": ((0.14, 0, 0.95), (0.16, 0, 0.53), "root"),
        "shin.L": ((0.16, 0, 0.53), (0.16, 0, 0.12), "thigh.L"),
        "foot.L": ((0.16, 0, 0.12), (0.16, -0.18, 0.07), "shin.L"),
        "thigh.R": ((-0.14, 0, 0.95), (-0.16, 0, 0.53), "root"),
        "shin.R": ((-0.16, 0, 0.53), (-0.16, 0, 0.12), "thigh.R"),
        "foot.R": ((-0.16, 0, 0.12), (-0.16, -0.18, 0.07), "shin.R"),
    }
    for name, (head, tail, parent) in bones.items():
        bone = arm_data.edit_bones.new(name)
        bone.head, bone.tail = head, tail
        if parent:
            bone.parent = arm_data.edit_bones[parent]
            bone.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.show_in_front = True
    rig.select_set(False)
    return rig


def bind_parts(parts, rig):
    # Each separate rigid design component is weighted to its closest semantic bone.
    bone_points = {b.name: (Vector(b.head_local) + Vector(b.tail_local)) * 0.5 for b in rig.data.bones}
    for obj, bone_name in parts:
        if obj.type != "MESH":
            continue
        group = obj.vertex_groups.new(name=bone_name)
        group.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
        mod = obj.modifiers.new("Leader skeleton", "ARMATURE")
        mod.object = rig
        obj.parent = rig


def validate_glb(path, expected_prefix):
    # Validate the actual exported GLB container, not merely file existence.
    with open(path, "rb") as stream:
        header = stream.read(12)
        if len(header) != 12:
            raise RuntimeError("GLB header is incomplete: " + path)
        magic, version, total_length = struct.unpack("<4sII", header)
        if magic != b"glTF" or version != 2:
            raise RuntimeError("Invalid GLB 2.0 header: " + path)
        chunk_header = stream.read(8)
        if len(chunk_header) != 8:
            raise RuntimeError("GLB JSON chunk is missing: " + path)
        chunk_length, chunk_type = struct.unpack("<I4s", chunk_header)
        if chunk_type != b"JSON":
            raise RuntimeError("First GLB chunk is not JSON: " + path)
        document = json.loads(stream.read(chunk_length).decode("utf-8").rstrip(" \\t\\r\\n\\0"))
    if total_length != os.path.getsize(path) or not document.get("meshes"):
        raise RuntimeError("GLB has no valid mesh payload: " + path)
    if not document.get("skins") or not any("skin" in node for node in document.get("nodes", [])):
        raise RuntimeError("GLB is missing a mesh-to-armature skin binding: " + path)
    head_meshes = [
        mesh for mesh in document["meshes"]
        if expected_prefix + "_Body_HeadSkin" in mesh.get("name", "")
        and any(len(primitive.get("targets", [])) >= 2 for primitive in mesh.get("primitives", []))
    ]
    if not head_meshes:
        raise RuntimeError("GLB head mesh is missing the required facial morph targets: " + path)
    animation_names = {animation.get("name", "").lower() for animation in document.get("animations", [])}
    required_animations = {"idle", "walk", "run"}
    if not required_animations.issubset(animation_names):
        raise RuntimeError("GLB is missing idle/walk/run animations; found: " + repr(sorted(animation_names)))
    node_names = {node.get("name", "") for node in document.get("nodes", [])}
    if not any(expected_prefix in name for name in node_names):
        raise RuntimeError("GLB does not contain expected leader node names: " + path)
    print("VALIDATED_GLTF2:", path,
          "meshes=", len(document["meshes"]),
          "skins=", len(document["skins"]),
          "facial_head_meshes=", len(head_meshes))


def export_character(kind):
    clear_scene()
    is_miyar = kind == "miyar"
    prefix = "Miyar" if is_miyar else "Adam"
    skin = material(prefix + "_Fair_Ivory_Skin", (0.95, 0.89, 0.84) if is_miyar else (0.94, 0.87, 0.81), roughness=0.48)
    dark = material(prefix + "_Signature_Dark_Fabric", (0.025, 0.018, 0.035) if is_miyar else (0.018, 0.028, 0.052), roughness=0.72)
    gold = material(prefix + "_Gold_Trim", (0.72, 0.48, 0.18), metallic=0.72, roughness=0.28)
    blue = material(prefix + "_Blue_Accents", (0.06, 0.42, 0.9), metallic=0.35, roughness=0.25)
    hair = material(prefix + "_Hair", (0.12, 0.055, 0.025) if is_miyar else (0.012, 0.012, 0.018), roughness=0.42)
    cape = material(prefix + "_Translucent_Cape", (0.55, 0.68, 0.85), roughness=0.32, alpha=0.38)
    parts = []
    def add(obj, bone):
        parts.append((obj, bone))
        return obj

    # Distinct silhouette and proportions; deliberately a first-pass blockout.
    add(uv_part(prefix+"_WorldModern_Jacket_Torso", (0, 0, 1.48), (0.34, 0.19, 0.48), dark), "chest")
    add(uv_part(prefix+"_WorldModern_Trousers_Pelvis", (0, 0, 0.99), (0.29, 0.18, 0.22), dark), "root")
    add(uv_part(prefix+"_Body_HeadSkin", (0, -0.015, 2.20), (0.205, 0.19, 0.29 if is_miyar else 0.30), skin, 32, 24), "head")
    add(uv_part(prefix+"_FaceSkin_Neck", (0, 0, 1.94), (0.09, 0.09, 0.17), skin), "neck")
    # Facial landmarks are intentionally separate, so the head can be sculpted later.
    for side in (-1, 1):
        add(uv_part(prefix+"_EyeSocket_"+str(side), (side*0.078, -0.187, 2.245), (0.044, 0.018, 0.025), dark, 20, 12), "head")
        add(uv_part(prefix+"_Eye_"+str(side), (side*0.078, -0.203, 2.245), (0.025, 0.012, 0.014), blue, 16, 10), "head")
        add(uv_part(prefix+"_Ear_"+str(side), (side*0.198, 0, 2.19), (0.035, 0.045, 0.065), skin), "head")
        add(uv_part(prefix+"_WorldModern_Jacket_Shoulder_"+str(side), (side*0.31, 0, 1.70), (0.16, 0.17, 0.17), dark), "chest")
        add(cylinder_part(prefix+"_WorldModern_Jacket_Sleeve_"+str(side), (side*0.34,0,1.68), (side*0.49,0,1.36), 0.085, dark), "upper_arm.L" if side > 0 else "upper_arm.R")
        add(cylinder_part(prefix+"_WorldModern_Jacket_Forearm_"+str(side), (side*0.49,0,1.36), (side*0.53,-0.01,1.08), 0.067, dark), "forearm.L" if side > 0 else "forearm.R")
        add(uv_part(prefix+"_Hands_"+str(side), (side*0.53,-0.01,1.02), (0.065,0.045,0.09), skin), "hand.L" if side > 0 else "hand.R")
        add(cylinder_part(prefix+"_WorldModern_Trousers_Thigh_"+str(side), (side*0.15,0,0.94), (side*0.16,0,0.53), 0.105, dark), "thigh.L" if side > 0 else "thigh.R")
        add(cylinder_part(prefix+"_WorldModern_Trousers_Shin_"+str(side), (side*0.16,0,0.53), (side*0.16,0,0.13), 0.075, dark), "shin.L" if side > 0 else "shin.R")
        add(uv_part(prefix+"_WorldModern_Boot_"+str(side), (side*0.16,-0.075,0.09), (0.095,0.17,0.08), dark), "foot.L" if side > 0 else "foot.R")
    add(uv_part(prefix+"_Nose", (0,-0.205,2.19), (0.035,0.045,0.065), skin, 16, 12), "head")
    add(uv_part(prefix+"_Hair_Cap", (0,0.015,2.405), (0.215,0.19,0.13), hair, 24, 16), "head")
    # Hair locks: long for Miyar, medium swept silhouette for Adam.
    lock_count = 9 if is_miyar else 6
    for i in range(lock_count):
        x = (i-(lock_count-1)/2)*0.035
        z_end = 1.78 if is_miyar else 2.16
        add(cylinder_part(prefix+"_Hair_Lock_"+str(i), (x,0.02,2.39), (x*1.15,0.055,z_end), 0.018 if is_miyar else 0.022, hair, 10), "head")
    # Gold tailoring and blue insignia.
    add(uv_part(prefix+"_WorldModern_Belt", (0,-0.185,1.02), (0.29,0.025,0.035), gold), "root")
    add(uv_part(prefix+"_Blue_Insignia", (0,-0.198,1.65), (0.055,0.018,0.075), blue), "chest")
    for side in (-1,1):
        add(uv_part(prefix+"_Gold_Cuff_"+str(side), (side*0.51,-0.01,1.13), (0.075,0.075,0.025), gold), "forearm.L" if side > 0 else "forearm.R")
    if is_miyar:
        add(uv_part(prefix+"_WorldModern_Cape", (0,0.13,1.43), (0.34,0.035,0.62), cape), "spine")
        for side in (-1,1):
            add(uv_part(prefix+"_Blue_Earring_"+str(side), (side*0.215,-0.025,2.12), (0.018,0.018,0.045), blue), "head")
    else:
        add(uv_part(prefix+"_WorldModern_Coat_Collar", (0,-0.12,1.86), (0.22,0.08,0.15), dark), "neck")

    # Distinct world-specific garment meshes. These are first-pass fitted blockouts;
    # each world has its own visible geometry group, not just catalogue metadata.
    world_palettes = {
        "History": ((0.48, 0.035, 0.09), (0.82, 0.57, 0.19), (1.0, 0.83, 0.48)),
        "Fantasy": ((0.19, 0.055, 0.36), (0.42, 0.20, 0.78), (0.55, 0.88, 1.0)),
        "Greed": ((0.025, 0.025, 0.045), (0.20, 0.17, 0.29), (0.70, 0.65, 0.88)),
    }
    if not is_miyar:
        world_palettes = {
            "History": ((0.28, 0.10, 0.045), (0.65, 0.38, 0.12), (0.90, 0.73, 0.38)),
            "Fantasy": ((0.12, 0.08, 0.25), (0.30, 0.22, 0.58), (0.55, 0.82, 1.0)),
            "Greed": ((0.025, 0.025, 0.04), (0.22, 0.18, 0.27), (0.78, 0.68, 0.48)),
        }
    for world_name, palette in world_palettes.items():
        garment = material(prefix + "_World" + world_name + "_Garment", palette[0], roughness=0.62)
        trim = material(prefix + "_World" + world_name + "_Trim", palette[1], metallic=0.45, roughness=0.32)
        accent = material(prefix + "_World" + world_name + "_Accent", palette[2], metallic=0.25, roughness=0.30)
        add(uv_part(prefix+"_World"+world_name+"_Tunic_Torso", (0,0,1.48), (0.355,0.205,0.49), garment), "chest")
        add(uv_part(prefix+"_World"+world_name+"_Robe_Pelvis", (0,0,0.99), (0.305,0.19,0.24), garment), "root")
        add(uv_part(prefix+"_World"+world_name+"_Shoulder_Trim", (0,0,1.73), (0.37,0.205,0.105), trim), "chest")
        add(uv_part(prefix+"_World"+world_name+"_Chest_Insignia", (0,-0.211,1.62), (0.075,0.018,0.09), accent), "chest")
        for side in (-1, 1):
            add(cylinder_part(prefix+"_World"+world_name+"_Sleeve_"+str(side),
                              (side*0.34,0,1.67), (side*0.49,0,1.34), 0.091, garment), 
                "upper_arm.L" if side > 0 else "upper_arm.R")
            add(uv_part(prefix+"_World"+world_name+"_Glove_"+str(side),
                         (side*0.53,-0.01,1.02), (0.068,0.048,0.092), trim), 
                "hand.L" if side > 0 else "hand.R")
            add(uv_part(prefix+"_World"+world_name+"_Boot_"+str(side),
                         (side*0.16,-0.075,0.09), (0.098,0.175,0.083), trim), 
                "foot.L" if side > 0 else "foot.R")
        if is_miyar or world_name != "Greed":
            add(uv_part(prefix+"_World"+world_name+"_Mantle", (0,0.145,1.43), (0.36,0.045,0.60), trim), "spine")

    # Facial shape keys on the actual head mesh; coordinates are local to the head.
    head_obj = next(obj for obj, _ in parts if obj.name == prefix+"_Body_HeadSkin")
    # Blender exports the mesh datablock name as the glTF mesh name; give the
    # head datablock the stable identity used by the GLB validator.
    head_obj.data.name = prefix + "_Body_HeadSkin"
    head_obj.shape_key_add(name="Basis")
    shape_specs = {
        "smile": lambda co: co.y < -0.12 and abs(co.z) < 0.09,
        "concerned": lambda co: co.y < -0.12 and co.z > 0.09,
        "confident": lambda co: co.y < -0.12 and co.z > 0.08,
        "thinking": lambda co: co.y < -0.12 and co.z > 0.04,
        "presenting": lambda co: co.y < -0.12 and abs(co.z) < 0.12,
        "blink": lambda co: co.y < -0.12 and -0.02 < co.z < 0.09,
    }
    for shape_name, selector in shape_specs.items():
        key = head_obj.shape_key_add(name=shape_name)
        key.slider_min, key.slider_max = 0.0, 1.0
        for vertex in key.data:
            if selector(vertex.co):
                if shape_name == "smile":
                    vertex.co.z += 0.012
                elif shape_name in ("concerned", "thinking"):
                    vertex.co.z += 0.008
                elif shape_name == "confident":
                    vertex.co.z -= 0.006
                elif shape_name == "presenting":
                    vertex.co.y -= 0.004
                elif shape_name == "blink":
                    vertex.co.z *= 0.82

    rig = build_rig(prefix)
    bind_parts(parts, rig)
    # Create independent idle, walk and run actions on the humanoid rig.
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="POSE")
    animation_specs = {
        "idle": [(1, 0.0), (30, 0.025)],
        "walk": [(1, 0.0), (8, 0.11), (16, 0.0), (24, -0.11), (32, 0.0)],
        "run": [(1, 0.0), (6, 0.20), (12, 0.0), (18, -0.20), (24, 0.0)],
    }
    for animation_name, keys in animation_specs.items():
        action = bpy.data.actions.new(prefix + "_" + animation_name)
        rig.animation_data_create()
        rig.animation_data.action = action
        for frame, swing in keys:
            bpy.context.scene.frame_set(frame)
            for bone_name, amount in (("spine", swing * 0.18), ("head", -swing * 0.08),
                                      ("upper_arm.L", swing), ("upper_arm.R", -swing),
                                      ("thigh.L", -swing), ("thigh.R", swing)):
                pose_bone = rig.pose.bones.get(bone_name)
                if pose_bone:
                    pose_bone.rotation_mode = "XYZ"
                    pose_bone.rotation_euler.x = amount
                    pose_bone.keyframe_insert(data_path="rotation_euler", frame=frame, group=bone_name)
        track = rig.animation_data.nla_tracks.new()
        track.name = animation_name
        strip = track.strips.new(animation_name, 1, action)
        strip.action_frame_start = action.frame_range[0]
        strip.action_frame_end = action.frame_range[1]
        rig.animation_data.action = None
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.scene.frame_set(1)
    rig.select_set(False)

    # Export armature and all visible character pieces, preserving separate material IDs.
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for obj, _ in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = rig
    os.makedirs(os.path.join(OUT, kind), exist_ok=True)
    destination = os.path.join(OUT, kind, prefix+"_Leader.glb")
    bpy.ops.export_scene.gltf(filepath=destination, export_format="GLB", use_selection=True,
                              export_apply=False, export_animations=True, export_skins=True,
                              export_morph=True, export_nla_strips=True, export_materials="EXPORT")
    print("EXPORTED_LEADER_PROTOTYPE:", destination)
    validate_glb(destination, prefix)


if __name__ == "__main__":
    export_character("miyar")
    export_character("adam")
