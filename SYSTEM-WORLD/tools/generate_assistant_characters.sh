#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PROJECT_DIR="$ROOT_DIR/SYSTEM-WORLD"
PROFILE_DIR="$PROJECT_DIR/characters/assistant_profiles"
OUTPUT_DIR="$PROJECT_DIR/assets/characters/assistants"
TEMP_DIR="$PROJECT_DIR/.assistant-character-build"
ARA3D_VERSION="${ARA3D_VERSION:-0.9.0}"
ARA3D_CACHE="${ARA3D_CACHE:-$PROJECT_DIR/.ara3d-cache}"
export ARA3D_CACHE

mkdir -p "$OUTPUT_DIR/desktop" "$OUTPUT_DIR/mobile" "$TEMP_DIR"
command -v node >/dev/null || { echo "Node.js 20+ is required for Ara 3D Gen." >&2; exit 1; }
node -e 'if (Number(process.versions.node.split(".")[0]) < 20) process.exit(1)' || {
  echo "Ara 3D Gen requires Node.js 20 or newer." >&2
  exit 1
}

build_character() {
  local profile="$1"
  local output_name="$2"
  local character_temp="$TEMP_DIR/$output_name"
  local desktop_file
  local mobile_file
  mkdir -p "$character_temp/high" "$character_temp/medium"

  npx --yes "ara3d@$ARA3D_VERSION" export \
    --params "$profile" --formats glb --detail high \
    --animations idle,walk,emotes --out "$character_temp/high"

  npx --yes "ara3d@$ARA3D_VERSION" export \
    --params "$profile" --formats glb --detail medium \
    --animations idle,walk,emotes --out "$character_temp/medium"

  desktop_file="$(find "$character_temp/high" -maxdepth 2 -type f -iname '*.glb' -print -quit)"
  mobile_file="$(find "$character_temp/medium" -maxdepth 2 -type f -iname '*.glb' -print -quit)"
  test -n "$desktop_file" && test -s "$desktop_file"
  test -n "$mobile_file" && test -s "$mobile_file"

  cp "$desktop_file" "$OUTPUT_DIR/desktop/$output_name"
  cp "$mobile_file" "$OUTPUT_DIR/mobile/${output_name/_Cinematic/_Mobile}"
}

build_character "$PROFILE_DIR/miyar.ara-character.json" "SYSTEM_Miyar_Cinematic.glb"
build_character "$PROFILE_DIR/adam.ara-character.json" "SYSTEM_Adam_Cinematic.glb"

python3 "$PROJECT_DIR/tools/validate_assistant_glb.py" \
  "$OUTPUT_DIR/desktop/SYSTEM_Miyar_Cinematic.glb" \
  "$OUTPUT_DIR/mobile/SYSTEM_Miyar_Mobile.glb" \
  "$OUTPUT_DIR/desktop/SYSTEM_Adam_Cinematic.glb" \
  "$OUTPUT_DIR/mobile/SYSTEM_Adam_Mobile.glb"

echo "SYSTEM assistant character assets generated and validated:"
ls -lh "$OUTPUT_DIR/desktop" "$OUTPUT_DIR/mobile"
