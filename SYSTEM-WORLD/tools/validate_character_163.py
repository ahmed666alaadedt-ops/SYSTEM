#!/usr/bin/env python3
"""Strict, dependency-free GLB gate for SYSTEM's 163-joint humanoid assets.

Usage:
  python3 SYSTEM-WORLD/tools/validate_character_163.py path/to/character.glb
  python3 SYSTEM-WORLD/tools/validate_character_163.py --batch path/to/a.glb path/to/b.glb

This checks GLB structure, one 163-joint skin, skin-weight attributes and the
five required animation names. It cannot prove visual quality or deformation.
Godot import and human visual review remain mandatory.
"""
from __future__ import annotations

import argparse
import json
import struct
import sys
from pathlib import Path

MAGIC = b"glTF"
JSON_CHUNK = 0x4E4F534A
REQUIRED_ANIMATIONS = {"idle", "walk", "run", "jump", "attack"}


class ValidationError(Exception):
    pass


def read_document(path: Path) -> dict:
    data = path.read_bytes()
    if len(data) < 20:
        raise ValidationError("GLB file is too small")
    magic, version, declared = struct.unpack_from("<4sII", data, 0)
    if magic != MAGIC or version != 2 or declared != len(data):
        raise ValidationError("invalid GLB header, version or declared file length")
    offset = 12
    document = None
    while offset < len(data):
        if offset + 8 > len(data):
            raise ValidationError("truncated GLB chunk header")
        length, kind = struct.unpack_from("<II", data, offset)
        offset += 8
        end = offset + length
        if end > len(data):
            raise ValidationError("GLB chunk exceeds file size")
        if kind == JSON_CHUNK and document is None:
            try:
                document = json.loads(data[offset:end].decode("utf-8").rstrip(" \\t\\r\\n\\0"))
            except (UnicodeDecodeError, json.JSONDecodeError) as exc:
                raise ValidationError(f"invalid GLB JSON: {exc}") from exc
        offset = end
    if not isinstance(document, dict) or document.get("asset", {}).get("version") != "2.0":
        raise ValidationError("missing glTF 2.0 JSON document")
    return document


def validate(path: Path) -> dict:
    doc = read_document(path)
    skins = doc.get("skins", [])
    if len(skins) != 1:
        raise ValidationError(f"expected exactly one skin, found {len(skins)}")
    joints = skins[0].get("joints", [])
    if len(joints) != 163:
        raise ValidationError(f"expected exactly 163 joints, found {len(joints)}")

    nodes = doc.get("nodes", [])
    skinned_nodes = [n for n in nodes if n.get("skin") == 0 and "mesh" in n]
    if not skinned_nodes:
        raise ValidationError("no mesh node is attached to skin 0")

    accessors = doc.get("accessors", [])
    meshes = doc.get("meshes", [])
    weighted = 0
    for mesh in meshes:
        for primitive in mesh.get("primitives", []):
            attrs = primitive.get("attributes", {})
            if "JOINTS_0" in attrs and "WEIGHTS_0" in attrs:
                ji, wi = int(attrs["JOINTS_0"]), int(attrs["WEIGHTS_0"])
                if ji >= len(accessors) or wi >= len(accessors):
                    raise ValidationError("skin attribute references missing accessor")
                weighted += 1
    if weighted == 0:
        raise ValidationError("no mesh primitive has both JOINTS_0 and WEIGHTS_0")

    animation_names = {
        str(animation.get("name", "")).strip().lower()
        for animation in doc.get("animations", [])
    }
    missing = sorted(REQUIRED_ANIMATIONS - animation_names)
    if missing:
        raise ValidationError("missing required animation clips: " + ", ".join(missing))

    triangle_count = 0
    for mesh in meshes:
        for primitive in mesh.get("primitives", []):
            if int(primitive.get("mode", 4)) != 4:
                continue
            if "indices" in primitive:
                idx = int(primitive["indices"])
                if idx >= len(accessors):
                    raise ValidationError("primitive references missing index accessor")
                count = int(accessors[idx].get("count", 0))
            else:
                pos = primitive.get("attributes", {}).get("POSITION")
                if pos is None or int(pos) >= len(accessors):
                    raise ValidationError("primitive has no valid POSITION accessor")
                count = int(accessors[int(pos)].get("count", 0))
            triangle_count += count // 3

    if triangle_count == 0:
        raise ValidationError("no triangle geometry found")
    return {
        "file": str(path),
        "bytes": path.stat().st_size,
        "skin_count": 1,
        "joint_count": len(joints),
        "skinned_primitives": weighted,
        "animation_names_found": sorted(animation_names),
        "triangle_count": triangle_count,
        "structural_gate": "PASS",
        "visual_review": "NOT_RUN",
        "godot_import": "NOT_RUN",
        "android_device_test": "NOT_RUN",
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("glb", nargs="?", type=Path)
    parser.add_argument("--batch", nargs="+", type=Path)
    args = parser.parse_args()
    files = args.batch or ([args.glb] if args.glb else [])
    if not files:
        parser.error("provide a GLB path or use --batch with GLB paths")
    failed = False
    for path in files:
        try:
            print(json.dumps(validate(path), ensure_ascii=False))
        except (OSError, ValidationError, ValueError, TypeError) as exc:
            failed = True
            print(json.dumps({"file": str(path), "structural_gate": "FAIL", "reason": str(exc)}, ensure_ascii=False))
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
