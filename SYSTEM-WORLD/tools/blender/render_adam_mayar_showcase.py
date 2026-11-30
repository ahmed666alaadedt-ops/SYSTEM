import argparse
import os
import sys
import json
import math
import bmesh
import bpy
from mathutils import Vector, Matrix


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


def principled(name, color, metallic=0.0, roughness=0.4, alpha=1.0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, alpha)
    mat.use_nodes = True
    bs = mat.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, alpha)
    bs.inputs["Metallic"].default_value = metallic
    bs.inputs["Roughness"].default_value = roughness
    if alpha < 1.0:
        if hasattr(mat, "surface_render_method"):
            mat.surface_render_method = "DITHERED"
        elif hasattr(mat, "blend_method"):
            mat.blend_method = "BLEND"
        bs.inputs["Alpha"].default_value = alpha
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


def hex_rgb(value):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def split_head_skin(body_obj, identity):
    """Keep the head/neck skin from the unified body mesh while removing the hidden under-clothing shell."""
    head_obj = body_obj.copy()
    head_obj.data = body_obj.data.copy()
    head_obj.name = identity.title() + "_HeadSkin"
    head_obj.data.name = identity.title() + "_HeadSkin_Mesh"
    bpy.context.collection.objects.link(head_obj)
    head_obj.parent = body_obj.parent
    head_obj.matrix_world = body_obj.matrix_world.copy()

    bm = bmesh.new()
    bm.from_mesh(head_obj.data)
    remove_faces = [face for face in bm.faces if face.calc_center_median().y < 1.545]
    if remove_faces:
        bmesh.ops.delete(bm, geom=remove_faces, context="FACES")
    loose_vertices = [vertex for vertex in bm.verts if not vertex.link_faces]
    if loose_vertices:
        bmesh.ops.delete(bm, geom=loose_vertices, context="VERTS")
    bm.to_mesh(head_obj.data)
    bm.free()
    head_obj.data.update()

    # Twin identity: same underlying face; Adam receives a modestly stronger jaw,
    # while Mayar retains the softer oval contour from her approved profile.
    for vertex in head_obj.data.vertices:
        y = vertex.co.y
        if 1.625 <= y <= 1.785:
            blend = max(0.0, min(1.0, (1.785 - y) / 0.16))
            if identity == "adam":
                vertex.co.x *= 1.0 + 0.055 * blend
                if y < 1.72 and vertex.co.z < 0.0:
                    vertex.co.z -= 0.006 * blend
            else:
                vertex.co.x *= 1.0 - 0.035 * blend
    head_obj.data.update()
    return head_obj


def bone_local_point(root, bone_name, point):
    if root.type == "ARMATURE" and root.pose and root.pose.bones.get(bone_name):
        return root.pose.bones[bone_name].matrix.inverted() @ Vector(point)
    return Vector(point)


def add_bone_parented_sphere(root, name, location, scale, material, bone_name):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20, location=(0, 0, 0))
    obj = bpy.context.object
    obj.name = name
    obj.parent = root
    if root.type == "ARMATURE" and root.pose and root.pose.bones.get(bone_name):
        obj.parent_type = "BONE"
        obj.parent_bone = bone_name
        obj.matrix_parent_inverse = Matrix.Identity(4)
        obj.location = bone_local_point(root, bone_name, location)
    else:
        obj.location = location
    obj.scale = scale
    obj.data.materials.append(material)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def add_cape(root, name, width, length, material):
    rows, columns = 9, 7
    vertices = []
    faces = []
    for row in range(rows):
        t = row / float(rows - 1)
        y = 1.57 - length * t
        half_width = 0.13 + width * t
        for column in range(columns):
            u = (column / float(columns - 1)) * 2.0 - 1.0
            x = u * half_width + 0.018 * math.sin(t * math.pi * 2.2 + u * 2.4)
            z = 0.12 + 0.065 * t + 0.022 * math.cos(u * math.pi * 2.0 + t * 3.2)
            vertices.append((x, y, z))
    for row in range(rows - 1):
        for column in range(columns - 1):
            a = row * columns + column
            b = a + 1
            c = a + columns + 1
            d = a + columns
            faces.append((a, b, c, d))
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bone = root.pose.bones.get("chest") if root.type == "ARMATURE" else None
    if bone:
        bone_inverse = bone.matrix.inverted()
        vertices = [tuple(bone_inverse @ Vector(vertex)) for vertex in vertices]
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = root
    obj.parent_type = "BONE"
    obj.parent_bone = "chest" if bone else ""
    obj.matrix_parent_inverse = Matrix.Identity(4)
    solidify = obj.modifiers.new("Fine cape thickness", "SOLIDIFY")
    solidify.thickness = 0.012
    smooth = obj.modifiers.new("Cape fabric smoothing", "SUBSURF")
    smooth.levels = 2
    return obj


def add_hair_strand(root, name, points, material, radius):
    curve = bpy.data.curves.new(name + "_Curve", "CURVE")
    curve.dimensions = "3D"
    curve.resolution_u = 16
    curve.bevel_depth = radius
    curve.bevel_resolution = 4
    spline = curve.splines.new("BEZIER")
    spline.bezier_points.add(len(points) - 1)
    bone = root.pose.bones.get("head") if root.type == "ARMATURE" else None
    bone_inverse = bone.matrix.inverted() if bone else Matrix.Identity(4)
    for point, coordinate in zip(spline.bezier_points, points):
        point.co = bone_inverse @ Vector(coordinate)
        point.handle_left_type = "AUTO"
        point.handle_right_type = "AUTO"
    curve.materials.append(material)
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.parent = root
    if bone:
        obj.parent_type = "BONE"
        obj.parent_bone = "head"
    obj.matrix_parent_inverse = Matrix.Identity(4)
    return obj


def add_named_armor(identity, root, profile):
    primary = hex_rgb(profile.get("palette", {}).get("primary", "#101722"))
    metal = hex_rgb(profile.get("palette", {}).get("metal", "#B58A45"))
    glow = hex_rgb(profile.get("palette", {}).get("emissive", "#29D9FF"))
    dark_armor = principled(identity.title() + " obsidian armor", primary, 0.78, 0.28)
    gold_armor = principled(identity.title() + " brushed gold armor", metal, 0.82, 0.24)
    cyan_gem = principled(identity.title() + " cyan energy inlay", glow, 0.42, 0.2)
    hair_material = principled(identity.title() + " deep dark hair", (0.018, 0.009, 0.008), 0.04, 0.62)

    # Layered chest armor, gold shoulder guards, bracers and knee plates.
    add_bone_parented_sphere(root, identity.title() + "_ChestGoldFrame", (0, 1.345, -0.158), (0.205, 0.185, 0.042), gold_armor, "chest")
    add_bone_parented_sphere(root, identity.title() + "_ChestObsidianPlate", (0, 1.345, -0.183), (0.181, 0.164, 0.046), dark_armor, "chest")
    add_bone_parented_sphere(root, identity.title() + "_SYSTEM_CyanCore", (0, 1.365, -0.229), (0.035, 0.045, 0.012), cyan_gem, "chest")
    for side in (-1, 1):
        add_bone_parented_sphere(root, identity.title() + "_ShoulderGold_" + str(side), (side * 0.255, 1.485, -0.012), (0.13, 0.085, 0.135), gold_armor, "upper_arm.L" if side < 0 else "upper_arm.R")
        add_bone_parented_sphere(root, identity.title() + "_ShoulderPlate_" + str(side), (side * 0.255, 1.49, -0.035), (0.112, 0.068, 0.12), dark_armor, "upper_arm.L" if side < 0 else "upper_arm.R")
        add_bone_parented_sphere(root, identity.title() + "_ForearmGuard_" + str(side), (side * 0.305, 1.045, -0.045), (0.064, 0.15, 0.072), gold_armor, "forearm.L" if side < 0 else "forearm.R")
        add_bone_parented_sphere(root, identity.title() + "_ForearmInset_" + str(side), (side * 0.305, 1.045, -0.071), (0.048, 0.13, 0.052), dark_armor, "forearm.L" if side < 0 else "forearm.R")
        add_bone_parented_sphere(root, identity.title() + "_KneeGuard_" + str(side), (side * 0.13, 0.525, -0.045), (0.074, 0.085, 0.07), gold_armor, "calf.L" if side < 0 else "calf.R")
        add_bone_parented_sphere(root, identity.title() + "_ShinPlate_" + str(side), (side * 0.13, 0.31, -0.02), (0.064, 0.15, 0.052), dark_armor, "calf.L" if side < 0 else "calf.R")
    add_bone_parented_sphere(root, identity.title() + "_GoldBeltBuckle", (0, 1.0, -0.17), (0.065, 0.048, 0.025), gold_armor, "pelvis")

    if identity == "adam":
        cape_material = principled("Adam midnight-blue cape", (0.018, 0.055, 0.11), 0.18, 0.48, 0.96)
        add_cape(root, "Adam_LongTacticalCape", 0.19, 1.05, cape_material)
        # Short layered locks reinforce Adam's neat masculine hairstyle.
        for index, x in enumerate((-0.075, -0.025, 0.025, 0.075)):
            add_hair_strand(root, "Adam_HairLock_" + str(index),
                            [(x, 2.005, -0.045), (x + 0.012, 1.965, -0.095), (x + 0.02, 1.925, -0.105)],
                            hair_material, 0.012)
    else:
        cape_material = principled("Mayar ice-blue translucent cape", (0.38, 0.78, 0.9), 0.12, 0.42, 0.68)
        add_cape(root, "Mayar_FlowingIceCape", 0.25, 0.92, cape_material)
        # Long face-framing waves: the approved Mayar look keeps long dark hair.
        for side in (-1, 1):
            for strand in range(2):
                offset = strand * 0.035
                add_hair_strand(root, "Mayar_LongWave_%s_%s" % (side, strand),
                                [(side * (0.12 + offset), 1.94, -0.015),
                                 (side * (0.15 + offset), 1.78, 0.005),
                                 (side * (0.14 + offset), 1.59, 0.045),
                                 (side * (0.18 + offset), 1.43, 0.07)],
                                hair_material, 0.022 if strand == 0 else 0.016)


def import_character(path, identity, x, profile, output):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    created = set(bpy.data.objects) - before
    roots = [obj for obj in created if obj.parent not in created]
    if not roots:
        raise RuntimeError("No imported root objects found for " + identity)
    for root in roots:
        root.location.x += x
    bpy.context.view_layer.update()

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
        root["system_identity_profile_version"] = 2
        root["system_identity_reference_source"] = "SYSTEM-WORLD/data/characters/adam_mayar_identity_profiles.json"

    for obj in list(created):
        if obj.type != "MESH":
            continue
        if obj.data and obj.data.name.split(".")[0] == "Sphere":
            head_obj = split_head_skin(obj, identity)
            created.add(head_obj)
            print("SHOWCASE_SPLIT_HEAD_SKIN", identity, len(head_obj.data.vertices))
            bpy.data.objects.remove(obj, do_unlink=True)
            created.discard(obj)
            continue
        if identity == "adam" and any(token in obj.name.lower() for token in ("beard", "mustache", "moustache")):
            bpy.data.objects.remove(obj, do_unlink=True)
            created.discard(obj)
            continue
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
                        bs.inputs["Roughness"].default_value = 0.38 if token == "Trim" else 0.58
                        bs.inputs["Metallic"].default_value = 0.72 if token == "Trim" else (0.12 if token == "Cloth" else 0.0)
                    slot.material = variant
                    break

    for root in roots:
        add_named_armor(identity, root, profile)
    bpy.context.view_layer.update()
    created = set(bpy.data.objects) - before
    return roots, created


def export_named_glb(path, roots, created):
    if not roots:
        raise RuntimeError("Cannot export named character without armature root.")
    original_locations = [(root, root.location.copy()) for root in roots]
    for root in roots:
        root.location.x = 0.0
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action="DESELECT")
    export_objects = [obj for obj in created if obj.name in bpy.data.objects]
    for obj in export_objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = roots[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_animations=True)
    for root, location in original_locations:
        root.location = location
    bpy.context.view_layer.update()
    print("NAMED_CHARACTER_GLB_EXPORTED", path, len(export_objects))


def scene_setup(output):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.eevee.taa_render_samples = 32
    scene.render.resolution_x = 1400
    scene.render.resolution_y = 1100
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "AgX"
    scene.render.image_settings.color_depth = "8"
    world = bpy.data.worlds.new("SYSTEM Cinematic Studio") if not bpy.data.worlds else bpy.data.worlds[0]
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.006, 0.012, 0.026, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.28

    # Small, non-reflective dark floor; no foreground plane that can obscure feet.
    floor_mat = principled("Obsidian matte studio floor", (0.008, 0.014, 0.026), 0.0, 0.92)
    bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 0, -0.055))
    floor = bpy.context.object
    floor.name = "Matte Studio Floor"
    floor.data.materials.append(floor_mat)

    for x, color in ((-0.82, (0.03, 0.38, 0.68)), (0.82, (0.04, 0.62, 0.58))):
        bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=0.48, depth=0.045, location=(x, 0, -0.018))
        plinth = bpy.context.object
        plinth.name = "Cinematic Character Plinth"
        plinth.data.materials.append(principled("Plinth Alloy", (0.018, 0.03, 0.05), 0.68, 0.32))
        bevel = plinth.modifiers.new("Machined Rim", "BEVEL")
        bevel.width = 0.018
        bevel.segments = 3
        plinth.modifiers.new("Weighted Normals", "WEIGHTED_NORMAL")
        bpy.ops.mesh.primitive_torus_add(major_radius=0.45, minor_radius=0.008, major_segments=96, minor_segments=12, location=(x, 0, 0.008))
        bpy.context.object.data.materials.append(principled("Plinth Light " + str(x), color, 0.3, 0.24))

    add_area("Key Softbox", (3.2, 4.0, 4.2), 850, (0.78, 0.88, 1.0), 3.4, (0, 0, 1.0))
    add_area("Warm Face Fill", (-3.0, 2.8, 2.8), 520, (1.0, 0.72, 0.48), 3.0, (0, 0, 1.25))
    add_area("Cool Rim", (0.0, -2.8, 3.8), 950, (0.20, 0.52, 1.0), 2.5, (0, 0, 1.1))
    add_area("Front Eye Light", (0.0, 5.0, 2.4), 220, (1.0, 0.92, 0.82), 2.0, (0, 0, 1.7))

    camera_data = bpy.data.cameras.new("SYSTEM Portrait Camera")
    camera = bpy.data.objects.new("SYSTEM Portrait Camera", camera_data)
    bpy.context.collection.objects.link(camera)
    camera.location = (0.0, 6.8, 2.55)
    look_at(camera, (0.0, 0.0, 1.0))
    camera_data.lens = 45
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
    adam_roots, adam_objects = import_character(male_path, "adam", -0.82, identity_profiles["adam"], args.output)
    mayar_roots, mayar_objects = import_character(female_path, "mayar", 0.82, identity_profiles["mayar"], args.output)

    export_named_glb(os.path.join(args.output, "Adam_Named_Character.glb"), adam_roots, adam_objects)
    export_named_glb(os.path.join(args.output, "Mayar_Named_Character.glb"), mayar_roots, mayar_objects)

    scene.render.resolution_x = 1500
    scene.render.resolution_y = 1050
    camera.location = (0.0, 7.0, 2.45)
    look_at(camera, (0.0, 0.0, 1.0))
    camera.data.lens = 45
    scene.render.filepath = os.path.join(args.output, "Adam_Mayar_Duo.png")
    bpy.ops.render.render(write_still=True)

    for obj in mayar_objects:
        obj.hide_render = True
    for root in adam_roots:
        root.location.x += 0.82
    scene.render.resolution_x = 950
    scene.render.resolution_y = 1250
    camera.location = (0.0, 6.0, 2.45)
    look_at(camera, (0.0, 0.0, 1.0))
    camera.data.lens = 58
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

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(args.output, "Adam_Mayar_Showcase.blend"))
    print("BLENDER_SHOWCASE_RENDERED", args.output)


if __name__ == "__main__":
    main()
