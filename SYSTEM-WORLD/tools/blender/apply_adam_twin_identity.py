import os
import sys
import bpy

def args_after_dash():
    argv=sys.argv
    argv=argv[argv.index("--")+1:] if "--" in argv else []
    import argparse
    p=argparse.ArgumentParser()
    p.add_argument("--male-glb",required=True)
    return p.parse_args(argv)

def material(name,color,roughness=0.82):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*color,1.0)
    m.use_nodes=True
    bs=m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=(*color,1.0)
    bs.inputs["Roughness"].default_value=roughness
    return m

def add_ellipsoid(name,location,scale,mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=16,location=location)
    o=bpy.context.object
    o.name=name
    o.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(mat)
    for p in o.data.polygons:p.use_smooth=True
    return o

def main():
    args=args_after_dash()
    path=os.path.abspath(args.male_glb)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    armatures=[o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
    if not armatures:
        raise RuntimeError("Adam male base GLB has no armature")
    arm=armatures[0]
    if arm.data.bones.get("head") is None:
        raise RuntimeError("Adam rig is missing the head bone")
    beard=material("Adam - short neat dark beard",(0.025,0.014,0.011))
    parts=[]
    # The male and female templates share the same base head/eye/nose geometry.
    # These fitted facial-hair meshes give Adam a masculine twin presentation.
    parts.append(add_ellipsoid("Adam_Beard_Jaw",(0,0.105,1.715),(0.105,0.024,0.072),beard))
    parts.append(add_ellipsoid("Adam_Beard_Left",( -0.075,0.105,1.755),(0.040,0.021,0.050),beard))
    parts.append(add_ellipsoid("Adam_Beard_Right",(0.075,0.105,1.755),(0.040,0.021,0.050),beard))
    parts.append(add_ellipsoid("Adam_Mustache_Left",(-0.026,0.151,1.765),(0.031,0.012,0.012),beard))
    parts.append(add_ellipsoid("Adam_Mustache_Right",(0.026,0.151,1.765),(0.031,0.012,0.012),beard))
    for obj in parts:
        obj.parent=arm
        obj.parent_type="BONE"
        obj.parent_bone="head"
        obj.matrix_parent_inverse=arm.matrix_world.inverted()
        obj["system_identity_detail"]="adam_short_neat_beard_moustache"
    bpy.ops.object.select_all(action="DESELECT")
    for obj in bpy.context.scene.objects:
        if obj.type in {"MESH","ARMATURE"}:
            obj.select_set(True)
    bpy.context.view_layer.objects.active=arm
    temp=path+".tmp.glb"
    bpy.ops.export_scene.gltf(filepath=temp,export_format="GLB",use_selection=True,export_animations=True,export_skins=True,export_apply=True)
    os.replace(temp,path)
    print("ADAM_FACIAL_HAIR_APPLIED",path)

if __name__=="__main__":
    main()
