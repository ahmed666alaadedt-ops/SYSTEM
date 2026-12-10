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
- The canonical player creation UI already supports gender, hairstyle, hair color, skin tone, eye color, face shape, body type, and height; appearance selections are saved locally and applied to the live player model.
- This PR adds beard/moustache choices and shared runtime facial-hair variants. Male NPCs receive deterministic facial-hair variation from their society identity.
- The latest player/NPC integration and facial-hair changes are awaiting CI validation.
- Final realistic face detailing, strand-groomed hair/beard, clothing/gear, the full derived NPC appearance range, Mayar integration, visual review, and Android device acceptance are not complete.
- No photo-to-3D capture feature is required for the current gameplay design.

## Implementation order

1. Finish and validate Adam as the male master base for gameplay.
2. Extend and validate the existing male player appearance selection on the current character/profile architecture.
3. Expand varied male NPC appearances from Adam using the same supported options.
4. Integrate Mayar as the corresponding female master base, then apply the same player/NPC architecture.
5. Validate the complete flow in Godot and on the target Android device.

This document records the intended architecture; it does not claim that unfinished runtime features have already been implemented.


## Verified visual-asset gap audit (2026-12-10)

This is an implementation boundary, not a completion claim:

- Adam's preserved GLB has one 163-joint skin, two mesh objects (`base` and `high-poly`), one material, and no embedded animation clips. Its node/mesh names contain the base body and rig; no authored hair, beard, or clothing mesh was found in the GLB JSON.
- The runtime character loader exposes hair-style, beard-style, eye-color, face-shape, and outfit palette selections. These controls do not create production hair or garment geometry. The loader reports `pending_real_hair_asset`, `pending_real_beard_asset`, and `pending_real_clothing_asset` when authored meshes are absent.
- Outfit selection currently recolors existing named garment meshes only. It is not a wardrobe library, armor system, or world-specific garment mesh set.
- The three male and three female body categories currently use runtime width/depth scaling on the master body. They are not six independently sculpted anatomical meshes. Child/elder variants are vertex-deformed derivatives and require artist review.
- Face/eye controls are skeletal/material controls; they do not establish final facial sculpt quality, blendshape coverage, or phoneme-synchronized speech.
- Do not promote any of these pending visual assets to complete until authored assets are integrated, skinned to the 163-bone master rig, checked for deformation, visually reviewed in Godot, and tested on the target Android device.
