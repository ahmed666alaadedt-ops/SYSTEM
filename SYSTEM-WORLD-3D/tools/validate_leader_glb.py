#!/usr/bin/env python3
"""Identity-specific GLB checks for the authored Miyar and Adam leader assets."""
import json
import struct
import sys
from pathlib import Path

REQUIRED_SHAPES = {"smile", "confident", "concerned", "thinking", "presenting", "blink"}


def load_glb(path: Path):
    data = path.read_bytes()
    if len(data) < 20:
        raise ValueError("GLB is too small")
    magic, version, declared = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2 or declared != len(data):
        raise ValueError("invalid GLB 2.0 container")
    length, kind = struct.unpack_from("<II", data, 12)
    if kind != 0x4E4F534A:
        raise ValueError("first chunk is not JSON")
    return json.loads(data[20:20 + length].decode("utf-8").rstrip(" \t\r\n\0"))


def validate(path: Path, identity: str):
    doc = load_glb(path)
    meshes = doc.get("meshes", [])
    skins = doc.get("skins", [])
    animations = doc.get("animations", [])
    if not meshes or not skins or not animations:
        raise ValueError("mesh, skeletal skin and animation data are all required")
    if len(skins[0].get("joints", [])) < 30:
        raise ValueError("leader rig is missing expected body, hand and facial control bones")
    if len(animations) < 5:
        raise ValueError("expected at least five animation clips")
    shape_names = set()
    for mesh in meshes:
        extras = mesh.get("extras", {})
        for name in extras.get("targetNames", []):
            shape_names.add(str(name).lower())
    missing = sorted(REQUIRED_SHAPES - shape_names)
    if missing:
        raise ValueError("missing real facial morph targets: " + ", ".join(missing))
    skin_materials = [m for m in doc.get("materials", []) if "skin" in str(m.get("name", "")).lower()]
    if not skin_materials:
        raise ValueError("dedicated skin PBR material is missing")
    skin_factor = skin_materials[0].get("pbrMetallicRoughness", {}).get("baseColorFactor", [])
    if len(skin_factor) < 3 or skin_factor[0] < 0.90 or skin_factor[1] < 0.82 or skin_factor[2] < 0.76:
        raise ValueError("skin PBR material is not within the approved very fair ivory color range")
    node_text = json.dumps(doc.get("nodes", []), ensure_ascii=False).lower()
    if identity not in node_text:
        raise ValueError("identity metadata is missing from exported nodes")
    if "very_fair_ivory" not in node_text:
        raise ValueError("approved very fair ivory complexion metadata is missing")
    print(f"LEADER_GLB_VALIDATION_PASS identity={identity} meshes={len(meshes)} skins={len(skins)} animations={len(animations)} facial_shapes={len(shape_names)}")


if __name__ == "__main__":
    try:
        validate(Path(sys.argv[1]), sys.argv[2])
    except Exception as exc:
        print(f"LEADER_GLB_VALIDATION_FAIL: {exc}", file=sys.stderr)
        raise SystemExit(1)
