# SYSTEM WORLD — Character Asset Completion Gate

This is the acceptance contract for the final human character assets. It is deliberately stricter than a successful GLB import: a primitive stand-in, material recolor, or shared adult mesh with a scale change is not a finished character.

## Immutable source masters

- Adam: preserve the approved original male GLB and its 163-joint skeleton.
- Mayar: preserve the approved original female GLB and its 163-joint skeleton.
- Never overwrite either source. Derived assets must be generated as separate files and retain the source provenance.
- Every accepted derived character GLB must independently contain exactly 163 joints, with matching joint names, hierarchy, rest pose, and valid skin bindings. A shared rig label is not evidence.
- The historical 45-bone humanoid assets and generator are forbidden for runtime selection and acceptance.

## Required body bases

Create and validate these six separately sculpted adult body bases:

1. Slim male.
2. Muscular male.
3. Large / stocky male.
4. Athletic female.
5. Medium female.
6. Curvy female.

Age is an independent dimension, not a replacement for body type. Child and senior meshes need their own age-appropriate anatomy and must also independently pass the exact 163-joint contract. Do not label a uniformly scaled adult mesh as a child or senior model.

## Required visual asset layers

Every production character must have real authored mesh geometry and PBR materials for:

- Face: distinct head silhouette, jaw, cheeks, nose, ears, lips, eyelids, and eye sockets; separate sclera, iris, pupil, and catchlights.
- Hair: authored hairstyle mesh with visible strand/clump breakup and a scalp hairline. Hair must not be represented by a single cap, capsule, or sphere.
- Facial hair: separate beard and moustache geometry for supported male variants; clean-shaven remains a valid option.
- Clothing: separate, skinned garment meshes for upper body, lower body, sleeves, footwear, and required accessories. A palette/material tint on the base body is not an outfit.
- Armor and equipment: distinct fitted geometry, attachment points, and safe deformation during the required animation set.
- Materials: authored base-colour, normal, roughness, and metallic maps where appropriate. Runtime tinting must preserve these maps.

## Four world wardrobe families

Each gender master and applicable NPC role needs actual garment assets for:

- Modern: premium contemporary/futuristic clothing.
- Historical: historically inspired layered garments and accessories.
- Mythic: fantasy armor, robes, cloaks, and magical details.
- Greed Island: its own recognizable island wardrobe identity.

Role variants (civilian, hunter, guard, royal, business, hotel, shopping, technology, and Power Tower staff) must use real garment pieces or approved combinations, not just recolour the same jacket.

## Motion and deformation acceptance

- Required clips: idle/breathing, walk, run, jump, talk/gesture, combat idle, light/heavy attacks, defend/block, dodge, hit reaction, and recovery.
- Validate skin weights, foot contacts, hand/prop contacts, garment clipping, hair clipping, and transitions at normal and slowed playback.
- Facial controls must be checked on the rendered face. Bone names alone do not prove visible expressions or lip sync.
- Player and NPC appearance must use the same compatible base/wardrobe system; civilian and child safety rules remain enforced.

## Mobile acceptance

- Produce a documented triangle, texture-memory, material-count, and draw-call budget for each accepted model and outfit combination.
- Verify imported GLBs in Godot 4.3, launch the real world scene, and test Android rendering/performance on HONOR 50.
- CI import/parse success is not visual approval. APK creation is not device verification.

## Honest status labels

Use only these states for each deliverable:

- `missing`: no corresponding authored asset exists.
- `in_progress`: an asset exists but one or more acceptance checks are incomplete.
- `structural_pass`: file, rig, skin, and resource checks passed; visual/device review remains.
- `visually_verified`: reviewed in the running Godot scene.
- `device_verified`: reviewed in the Android build on HONOR 50.

A material palette, procedural primitive hairstyle, or placeholder mesh must never be reported as completed hair, clothing, face detail, or armor.
