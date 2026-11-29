# Mayar and Adam cinematic character assets

The two named characters use reproducible Ara 3D Gen character profiles in this folder.

- `miyar.ara-character.json`: Mayar, Hunter Association leader.
- `adam.ara-character.json`: Adam, independent X-S-X Power Tower leader.

Run from the repository root:

```bash
ARA3D_VERSION=0.9.0 bash SYSTEM-WORLD/tools/generate_assistant_characters.sh
```

The generator requires Node.js 20+. It creates:
- `assets/characters/assistants/desktop/`: high-detail GLB models for PC/console.
- `assets/characters/assistants/mobile/`: medium-detail GLB models for Android.

Both exports include a full rig, facial expression blend shapes, blink controls, speech visemes, and the selected idle/walk/emote animation groups. The GLB validator checks skeletons, animation clips, face morph targets, and the 14 speech visemes before Godot imports them.

The old six general-purpose humanoid models remain unchanged and continue to serve ordinary NPCs. Only Mayar and Adam profiles request these dedicated assets. If the generated assets are absent, the character loader safely falls back to the existing rigged humanoid model.

Ara 3D Gen's code is MIT-licensed; its MakeHuman character data is CC0 and its retargeted motion clips come from the CMU Graphics Lab Motion Capture Database. Review the upstream notices before redistributing any source data separately; the generated character exports are permitted for commercial and non-commercial use under the upstream terms.
