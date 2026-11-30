#!/usr/bin/env python3
"""Render neutral full-body and portrait review images from assistant Blender sources. Models use Z-up after export assembly."""
import argparse
import math
import os
from pathlib import Path
import bpy
from mathutils import Vector

def args():
    argv = __import__("sys").argv
    argv = argv[argv.index("--") + 1:] if "--" in argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--input-dir", required=True)
    p.add_argument("--output-dir", required=True)
    return p.parse_args(argv)

def aim(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()

def area_light(name, location, energy, size, color, target=(0, 0, 1.0)):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    data.color = color
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = location
    aim(obj, target)
    return obj

def make_studio():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.eevee.taa_render_samples = 24
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "AgX"
    world = bpy.data.worlds.new("Assistant Review Studio") if not bpy.data.worlds else bpy.data.worlds[0]
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.035, 0.045, 0.065, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.35

    floor_mat = bpy.data.materials.new("Review Studio Floor")
    floor_mat.diffuse_color = (0.045, 0.055, 0.075, 1)
    floor_mat.use_nodes = True
    floor_mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.045, 0.055, 0.075, 1)
    floor_mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.82
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.015))
    floor = bpy.context.object
    floor.name = "REVIEW_ONLY_StudioFloor"
    floor.data.materials.append(floor_mat)

    area_light("REVIEW_Key", (-3.5, -4.5, 4.0), 850, 4.0, (1.0, 0.82, 0.68))
    area_light("REVIEW_Fill", (3.5, -2.8, 3.0), 600, 3.5, (0.68, 0.80, 1.0))
    area_light("REVIEW_Rim", (0.5, 3.5, 2.8), 1000, 3.0, (1.0, 0.72, 0.48))
    area_light("REVIEW_Front", (0.0, -1.9, 4.0), 180, 2.0, (1.0, 1.0, 1.0))

def render_view(name, target, location, lens, resolution, output):
    started = __import__("time").monotonic()
    print("ASSISTANT_RENDER_START", name, "resolution=", resolution, "samples=", bpy.context.scene.eevee.taa_render_samples, flush=True)
    scene = bpy.context.scene
    cam_data = bpy.data.cameras.new("REVIEW_Camera_" + name)
    cam = bpy.data.objects.new("REVIEW_Camera_" + name, cam_data)
    scene.collection.objects.link(cam)
    cam.location = location
    aim(cam, target)
    cam.data.lens = lens
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = resolution
    scene.render.filepath = str(output)
    bpy.ops.render.render(write_still=True)
    if not os.path.isfile(output) or os.path.getsize(output) < 1024:
        raise RuntimeError("Preview render missing or empty: " + str(output))
    print("ASSISTANT_RENDER_END", name, "seconds=", round(__import__("time").monotonic() - started, 2), "bytes=", os.path.getsize(output), flush=True)
    bpy.data.objects.remove(cam, do_unlink=True)
    bpy.data.cameras.remove(cam_data)

def main():
    a = args()
    os.makedirs(a.output_dir, exist_ok=True)
    for identity, filename in (("Mayar", "SYSTEM_Mayar.blend"), ("Adam", "SYSTEM_Adam.blend")):
        source = Path(a.input_dir) / filename
        if not source.is_file():
            raise FileNotFoundError(source)
        bpy.ops.wm.open_mainfile(filepath=str(source))
        make_studio()
        prefix = Path(a.output_dir) / identity.lower()
        render_view(identity + "_FullBody", (0, 0, 1.0), (2.45, -6.8, 1.55), 52, (900, 1200), str(prefix) + "_full.png")
        render_view(identity + "_Portrait", (0, 0, 1.78), (0.45, -2.25, 1.88), 72, (900, 900), str(prefix) + "_portrait.png")
        print("ASSISTANT_VISUAL_REVIEW_RENDERED", identity, flush=True)

if __name__ == "__main__":
    main()
