#!/usr/bin/env python3
"""Render neutral multi-angle GLB inspection previews; never edits or exports source meshes."""
import argparse
import os
import sys
import bpy
from mathutils import Vector


def args_from_blender():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output-dir", required=True)
    parser.add_argument("--character", required=True)
    return parser.parse_args(argv)


def make_area(name, location, energy, size, target):
    data = bpy.data.lights.new(name, type="AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()
    return obj


def main():
    args = args_from_blender()
    source = os.path.abspath(args.input)
    if not os.path.isfile(source):
        raise FileNotFoundError(source)

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=source)
    scene = bpy.context.scene
    meshes = [o for o in scene.objects if o.type == "MESH"]
    if not meshes:
        raise RuntimeError("No mesh objects imported from GLB")

    corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    low = Vector(tuple(min(v[i] for v in corners) for i in range(3)))
    high = Vector(tuple(max(v[i] for v in corners) for i in range(3)))
    center = (low + high) * 0.5
    height = max(high.z - low.z, 0.1)
    radius = max((high - low).length * 0.5, height * 0.5)

    try:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    except Exception:
        scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 768
    scene.render.resolution_y = 1024
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.film_transparent = False
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "Medium High Contrast"
    scene.view_settings.exposure = 0
    scene.view_settings.gamma = 1

    world = bpy.data.worlds.new("Inspection Studio World") if not scene.world else scene.world
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.055, 0.065, 0.085, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.45

    floor_mat = bpy.data.materials.new("Neutral Inspection Floor")
    floor_mat.diffuse_color = (0.075, 0.085, 0.105, 1)
    floor_mat.use_nodes = True
    floor_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.075, 0.085, 0.105, 1)
    floor_mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.82
    bpy.ops.mesh.primitive_plane_add(size=height * 8, location=(center.x, center.y, low.z - height * 0.015))
    floor = bpy.context.object
    floor.name = "Inspection Floor (preview only)"
    floor.data.materials.append(floor_mat)

    target = (center.x, center.y, center.z)
    make_area("Key Softbox", (center.x - radius * 2, center.y - radius * 3, center.z + height * 1.1), 1500, height * 1.2, target)
    make_area("Fill Softbox", (center.x + radius * 2.2, center.y - radius * 1.2, center.z + height * 0.35), 850, height * 1.5, target)
    make_area("Rim Softbox", (center.x, center.y + radius * 2.5, center.z + height * 0.9), 1800, height, target)

    camera_data = bpy.data.cameras.new("Inspection Camera")
    camera = bpy.data.objects.new("Inspection Camera", camera_data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = height * 1.18
    camera_data.lens = 50

    os.makedirs(args.output_dir, exist_ok=True)
    views = {
        "front": (center.x, center.y - radius * 3.8, center.z + height * 0.06),
        "three_quarter": (center.x + radius * 2.7, center.y - radius * 2.7, center.z + height * 0.06),
        "back": (center.x, center.y + radius * 3.8, center.z + height * 0.06),
    }
    for view, position in views.items():
        camera.location = position
        camera.rotation_euler = (Vector(target) - camera.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(args.output_dir, f"{args.character}_{view}.png")
        bpy.ops.render.render(write_still=True)

    print(f"Inspection previews written to {args.output_dir}; source GLB was not modified.")


if __name__ == "__main__":
    main()
