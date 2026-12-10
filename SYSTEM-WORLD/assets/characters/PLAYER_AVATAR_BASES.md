# SYSTEM WORLD Player Avatar and NPC Base Architecture

Status: approved design direction; implementation is incremental.

## Core decision

Adam is the shared master male character base for playable male avatars and male NPCs. Mayar is the shared master female character base for playable female avatars and female NPCs. These are reusable game character bases, not fixed NPC-only characters.

## Player character selection

- At character creation, the player chooses a male or female base and selects the appearance they prefer from the customization options supported by the game.
- The selected appearance becomes that player's playable character and is saved to their player profile.
- Appearance customization is based on supported model variants, material parameters, body/face presets, hair, facial hair where applicable, and clothing. It must not be implemented by simply projecting a photograph onto the mesh.
- A photo-based likeness/reconstruction feature is not required for this gameplay design and is not part of the current implementation scope.

## NPC variety

- Male NPCs derive from the Adam master base; female NPCs derive from the Mayar master base.
- NPCs receive varied appearance selections so the population does not look like repeated copies: face/body presets, age presentation, hair, facial hair where applicable, skin/material choices, and outfits.
- NPC appearance variation must use the same approved base rigs and customization pipeline as player avatars, rather than introducing a disconnected humanoid system.

## Rig and quality requirements

- The approved master character rig target is exactly 163 bones.
- Derived variants must preserve compatible skeleton hierarchy, bone names, skin weights, and animation retargeting expectations.
- The visual target is realistic and cinematic human characters; low-poly/cartoon replacements are not acceptable as final assets.
- Keep original source GLBs and historical assets recoverable. Do not overwrite the original Adam or Mayar source files.

## Current implementation facts (2026-12-10)

- Adam's original GLB is integrated as `assets/characters/adam_base_male.glb` and its 163-joint structure was validated on the preceding CI-tested commit.
- The Adam runtime pose controller is a procedural scaffold for idle, walk, run, attack, defend, jump, and talk; it is not a polished motion-capture animation set.
- The latest generator deprecation guard commit still requires its own CI validation.
- Final realistic face detail, hair/beard, clothing/gear, player-facing appearance selection UI, persistence of appearance choices, complete derived NPC variant set, Mayar integration, visual review, and Android device acceptance are not complete.
- Do not report the avatar creation flow or full NPC appearance system as complete until implemented and tested.

## Implementation order

1. Finish and validate Adam as the male master base for gameplay.
2. Build the male player appearance selection and save/load path on the existing character/profile architecture.
3. Derive varied male NPC appearances from Adam using the same supported options.
4. Integrate Mayar as the corresponding female master base, then apply the same player/NPC architecture.
5. Validate the complete flow in Godot and on the target Android device.

This document records the intended architecture; it does not claim that unfinished runtime features have already been implemented.
