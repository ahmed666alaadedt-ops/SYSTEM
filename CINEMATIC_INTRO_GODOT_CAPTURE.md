# SYSTEM — Godot Cinematic Capture Pass

This is a first real-time camera pass, not an approved final trailer. It reuses the existing WorldManager and its four world managers. It does not replace the current Android intro MP4.

## Scene and source
- Scene: SYSTEM-WORLD/scenes/system_cinematic_intro.tscn
- Director: SYSTEM-WORLD/scripts/system_cinematic_intro_director.gd
- World source: existing SYSTEM-WORLD/scripts/world_manager.gd

## Timeline
- SYSTEM title: about 4 seconds
- Modern world: 10.8 seconds
- Historical world: 10.8 seconds
- Fantasy world: 10.8 seconds
- Greed Island: 9.2 seconds
- SYSTEM end title: about 4 seconds
- Fade transitions add a small amount of time. Measure the exported duration; do not assume it.

## Capture procedure
1. Import the canonical SYSTEM-WORLD/project.godot in Godot 4.3 and resolve any import errors.
2. Run the standalone scene using Godot Movie Maker mode at a fixed 30 FPS. Example command (adjust executable and output path):

```sh
godot --path SYSTEM-WORLD res://scenes/system_cinematic_intro.tscn --write-movie /tmp/system_intro_pass.avi --fixed-fps 30
```

3. Confirm the AVI exists and inspect the entire moving sequence. This pass uses the real procedural worlds; it is not a slideshow.
4. Transcode to Android MP4 only after reviewing the capture. Example:

```sh
ffmpeg -i /tmp/system_intro_pass.avi -c:v libx264 -pix_fmt yuv420p -r 30 -c:a aac -movflags +faststart system_intro_review.mp4
```

5. Measure duration, resolution, frame rate, audio streams, file size, and playback. This first pass has no finished soundtrack and is not final.
6. Review camera framing for all four worlds. Adjust only this standalone director until each scene frames the intended landmarks.
7. Keep app/src/main/res/raw/system_intro.mp4 unchanged until the replacement has passed visual, audio, and Android-device checks.

## Known limits
- The current procedural environments contain placeholder-level geometry in places. This pass does not upgrade their models, add a fully animated dragon or combat choreography, or supply original music.
- The title treatment is temporary typography; the approved SYSTEM logo artwork still needs to be integrated.
- This source has not yet been executed in Godot or rendered in this environment. CI and a local Godot 4.3 render are required before claiming it works.
