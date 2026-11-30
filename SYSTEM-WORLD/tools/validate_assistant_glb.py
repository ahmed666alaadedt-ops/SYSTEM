#!/usr/bin/env python3
"""Validate Ara 3D Gen assistant GLB exports before Godot imports them."""
from __future__ import annotations
import json
import struct
import sys
from pathlib import Path

def read_glb(path: Path) -> dict:
    data = path.read_bytes()
    if len(data) < 20 or data[:4] != b"glTF":
        raise ValueError("invalid GLB header")
    version, declared_length = struct.unpack_from("<II", data, 4)
    if version != 2 or declared_length != len(data):
        raise ValueError(f"unsupported GLB version/length: v{version}, {declared_length}/{len(data)}")
    offset = 12
    while offset + 8 <= len(data):
        chunk_length, chunk_type = struct.unpack_from("<II", data, offset)
        offset += 8
        chunk = data[offset:offset + chunk_length]
        offset += chunk_length
        if chunk_type == 0x4E4F534A:
            return json.loads(chunk.decode("utf-8").rstrip(" \t\r\n\0"))
    raise ValueError("GLB has no JSON chunk")

def validate(path: Path) -> None:
    doc = read_glb(path)
    meshes = doc.get("meshes", [])
    skins = doc.get("skins", [])
    animations = doc.get("animations", [])
    materials = doc.get("materials", [])
    if not meshes or not skins or not animations or not materials:
        raise ValueError(f"missing meshes/skin/animations/PBR materials: {len(meshes)}/{len(skins)}/{len(animations)}/{len(materials)}")
    names = set()
    target_count = 0
    for mesh in meshes:
        extras = mesh.get("extras", {})
        for name in extras.get("targetNames", []):
            names.add(name)
        for primitive in mesh.get("primitives", []):
            primitive_extras = primitive.get("extras", {})
            for name in primitive_extras.get("targetNames", []):
                names.add(name)
            target_count = max(target_count, len(primitive.get("targets", [])))
    for name in doc.get("extras", {}).get("targetNames", []):
        names.add(name)
    if target_count < 20:
        raise ValueError(f"facial blend shapes missing: maximum target count is {target_count}, expected at least 20")
    missing_blinks = {"eyeBlinkLeft", "eyeBlinkRight"} - names
    if missing_blinks:
        raise ValueError(f"bilateral facial blink blend shapes are missing: {sorted(missing_blinks)}")
    visemes = {name for name in names if name.startswith("viseme_")}
    if len(visemes) < 14:
        raise ValueError(f"speech blend shapes missing: found {len(visemes)}, expected 14")
    print(f"PASS {path.name}: {len(meshes)} meshes, {len(skins)} skin(s), {len(animations)} animation(s), {target_count} blend shapes, {len(visemes)} visemes, {len(materials)} materials")

def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: validate_assistant_glb.py <model.glb> [...]", file=sys.stderr)
        return 2
    for raw in sys.argv[1:]:
        path = Path(raw)
        try:
            validate(path)
        except Exception as exc:
            print(f"FAIL {path}: {exc}", file=sys.stderr)
            return 1
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
