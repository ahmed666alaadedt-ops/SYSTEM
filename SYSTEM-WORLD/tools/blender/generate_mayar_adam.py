#!/usr/bin/env python3
"""Generate dedicated ivory-skinned Mayar and Adam assistant models.\n# Dedicated assistant generation pipeline revision: 2026-11-30; CI-gated exports with validated branch publication.

This deliberately reuses the proven humanoid rig/animation builder while keeping
assistant materials and output assets separate from generic NPC models.
Run with Blender 4.3:
blender --background --factory-startup --python-exit-code 1 --python generate_mayar_adam.py -- --output SYSTEM-WORLD-3D/assets/assistants
"""
import argparse
import faulthandler
import os
import sys
import time
from pathlib import Path

import bpy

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
        return original_uv_sphere(
            name, loc, scale, mat,
            segments=max(segments, 20), rings=max(rings, 16)
        )

    def detailed_capsule(name, a, b, radius, mat, vertices=16):
        return original_capsule(
            name, a, b, radius, mat, vertices=max(vertices, 16)
        )

    base.uv_sphere = detailed_uv_sphere
    base.capsule = detailed_capsule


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
            "cloth": (0.025, 0.12, 0.24), "trim": (0.72, 0.48, 0.16),
            "pants": (0.045, 0.055, 0.075), "shoes": (0.025, 0.018, 0.015),
            "iris": (0.12, 0.24, 0.30), "lips": (0.48, 0.20, 0.19),
            "face_width": 0.96, "face_center_y": 1.82, "face_height": 1.02,
            "hair_width": 1.04, "hair_height": 1.04,
        },
        {
            "id": "adam", "model_name": "SYSTEM_ADAM_CINEMATIC",
            "file_name": "SYSTEM_Adam", "female": False,
            "role": "Power Tower leader and world guide",
            "skin": (0.92, 0.84, 0.77), "hair": (0.012, 0.010, 0.009),
            "cloth": (0.055, 0.075, 0.12), "trim": (0.68, 0.16, 0.12),
            "pants": (0.025, 0.032, 0.045), "shoes": (0.012, 0.012, 0.014),
            "iris": (0.16, 0.10, 0.055), "lips": (0.40, 0.19, 0.17),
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
