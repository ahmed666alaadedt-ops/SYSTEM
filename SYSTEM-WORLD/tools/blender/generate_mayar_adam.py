#!/usr/bin/env python3
"""Generate dedicated ivory-skinned Mayar and Adam assistant models.\n# Dedicated assistant generation pipeline revision: 2026-11-30; CI-gated exports with validated branch publication.

This deliberately reuses the proven humanoid rig/animation builder while keeping
assistant materials and output assets separate from generic NPC models.
Run with Blender 4.3:
blender --background --factory-startup --python-exit-code 1 --python generate_mayar_adam.py -- --output SYSTEM-WORLD-3D/assets/assistants
"""
import argparse
import faulthandler
import math
import os
import sys
import time
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import generate_system_humanoids as base  # noqa: E402


def timed_call(label, function, *args, **kwargs):
    started = time.perf_counter()
    print(f"ASSISTANT_STAGE_START {label}", flush=True)
    try:
        return function(*args, **kwargs)
    finally:
        print(f"ASSISTANT_STAGE_END {label} seconds={time.perf_counter() - started:.2f}", flush=True)


def install_stage_probes():
    # Keep the proven builder intact while reporting exactly which major stage
    # is consuming time. Blender's periodic traceback exposes a blocked operator.
    for name in (
        "clear_scene", "make_armature", "build_body", "weight_body",
        "add_face_and_hair", "add_finger_geometry", "add_clothes",
        "combine_bone_parts", "add_walk_animation",
    ):
        original = getattr(base, name)
        def measured(*args, _name=name, _original=original, **kwargs):
            return timed_call(_name, _original, *args, **kwargs)
        setattr(base, name, measured)


def parse_args():
    argv = sys.argv
    argv = argv[argv.index("--") + 1:] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="SYSTEM-WORLD-3D/assets/assistants")
    return parser.parse_args(argv)


def set_material(mat, color):
    mat.diffuse_color = (*color, 1.0)
    if not mat.use_nodes:
        mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    if shader:
        shader.inputs["Base Color"].default_value = (*color, 1.0)
        name = mat.name.lower()
        # More physically plausible surface response for the dedicated assistants.
        if "skin" in name:
            shader.inputs["Roughness"].default_value = 0.43
            if "Subsurface Weight" in shader.inputs:
                shader.inputs["Subsurface Weight"].default_value = 0.16
            if "Subsurface Radius" in shader.inputs:
                shader.inputs["Subsurface Radius"].default_value = (1.0, 0.46, 0.24)
            if "Specular IOR Level" in shader.inputs:
                shader.inputs["Specular IOR Level"].default_value = 0.32
        elif "hair" in name:
            shader.inputs["Roughness"].default_value = 0.31
            if "Anisotropic IOR Level" in shader.inputs:
                shader.inputs["Anisotropic IOR Level"].default_value = 0.32
            if "Coat Weight" in shader.inputs:
                shader.inputs["Coat Weight"].default_value = 0.22
        elif "cloth" in name:
            shader.inputs["Roughness"].default_value = 0.62
            if "Sheen Weight" in shader.inputs:
                shader.inputs["Sheen Weight"].default_value = 0.22
        elif "trim" in name:
            shader.inputs["Roughness"].default_value = 0.29
            shader.inputs["Metallic"].default_value = 0.62
        elif "iris" in name or "eye" in name:
            shader.inputs["Roughness"].default_value = 0.19
            if "Coat Weight" in shader.inputs:
                shader.inputs["Coat Weight"].default_value = 0.28


def enable_cinematic_mesh_resolution():
    # Keep the existing rig and animation builder, but increase the tessellation
    # of its procedural facial, hair and clothing forms before they are created.
    original_uv_sphere = base.uv_sphere
    original_capsule = base.capsule

    def detailed_uv_sphere(name, loc, scale, mat, segments=16, rings=12):
        # Keep the mobile character budget: retain smooth silhouettes without
        # globally oversubdividing every facial and clothing primitive.
        return original_uv_sphere(
            name, loc, scale, mat,
            segments=min(segments, 14), rings=min(rings, 10)
        )

    def detailed_capsule(name, a, b, radius, mat, vertices=16):
        # Hair strands and suit piping are numerous; cap radial tessellation
        # to avoid a >85k-triangle GLB while preserving the rig and animation.
        return original_capsule(
            name, a, b, radius, mat, vertices=min(vertices, 10)
        )

    base.uv_sphere = detailed_uv_sphere
    base.capsule = detailed_capsule
    global _ORIGINAL_BUILD_BODY, _ORIGINAL_FACE_AND_HAIR, _ORIGINAL_ADD_CLOTHES
    _ORIGINAL_BUILD_BODY = base.build_body
    _ORIGINAL_FACE_AND_HAIR = base.add_face_and_hair
    _ORIGINAL_ADD_CLOTHES = base.add_clothes
    base.build_body = _cinematic_build_body
    base.add_face_and_hair = _cinematic_face_and_hair
    base.add_clothes = _cinematic_clothes




ACTIVE_PROFILE = None


def _cinematic_build_body(name, female=False):
    """Build a continuous anatomical silhouette instead of overlapping body balls.

    Coordinates remain in the source rig's Y-up convention. The torso, pelvis,
    neck and skull are lofted as one smooth surface; limbs are fused into it by
    voxel remeshing so the result deforms as a single weighted body mesh.
    """
    profile = ACTIVE_PROFILE or {}
    female_shape = bool(female or profile.get("id") == "miyar")
    # (height, half-width, half-depth, depth-centre). Closely spaced rings
    # describe waist, ribcage, shoulders, neck, jaw and cranium deliberately.
    rings = [
        (0.775, 0.105, 0.090, 0.000),
        (0.835, 0.145, 0.112, 0.000),
        (0.925, 0.185, 0.125, 0.000),
        (1.015, 0.180, 0.120, 0.000),
        (1.105, 0.145, 0.105, 0.000),
        (1.205, 0.150, 0.105, 0.000),
        (1.315, 0.195 if female_shape else 0.215, 0.125, 0.000),
        (1.405, 0.235 if female_shape else 0.255, 0.145, 0.000),
        (1.485, 0.255 if female_shape else 0.285, 0.145, 0.000),
        (1.535, 0.205 if female_shape else 0.235, 0.125, 0.000),
        (1.585, 0.090, 0.082, 0.000),
        (1.650, 0.068, 0.070, 0.000),
        (1.690, 0.078, 0.075, 0.000),
        (1.725, 0.092, 0.085, -0.002),
        (1.765, 0.112, 0.103, -0.003),
        (1.815, 0.132, 0.119, 0.000),
        (1.875, 0.139, 0.124, 0.006),
        (1.925, 0.122, 0.112, 0.010),
        (1.965, 0.075, 0.072, 0.010),
        (1.980, 0.018, 0.020, 0.010),
    ]
    segments = 32
    verts, faces = [], []
    for y, rx, rz, zc in rings:
        for index in range(segments):
            angle = (2.0 * math.pi * index) / segments
            verts.append((rx * math.cos(angle), y, zc + rz * math.sin(angle)))
    for row in range(len(rings) - 1):
        for col in range(segments):
            a = row * segments + col
            b = row * segments + (col + 1) % segments
            c = (row + 1) * segments + (col + 1) % segments
            d = (row + 1) * segments + col
            faces.append((a, b, c, d))
    faces.append(tuple(range(segments - 1, -1, -1)))
    last = (len(rings) - 1) * segments
    faces.append(tuple(last + i for i in range(segments)))
    mesh = bpy.data.meshes.new(name + "_AnatomicalSurface")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(base.SKIN)
    mesh.update()
    torso = bpy.data.objects.new(name + "_Torso", mesh)
    bpy.context.collection.objects.link(torso)
    parts = [torso]
    # Add restrained cheek and jaw volumes to break the featureless spherical
    # head silhouette; voxel remeshing fuses them into the same deforming body.
    parts.append(base.uv_sphere(name + "_FacialJaw", (0.0, 1.735, -0.035),
                                (0.090, 0.078, 0.086), base.SKIN, 20, 14))
    for side in (-1, 1):
        parts.append(base.uv_sphere(name + "_CheekVolume",
                                    (side * 0.078, 1.795, -0.060),
                                    (0.052, 0.060, 0.050), base.SKIN, 20, 14))
    # Shoulder-to-elbow and elbow-to-wrist proportions follow the rig joints.
    for side in (-1, 1):
        parts.append(base.capsule(name + "_UpperArm", (side*0.235,1.49,0.0),
                                  (side*0.295,1.18,0.0), 0.064, base.SKIN, 16))
        parts.append(base.capsule(name + "_Forearm", (side*0.295,1.18,0.0),
                                  (side*0.310,0.91,-0.004), 0.047, base.SKIN, 16))
        parts.append(base.uv_sphere(name + "_Palm", (side*0.31,0.855,-0.01),
                                    (0.048,0.075,0.032), base.SKIN, 20, 14))
        thigh_radius = 0.088 if female_shape else 0.083
        parts.append(base.capsule(name + "_Thigh", (side*0.12,0.96,0.0),
                                  (side*0.13,0.53,0.0), thigh_radius, base.SKIN, 16))
        parts.append(base.capsule(name + "_Calf", (side*0.13,0.53,0.0),
                                  (side*0.13,0.14,0.0), 0.052, base.SKIN, 16))
        parts.append(base.uv_sphere(name + "_Foot", (side*0.13,0.105,-0.075),
                                    (0.064,0.052,0.135), base.SKIN, 20, 14))
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = torso
    bpy.ops.object.join()
    body = bpy.context.object
    body.name = name + "_Body"
    # Keep the continuous anatomical silhouette while reducing body-only
    # geometry enough to satisfy the validated Android triangle budget.
    body.data.remesh_voxel_size = 0.022
    bpy.ops.object.voxel_remesh()
    smooth = body.modifiers.new("Anatomical surface relaxation", "SMOOTH")
    smooth.factor = 0.72
    smooth.iterations = 3
    polish = body.modifiers.new("Silhouette polish", "SUBSURF")
    polish.levels = 1
    polish.render_levels = 1
    decimate = body.modifiers.new("Android polygon budget", "DECIMATE")
    decimate.ratio = 0.68
    for polygon in body.data.polygons:
        polygon.use_smooth = True
    body["system_body_surface"] = "continuous_anatomical_loft"
    body["system_body_profile"] = "female_proportions" if female_shape else "male_proportions"
    return body


def _add_hair_chain(name, points, radius, material):
    """Build a tapered, flattened hair ribbon with a softly rounded edge."""
    verts, faces = [], []
    count = len(points)
    for index, coordinate in enumerate(points):
        point = Vector(coordinate)
        before = Vector(points[max(0, index - 1)])
        after = Vector(points[min(count - 1, index + 1)])
        tangent = (after - before).normalized()
        # A ribbon width vector follows the local head-facing plane rather than
        # creating a round tube; this reads as a lock of hair at portrait scale.
        width_axis = Vector((tangent.y, -tangent.x, 0.0))
        if width_axis.length < 0.001:
            width_axis = Vector((1.0, 0.0, 0.0))
        width_axis.normalize()
        taper = 1.0 - 0.72 * index / max(1, count - 1)
        half_width = radius * 1.75 * taper
        half_depth = radius * 0.20
        left = point - width_axis * half_width
        right = point + width_axis * half_width
        verts.extend([
            (left.x, left.y, left.z - half_depth),
            (right.x, right.y, right.z - half_depth),
            (left.x, left.y, left.z + half_depth),
            (right.x, right.y, right.z + half_depth),
        ])
    for index in range(count - 1):
        a = index * 4
        b = (index + 1) * 4
        faces.extend([
            (a, a + 1, b + 1, b),
            (a + 2, b + 2, b + 3, a + 3),
            (a, b, b + 2, a + 2),
            (a + 1, a + 3, b + 3, b + 1),
        ])
    mesh = bpy.data.meshes.new(name + "_TaperedHairRibbonMesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(material)
    mesh.update()
    strand = bpy.data.objects.new(name + "_TaperedHairRibbon", mesh)
    bpy.context.collection.objects.link(strand)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    bevel = strand.modifiers.new("Soft hair ribbon edges", "BEVEL")
    bevel.width = max(0.001, radius * 0.16)
    bevel.segments = 2
    return [strand]

def _cinematic_face_and_hair(name, female=False):
    parts = _ORIGINAL_FACE_AND_HAIR(name, female)
    profile = ACTIVE_PROFILE or {}
    retained = []
    for obj in parts:
        lowered = obj.name.lower()
        if "hair" in lowered:
            bpy.data.objects.remove(obj, do_unlink=True)
            continue
        if any(token in lowered for token in ("eyewhite", "iris", "pupil", "eyegl", "eyebrow", "eyelid", "nos", "mouth", "ear")):
            # Reduce toy-like oversized facial details; keep the eye assembly
            # proportionate to the head and soften the protruding nose silhouette.
            obj.location.x *= 0.98
            obj.location.y = 1.82 + (obj.location.y - 1.82) * 0.99
            # Seat facial pieces deeper into the head; the former forward placement
            # made the eyes and nose read as toy-like separate components.
            obj.location.z += 0.010
            if any(token in lowered for token in ("eyewhite", "iris", "pupil", "eyegl")):
                obj.scale.x *= 0.74
                obj.scale.y *= 0.72
                obj.scale.z *= 0.48
            elif "eyebrow" in lowered or "eyelid" in lowered:
                obj.scale *= 0.84
            elif "nose" in lowered or "nostril" in lowered:
                obj.scale.x *= 0.62
                obj.scale.y *= 0.72
                obj.scale.z *= 0.48
            elif "ear" in lowered:
                obj.scale.x *= 0.82
                obj.scale.y *= 0.88
                obj.scale.z *= 0.62
        retained.append(obj)

    hair = base.HAIR
    hair_parts = []
    # Build an overlapping crown volume instead of the thin floating disc
    # that produced a bald halo in earlier visual reviews.
    hair_parts.append(base.uv_sphere(
        name + "_HairCap", (0.0, 1.918, 0.018),
        (0.132, 0.070, 0.112), hair, 32, 24
    ))
    if profile.get("id") == "miyar":
        # Long, centre-parted, softly waved dark hair framing both sides of the face.
        hair_parts.append(base.uv_sphere(
            name + "_HairBackMass", (0.0, 1.63, 0.105),
            (0.128, 0.245, 0.052), hair, 32, 24
        ))
        for side in (-1, 1):
            for strand in range(5):
                offset = strand * 0.007
                points = [
                    (side * (0.092 + offset), 1.965, 0.020),
                    (side * (0.112 + offset), 1.925, -0.012),
                    (side * (0.128 + offset), 1.865, -0.035),
                    (side * (0.137 + offset), 1.795, -0.030),
                    (side * (0.140 + offset), 1.720, -0.020),
                    (side * (0.132 + offset), 1.640, -0.005),
                    (side * (0.126 + offset), 1.550, 0.005),
                    (side * (0.148 + offset), 1.390, 0.030),
                ]
                hair_parts.extend(_add_hair_chain(name + f"_LongWave_{side}_{strand}", points, 0.0088 - strand * 0.00045, hair))
            back_points = [
                (side * 0.085, 1.91, 0.075),
                (side * 0.125, 1.77, 0.105),
                (side * 0.135, 1.60, 0.115),
                (side * 0.115, 1.43, 0.105),
                (side * 0.145, 1.28, 0.085),
            ]
            hair_parts.extend(_add_hair_chain(name + f"_BackWave_{side}", back_points, 0.014, hair))
    else:
        # Short, textured, side-swept waves with neat temples and a natural hairline.
        hair_parts.append(base.uv_sphere(
            name + "_HairBackMass", (0.0, 1.83, 0.075),
            (0.118, 0.130, 0.050), hair, 32, 24
        ))
        for index in range(7):
            x = -0.105 + index * 0.035
            points = [
                (x, 1.985, 0.005),
                (x + 0.020, 1.955, -0.045),
                (x + 0.045, 1.910, -0.092),
                (x + 0.055, 1.875, -0.105),
            ]
            hair_parts.extend(_add_hair_chain(name + f"_Sweep_{index}", points, 0.020, hair))
        for side in (-1, 1):
            points = [
                (side * 0.125, 1.91, 0.015),
                (side * 0.145, 1.85, -0.015),
                (side * 0.142, 1.78, 0.005),
            ]
            hair_parts.extend(_add_hair_chain(name + f"_Temple_{side}", points, 0.020, hair))
    return retained + hair_parts


def _cinematic_clothes(name):
    parts = _ORIGINAL_ADD_CLOTHES(name)
    profile = ACTIVE_PROFILE or {}
    for obj in parts:
        lowered = obj.name.lower()
        if "jacket" in lowered:
            obj.scale.x *= 0.88
            obj.scale.z *= 0.94
        elif "sleeve" in lowered:
            obj.scale *= 0.90
        elif "trousers" in lowered:
            obj.scale.x *= 0.88
        elif "glove" in lowered:
            obj.scale *= 0.92
    # Continuous dark technical under-suit: close the exposed skin gaps visible
    # between armor plates while keeping each section weighted to the existing rig.
    # The pieces are deliberately simple and low-poly for the Android budget.
    underlayer = base.material(
        name + " - fitted technical under-suit",
        profile.get("cloth", (0.012, 0.018, 0.030)), 0.62, 0.0
    )
    if profile.get("id") == "miyar":
        torso_scale = (0.184, 0.325, 0.134)
        hip_scale = (0.185, 0.160, 0.132)
        arm_radius, forearm_radius = 0.076, 0.058
        thigh_radius, calf_radius = 0.104, 0.064
    else:
        torso_scale = (0.202, 0.335, 0.144)
        hip_scale = (0.196, 0.165, 0.138)
        arm_radius, forearm_radius = 0.079, 0.060
        thigh_radius, calf_radius = 0.101, 0.066
    # Torso and pelvis shells provide a continuous fabric foundation under armor.
    parts.append(base.uv_sphere(
        name + "_Jacket_UndersuitTorso", (0.0, 1.235, 0.006),
        torso_scale, underlayer, 20, 14
    ))
    parts.append(base.uv_sphere(
        name + "_Jacket_UndersuitPelvis", (0.0, 0.965, 0.004),
        hip_scale, underlayer, 20, 14
    ))
    # Bridge the inner-thigh gap with a flexible central gusset.
    parts.append(base.capsule(
        name + "_Jacket_Undersuit_Gusset",
        (0.0, 0.91, -0.002), (0.0, 0.57, -0.002),
        0.102 if profile.get("id") == "miyar" else 0.094,
        underlayer, 14
    ))
    for side in (-1, 1):
        parts.append(base.capsule(
            name + f"_Sleeve_UndersuitUpper_{side}",
            (side * 0.235, 1.49, 0.0), (side * 0.295, 1.18, 0.0),
            arm_radius, underlayer, 12
        ))
        parts.append(base.capsule(
            name + f"_Sleeve_UndersuitForearm_{side}",
            (side * 0.295, 1.18, 0.0), (side * 0.310, 0.91, -0.004),
            forearm_radius, underlayer, 12
        ))
        parts.append(base.capsule(
            name + f"_Trousers_UndersuitThigh_{side}",
            (side * 0.12, 0.96, 0.0), (side * 0.13, 0.53, 0.0),
            thigh_radius, underlayer, 12
        ))
        parts.append(base.capsule(
            name + f"_Shin_UndersuitCalf_{side}",
            (side * 0.13, 0.53, 0.0), (side * 0.13, 0.14, 0.0),
            calf_radius, underlayer, 12
        ))

    accent_color = profile.get("accent", (0.08, 0.35, 0.95))
    accent = base.material(
        name + " - emissive suit piping", accent_color, 0.28, 0.28
    )
    shader = accent.node_tree.nodes.get("Principled BSDF")
    if shader:
        if "Emission Color" in shader.inputs:
            shader.inputs["Emission Color"].default_value = (*accent_color, 1.0)
        if "Emission Strength" in shader.inputs:
            shader.inputs["Emission Strength"].default_value = 0.65
    for side in (-1, 1):
        parts.append(base.capsule(
            name + f"_NeonCollarPipe_{side}",
            (side * 0.105, 1.57, -0.142),
            (side * 0.165, 1.20, -0.132),
            0.0065, accent, 16
        ))
        parts.append(base.capsule(
            name + f"_NeonCollarShoulder_{side}",
            (side * 0.12, 1.55, -0.105),
            (side * 0.27, 1.49, -0.075),
            0.006, accent, 16
        ))
    return parts


def apply_profile(profile):
    # Both assistants use the explicitly requested light ivory complexion.
    set_material(base.SKIN, profile["skin"])
    set_material(base.HAIR, profile["hair"])
    set_material(base.CLOTH, profile["cloth"])
    set_material(base.TRIM, profile["trim"])
    set_material(base.PANTS, profile["pants"])
    set_material(base.SHOES, profile["shoes"])
    set_material(base.IRIS, profile["iris"])
    set_material(base.LIPS, profile["lips"])


def generate(profile, output):
    global ACTIVE_PROFILE
    ACTIVE_PROFILE = profile
    apply_profile(profile)
    timed_call(
        "generate_character:" + profile["id"],
        base.generate_character, profile["model_name"], profile["female"], output, "adult", False
    )

    arm = bpy.data.objects.get(profile["model_name"] + "_Rig")
    if arm is None:
        raise RuntimeError("Generated assistant armature is missing: " + profile["model_name"])

    arm["system_character_id"] = profile["id"]
    arm["system_character_role"] = profile["role"]
    arm["system_character_identity"] = "dedicated_assistant"
    arm["system_skin_tone"] = "ivory_white"
    arm["system_outfit_style"] = "modern_cinematic"
    arm["system_required_review"] = "visual_face_match_and_android_review"

    # Preserve a distinct face silhouette and hair volume for each assistant.
    for obj in bpy.context.scene.objects:
        if not obj.type == "MESH":
            continue
        if obj.name.endswith("_FaceSkin"):
            for vertex in obj.data.vertices:
                vertex.co.x *= profile["face_width"]
                vertex.co.y = (vertex.co.y - profile["face_center_y"]) * profile["face_height"] + profile["face_center_y"]
        elif obj.name.endswith("_Hair"):
            for vertex in obj.data.vertices:
                vertex.co.x *= profile["hair_width"]
                vertex.co.y *= profile["hair_height"]

    bpy.ops.object.select_all(action="DESELECT")
    for obj in bpy.context.scene.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = arm

    blend_path = os.path.join(output, profile["file_name"] + ".blend")
    glb_path = os.path.join(output, profile["file_name"] + ".glb")
    os.makedirs(output, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    timed_call("save_blend:" + profile["id"], bpy.ops.wm.save_as_mainfile, filepath=blend_path)
    timed_call("export_glb:" + profile["id"], bpy.ops.export_scene.gltf,
        filepath=glb_path,
        export_format="GLB",
        use_selection=True,
        export_animations=True,
        export_nla_strips=True,
        export_skins=True,
        export_apply=True,
        export_extras=True,
    )
    if not os.path.isfile(glb_path) or os.path.getsize(glb_path) < 10000:
        raise RuntimeError("Assistant GLB export is missing or unexpectedly small: " + glb_path)
    print("GENERATED_DEDICATED_ASSISTANT", profile["id"], glb_path)


def main():
    args = parse_args()
    faulthandler.enable()
    faulthandler.dump_traceback_later(60, repeat=True)
    install_stage_probes()
    print("ASSISTANT_GENERATOR_DIAGNOSTICS_ENABLED", flush=True)
    enable_cinematic_mesh_resolution()
    output = os.path.abspath(args.output)
    profiles = [
        {
            "id": "miyar", "model_name": "SYSTEM_MAYAR_CINEMATIC",
            "file_name": "SYSTEM_Mayar", "female": True,
            "role": "Hunter Guild leader and world guide",
            "skin": (0.91, 0.82, 0.75), "hair": (0.035, 0.018, 0.014),
            "cloth": (0.010, 0.014, 0.026), "trim": (0.02, 0.38, 0.45),
            "accent": (0.02, 0.72, 0.78),
            "pants": (0.045, 0.055, 0.075), "shoes": (0.025, 0.018, 0.015),
            "iris": (0.18, 0.09, 0.045), "lips": (0.48, 0.20, 0.19),
            "face_width": 0.96, "face_center_y": 1.82, "face_height": 1.02,
            "hair_width": 1.04, "hair_height": 1.04,
        },
        {
            "id": "adam", "model_name": "SYSTEM_ADAM_CINEMATIC",
            "file_name": "SYSTEM_Adam", "female": False,
            "role": "Power Tower leader and world guide",
            "skin": (0.92, 0.84, 0.77), "hair": (0.012, 0.010, 0.009),
            "cloth": (0.012, 0.018, 0.032), "trim": (0.05, 0.38, 0.88),
            "accent": (0.035, 0.42, 1.0),
            "pants": (0.025, 0.032, 0.045), "shoes": (0.012, 0.012, 0.014),
            "iris": (0.11, 0.075, 0.045), "lips": (0.40, 0.19, 0.17),
            "face_width": 1.04, "face_center_y": 1.82, "face_height": 0.98,
            "hair_width": 0.96, "hair_height": 0.96,
        },
    ]
    for profile in profiles:
        timed_call("assistant_profile:" + profile["id"], generate, profile, output)

    # Structural gate: do not report a successful generation unless both exports
    # contain the expected rig, weighted skin, and all assistant animation clips.
    sys.path.insert(0, str(HERE))
    import validate_mayar_adam_glb as validator  # noqa: E402
    for profile in profiles:
        report = timed_call("validate_glb:" + profile["id"], validator.validate,
            Path(output) / (profile["file_name"] + ".glb"),
            profile["id"],
        )
        print("VALIDATED_DEDICATED_ASSISTANT", report)


if __name__ == "__main__":
    main()
