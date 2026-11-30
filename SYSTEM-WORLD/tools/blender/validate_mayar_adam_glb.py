#!/usr/bin/env python3
"""Structural validator for the dedicated Mayar and Adam GLB exports.

Usage:
  python3 SYSTEM-WORLD/tools/blender/validate_mayar_adam_glb.py \
    SYSTEM-WORLD-3D/assets/assistants
"""
import json
import struct
import sys
from pathlib import Path

EXPECTED = {
    "SYSTEM_Mayar.glb": "miyar",
    "SYSTEM_Adam.glb": "adam",
}
REQUIRED_ANIMATIONS = {
    "Idle_Breathing",
    "Walk_Cycle",
    "Run_Cycle",
    "Jump_Animation",
    "Attack_Animation",
    "Block_Animation",
    "Facial_Blink",
    "Facial_Talking",
}


def read_glb(path: Path):
    data = path.read_bytes()
    if len(data) < 20:
        raise ValueError(f"{path.name}: file is too small to be a GLB")
    magic, version, total_length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2 or total_length != len(data):
        raise ValueError(f"{path.name}: invalid GLB 2.0 header or length")
    offset = 12
    document = None
    while offset + 8 <= len(data):
        chunk_length, chunk_type = struct.unpack_from("<I4s", data, offset)
        offset += 8
        chunk = data[offset:offset + chunk_length]
        if len(chunk) != chunk_length:
            raise ValueError(f"{path.name}: truncated GLB chunk")
        if chunk_type == b"JSON":
            document = json.loads(chunk.decode("utf-8").rstrip(" \t\r\n\0"))
            break
        offset += chunk_length
    if document is None:
        raise ValueError(f"{path.name}: JSON chunk missing")
    return document


def validate(path: Path, expected_identity: str):
    if not path.is_file():
        raise FileNotFoundError(path)
    doc = read_glb(path)
    nodes = doc.get("nodes", [])
    meshes = doc.get("meshes", [])
    skins = doc.get("skins", [])
    animations = {item.get("name", "") for item in doc.get("animations", [])}
    material_docs = doc.get("materials", [])
    materials = [item.get("name", "") for item in material_docs]
    node_extras = [node.get("extras", {}) for node in nodes]
    mesh_primitives = [
        primitive
        for mesh in meshes
        for primitive in mesh.get("primitives", [])
    ]
    weighted_primitives = [
        primitive for primitive in mesh_primitives
        if "JOINTS_0" in primitive.get("attributes", {})
        and "WEIGHTS_0" in primitive.get("attributes", {})
    ]
    animation_channels = sum(
        len(animation.get("channels", []))
        for animation in doc.get("animations", [])
    )
    skin_factors = [
        item.get("pbrMetallicRoughness", {}).get("baseColorFactor", [])
        for item in material_docs
        if "skin" in item.get("name", "").lower()
    ]
    if not nodes or not meshes or not skins:
        raise ValueError(f"{path.name}: expected nodes, meshes and a skinned rig")
    if not any("Rig" in node.get("name", "") for node in nodes):
        raise ValueError(f"{path.name}: named assistant rig node missing")
    if len(skins) < 1 or len(skins[0].get("joints", [])) < 20:
        raise ValueError(f"{path.name}: skeletal joint count below 20")
    if not weighted_primitives:
        raise ValueError(f"{path.name}: no mesh primitive has JOINTS_0 and WEIGHTS_0 skinning data")
    identity_matches = [
        extras for extras in node_extras
        if extras.get("system_character_id") == expected_identity
        and extras.get("system_character_identity") == "dedicated_assistant"
    ]
    if not identity_matches:
        raise ValueError(f"{path.name}: dedicated assistant identity metadata is missing")
    missing = sorted(REQUIRED_ANIMATIONS - animations)
    if missing:
        raise ValueError(f"{path.name}: missing animation clips: {', '.join(missing)}")
    if animation_channels < 8:
        raise ValueError(f"{path.name}: exported animation channels are unexpectedly empty")
    if not skin_factors:
        raise ValueError(f"{path.name}: skin material is missing")
    # Confirm the exported material is genuinely light/fair, not just named so.
    if not any(
        len(factor) >= 3
        and factor[0] >= 0.78
        and factor[1] >= 0.68
        and factor[2] >= 0.60
        and factor[0] >= factor[1] >= factor[2]
        for factor in skin_factors
    ):
        raise ValueError(f"{path.name}: exported skin color is not within the approved ivory range")
    return {
        "file": path.name,
        "identity": expected_identity,
        "bytes": path.stat().st_size,
        "nodes": len(nodes),
        "meshes": len(meshes),
        "skins": len(skins),
        "joints": len(skins[0].get("joints", [])),
        "weighted_primitives": len(weighted_primitives),
        "animation_channels": animation_channels,
        "animations": sorted(animations),
        "materials": materials,
        "skin_base_color_factors": skin_factors,
        "result": "PASS",
    }


def main():
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("SYSTEM-WORLD-3D/assets/assistants")
    reports = [validate(folder / filename, identity) for filename, identity in EXPECTED.items()]
    print(json.dumps({"assistant_models": reports, "result": "PASS"}, indent=2))


if __name__ == "__main__":
    main()
