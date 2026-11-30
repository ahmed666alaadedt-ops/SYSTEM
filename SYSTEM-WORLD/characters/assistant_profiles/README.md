# Mayar and Adam cinematic character assets

The two named characters use reproducible Ara 3D Gen procedural character profiles in this folder.

- `miyar.ara-character.json`: Mayar, Hunter Association leader.
- `adam.ara-character.json`: Adam, independent X-S-X Power Tower leader.

Run from the repository root:

```bash
ARA3D_VERSION=0.9.0 bash SYSTEM-WORLD/tools/generate_assistant_characters.sh
```

The generator requires Node.js 20+. It creates:
- `assets/characters/assistants/desktop/`: high-detail GLB models for PC/console.
- `assets/characters/assistants/mobile/`: medium-detail GLB models for Android.

Both exports request a full rig, facial expression blend shapes, blink controls, speech visemes, and idle/walk/emote animation groups. The GLB validator checks skeletons, animation clips, face morph targets, and the 14 speech visemes before Godot imports them.

**Identity limitation:** these profiles are procedural Ara 3D parameter presets. They do not currently consume or reconstruct the previously approved Mayar and Adam reference photographs. Do not describe the generated faces as photo-matched or visually approved until reference-conditioned assets have been produced and reviewed.

The named assistant loader now requires each character's dedicated GLB under `assets/characters/assistants/`. If the dedicated asset is missing or fails to load, it reports a missing required asset and refuses to substitute a generic NPC. Ordinary NPC fallback behavior remains separate.

The old general-purpose humanoid models remain unchanged for ordinary NPCs. Ara 3D Gen's code is MIT-licensed; its MakeHuman character data is CC0 and its retargeted motion clips come from the CMU Graphics Lab Motion Capture Database. Review upstream notices before redistributing source data separately.
