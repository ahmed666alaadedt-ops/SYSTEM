#!/usr/bin/env python3
"""Validate that Mayar's animated facial controls actually influence GLB vertices.

This prevents tests from passing merely because an unweighted bone rotates.
The original GLB and its 163-joint skeleton are read-only inputs.
"""
from __future__ import annotations

import json
import struct
import sys
import zipfile
from collections import Counter
from pathlib import Path

EXPECTED_JOINTS = 163
PACKAGE_MEMBER = (
    "Mayar_163Bone_Godot_Import_Package/"
    "SYSTEM-WORLD-3D/assets/characters/Mayar_Base_Female.glb"
)
REQUIRED_WEIGHTED_FACE_BONES = {
    "jaw", "oris01", "oris03.L", "oris03.R", "oris05",
    "oris07.L", "oris07.R", "levator05.L", "levator05.R",
    "levator06.L", "levator06.R", "eye.L", "eye.R",
    "orbicularis03.L", "orbicularis04.L",
    "orbicularis03.R", "orbicularis04.R",
    "oculi01.L", "oculi01.R", "risorius03.L", "risorius03.R",
}


def read_glb(data: bytes) -> tuple[dict, bytes]:
    if data[:4] != b"glTF":
        raise ValueError("Source asset is not a GLB file")
    version, total_length = struct.unpack_from("<II", data, 4)
    if version != 2 or total_length != len(data):
        raise ValueError("Invalid GLB 2.0 header or declared length")
    offset = 12
    document = None
    binary = None
    while offset < len(data):
        chunk_length, chunk_type = struct.unpack_from("<I4s", data, offset)
        offset += 8
        chunk = data[offset:offset + chunk_length]
        if len(chunk) != chunk_length:
            raise ValueError("Truncated GLB chunk")
        offset += chunk_length
        if chunk_type == b"JSON":
            document = json.loads(chunk.decode("utf-8").rstrip(" \t\r\n\0"))
        elif chunk_type.startswith(b"BIN"):
            binary = chunk
    if document is None or binary is None:
        raise ValueError("GLB is missing JSON or BIN chunk")
    return document, binary


def weighted_bones(document: dict, binary: bytes) -> Counter:
    skin = document["skins"][0]
    joint_names = [
        document["nodes"][node_index].get("name", f"joint_{i}")
        for i, node_index in enumerate(skin["joints"])
    ]
    if len(joint_names) != EXPECTED_JOINTS:
        raise ValueError(f"Expected {EXPECTED_JOINTS} joints, found {len(joint_names)}")

    counts: Counter = Counter()
    for mesh in document.get("meshes", []):
        for primitive in mesh.get("primitives", []):
            attributes = primitive.get("attributes", {})
            if "JOINTS_0" not in attributes or "WEIGHTS_0" not in attributes:
                continue
            joint_accessor = document["accessors"][attributes["JOINTS_0"]]
            weight_accessor = document["accessors"][attributes["WEIGHTS_0"]]
            if joint_accessor["componentType"] != 5121 or joint_accessor["type"] != "VEC4":
                raise ValueError("Unexpected JOINTS_0 accessor format")
            if weight_accessor["componentType"] != 5126 or weight_accessor["type"] != "VEC4":
                raise ValueError("Unexpected WEIGHTS_0 accessor format")
            joint_view = document["bufferViews"][joint_accessor["bufferView"]]
            weight_view = document["bufferViews"][weight_accessor["bufferView"]]
            joint_offset = joint_view.get("byteOffset", 0) + joint_accessor.get("byteOffset", 0)
            weight_offset = weight_view.get("byteOffset", 0) + weight_accessor.get("byteOffset", 0)
            vertex_count = joint_accessor["count"]
            if weight_accessor["count"] != vertex_count:
                raise ValueError("JOINTS_0 and WEIGHTS_0 vertex counts differ")
            joint_bytes = binary[joint_offset:joint_offset + vertex_count * 4]
            weight_bytes = binary[weight_offset:weight_offset + vertex_count * 16]
            if len(joint_bytes) != vertex_count * 4 or len(weight_bytes) != vertex_count * 16:
                raise ValueError("Skin-weight accessor points outside GLB binary data")
            for joints, weights in zip(
                struct.iter_unpack("<4B", joint_bytes),
                struct.iter_unpack("<4f", weight_bytes),
            ):
                for joint_index, weight in zip(joints, weights):
                    if weight > 1e-5:
                        if joint_index >= len(joint_names):
                            raise ValueError(f"Skin references invalid joint index {joint_index}")
                        counts[joint_names[joint_index]] += 1
    return counts


def main() -> int:
    archive_path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(
        "SYSTEM-WORLD-3D/assets/characters/Mayar_163Bone_Godot_Import_Package.zip"
    )
    if not archive_path.is_file():
        print(f"ERROR: Mayar package not found: {archive_path}", file=sys.stderr)
        return 2
    try:
        with zipfile.ZipFile(archive_path) as archive:
            data = archive.read(PACKAGE_MEMBER)
        document, binary = read_glb(data)
        counts = weighted_bones(document, binary)
    except Exception as error:
        print(f"ERROR: facial skin-weight validation failed: {error}", file=sys.stderr)
        return 2

    missing = sorted(name for name in REQUIRED_WEIGHTED_FACE_BONES if counts[name] == 0)
    if missing:
        print("ERROR: facial animation controls with no weighted vertices: " + ", ".join(missing))
        return 1

    print(
        "Mayar facial skin weights PASS: "
        f"{len(REQUIRED_WEIGHTED_FACE_BONES)} animated face controls influence vertices; "
        f"{len(counts)} of {EXPECTED_JOINTS} joints have weighted influence."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
