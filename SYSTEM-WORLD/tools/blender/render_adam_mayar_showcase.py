import argparse
import os
import sys
import json
import bpy
from mathutils import Vector

def args_after_dash():
    argv = sys.argv
    argv = argv[argv.index("--") + 1:] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--profiles", required=True)
    return parser.parse_args(argv)

def look_at(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()

def principled(name, color, metallic=0.0, roughness=0.4):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    bs = mat.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, 1.0)
    bs.inputs["Metallic"].default_value = metallic
    bs.inputs["Roughness"].default_value = roughness
    return mat

def add_area(name, location, energy, color, size, target):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.color = color
    data.shape = "DISK"
    data.size = size
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.location = location
    look_at(obj, target)
    return obj

def import_character(path, identity, x, profile):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    created = set(bpy.data.objects) - before
    roots = [obj for obj in created if obj.parent not in created]
    if not roots:
        raise RuntimeError("No imported root objects found for " + identity)
    for root in roots:
        root.location.x += x
    bpy.context.view_layer.update()
    def hex_rgb(value):
        value = value.lstrip("#")
        return tuple(int(value[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    colors = profile.get("palette", {})
    palette = {
        "Cloth": hex_rgb(colors.get("primary", "#101722")),
        "Trim": hex_rgb(colors.get("metal", "#B58A45")),
        "Pants": hex_rgb(colors.get("secondary", "#202B3A")),
        "Glow": hex_rgb(colors.get("emissive", "#29D9FF")),
    }
    for root in roots:
        root["system_named_identity"] = identity
        root["system_identity_display_name"] = profile.get("display_name", identity.title())
        root["system_identity_profile_version"] = 1
        root["system_identity_reference_source"] = "SYSTEM-WORLD/data/characters/adam_mayar_identity_profiles.json"
    for obj in created:
        if obj.type != "MESH":
            continue
        # The generator exports its voxel-remeshed base body as a generic
        # "Sphere" mesh. In the current rig export this duplicate under-layer
        # renders as an oversized opaque shell and hides the fitted clothing.
        # Keep it in the GLB/rig assets, but exclude it from presentation renders;
        # the face, hands, sleeves, trousers and other fitted parts remain visible.
        if obj.data and obj.data.name.split(".")[0] == "Sphere":
            obj.hide_render = True
            print("SHOWCASE_HIDE_OCCLUDING_BASE_BODY", identity, obj.name)
        for slot in obj.material_slots:
            if not slot.material:
                continue
            source = slot.material
            for token, color in palette.items():
                if token.lower() in source.name.lower():
                    variant = source.copy()
                    variant.name = identity.title() + " - " + token + " PBR"
                    variant.diffuse_color = (*color, 1.0)
                    bs = variant.node_tree.nodes.get("Principled BSDF") if variant.use_nodes else None
                    if bs:
                        bs.inputs["Base Color"].default_value = (*color, 1.0)
                        bs.inputs["Roughness"].default_value = 0.42 if token == "Trim" else 0.68
                        bs.inputs["Metallic"].default_value = 0.48 if token == "Trim" else 0.0
                    slot.material = variant
                    break
    return roots, created

def scene_setup(output):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.eevee.taa_render_samples = 16
    scene.render.resolution_x = 1500
    scene.render.resolution_y = 1800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "AgX"
    scene.render.image_settings.color_depth = "8"
    world = bpy.data.worlds.new("SYSTEM Cinematic Studio") if not bpy.data.worlds else bpy.data.worlds[0]
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.012, 0.021, 0.038, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.32
    floor_mat = principled("Obsidian Studio Floor", (0.018, 0.028, 0.045), 0.34, 0.3)
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.035))
    bpy.context.object.name = "Studio Floor"
    bpy.context.object.data.materials.append(floor_mat)
    for x, color in ((-0.82, (0.03, 0.38, 0.68)), (0.82, (0.04, 0.62, 0.58))):
        bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=0.52, depth=0.055, location=(x, 0, 0))
        plinth = bpy.context.object
        plinth.name = "Cinematic Character Plinth"
        plinth.data.materials.append(principled("Plinth Alloy", (0.035, 0.055, 0.08), 0.72, 0.26))
        bevel = plinth.modifiers.new("Machined Rim", "BEVEL")
        bevel.width = 0.025
        bevel.segments = 3
        plinth.modifiers.new("Weighted Normals", "WEIGHTED_NORMAL")
        bpy.ops.mesh.primitive_torus_add(major_radius=0.49, minor_radius=0.009, major_segments=96, minor_segments=12, location=(x, 0, 0.032))
        bpy.context.object.data.materials.append(principled("Plinth Light " + str(x), color, 0.3, 0.24))
    add_area("Key Softbox", (3.5, 4.8, 5.5), 1050, (0.78, 0.88, 1.0), 4.0, (0, 0, 1.0))
    add_area("Warm Face Fill", (-3.8, 3.0, 3.2), 720, (1.0, 0.72, 0.48), 3.0, (0, 0, 1.1))
    add_area("Cool Rim", (0.0, -3.5, 4.6), 1250, (0.20, 0.52, 1.0), 2.5, (0, 0, 1.1))
    add_area("Front Eye Light", (0.0, 5.5, 2.2), 280, (1.0, 0.92, 0.82), 2.0, (0, 0, 1.7))
    camera_data = bpy.data.cameras.new("SYSTEM Portrait Camera")
    camera = bpy.data.objects.new("SYSTEM Portrait Camera", camera_data)
    bpy.context.collection.objects.link(camera)
    camera.location = (0.0, 8.5, 2.35)
    look_at(camera, (0.0, 0.0, 1.02))
    camera_data.lens = 58
    scene.camera = camera
    scene.render.filepath = os.path.join(output, "Adam_Mayar_Duo.png")
    return scene, camera

def main():
    args = args_after_dash()
    os.makedirs(args.output, exist_ok=True)
    with open(args.profiles, "r", encoding="utf-8") as handle:
        identity_profiles = json.load(handle).get("characters", {})
    for required_identity in ("adam", "mayar"):
        if required_identity not in identity_profiles:
            raise RuntimeError("Missing approved identity profile: " + required_identity)
    scene_profile_note = bpy.data.texts.new("SYSTEM_Adam_Mayar_Identity_Reference_Notes")
    scene_profile_note.write(json.dumps(identity_profiles, ensure_ascii=False, indent=2))
    bpy.context.scene["system_identity_profiles"] = "adam,mayar"
    bpy.context.scene["system_identity_reference_manifest"] = args.profiles
    male_path = os.path.join(args.input, "SYSTEM_Humanoid_Male.glb")
    female_path = os.path.join(args.input, "SYSTEM_Humanoid_Female.glb")
    if not os.path.isfile(male_path) or not os.path.isfile(female_path):
        raise FileNotFoundError("Both adult male and female generated GLBs are required.")
    scene, camera = scene_setup(args.output)
    adam_roots, adam_objects = import_character(male_path, "adam", -0.82, identity_profiles["adam"])
    mayar_roots, mayar_objects = import_character(female_path, "mayar", 0.82, identity_profiles["mayar"])
    scene.render.resolution_x = 1400
    scene.render.resolution_y = 900
    scene.render.filepath = os.path.join(args.output, "Adam_Mayar_Duo.png")
    bpy.ops.render.render(write_still=True)
    for obj in mayar_objects:
        obj.hide_render = True
    for root in adam_roots:
        root.location.x += 0.82
    scene.render.resolution_x = 1000
    scene.render.resolution_y = 1300
    scene.render.filepath = os.path.join(args.output, "Adam_Portrait.png")
    bpy.ops.render.render(write_still=True)
    for obj in mayar_objects:
        obj.hide_render = False
    for obj in adam_objects:
        obj.hide_render = True
    for root in mayar_roots:
        root.location.x -= 0.82
    scene.render.filepath = os.path.join(args.output, "Mayar_Portrait.png")
    bpy.ops.render.render(write_still=True)
    print("BLENDER_SHOWCASE_RENDERED", args.output)

if __name__ == "__main__":
    main()
