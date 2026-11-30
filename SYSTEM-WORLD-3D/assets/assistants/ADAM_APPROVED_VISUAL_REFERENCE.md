# Adam — approved visual identity

Status: **APPROVED AS THE VISUAL DESIGN REFERENCE — 3D MODEL NOT YET BUILT OR VERIFIED**

## Reference appearance

The owner-approved image in the conversation defines Adam's intended appearance:

- Young adult male, realistic human proportions and anatomy.
- Thick, naturally tousled black hair with layered volume.
- Short, neatly shaped dark beard and moustache.
- Defined but believable facial structure; realistic eyes, skin, and facial proportions.
- Black high-tech combat outfit with layered protective plates.
- Dark navy/black long coat or split cape panels, with restrained gold edging and hardware.
- Gold shoulder armor, forearm guards, knee and shin protection.
- Controlled cyan-blue illuminated accents on chest, arms, belt, and lower-leg armor.
- A cyan SYSTEM insignia and the word SYSTEM centered on the chest.
- Full-body, upright neutral presentation pose.

## Modeling and material direction

The image is a design reference, not a 3D source mesh. Rebuild the character as an original production-ready model; do not use a flat image plane or AI image as a substitute for geometry.

- Preserve realistic human anatomy under the armor. The armor must follow the body and deform correctly.
- Use separate, well-topologized components for hair, face, undersuit, coat panels, armor plates, straps, gloves, boots, and insignia.
- Use physically based materials: varied roughness for leather, coated fabric, brushed metal, and emissive cyan elements. Avoid uniform glossy plastic.
- Keep emissive elements narrow and controlled; the face must remain naturally lit and readable.
- Rig body, hands, fingers, face, coat panels, and armor attachments for animation. Avoid rigid armor clipping during motion.
- Build LODs and texture budgets for Android; retain a high-quality source for close inspection and future PC/console targets.

## Identity and role

Adam remains the SYSTEM WORLD Power Tower leader and presents Power Tower rewards. The image defines his visual identity only; it does not change his lore or role.

## Acceptance checks

Do not mark Adam complete until:
1. The actual GLB is present at `SYSTEM-WORLD-3D/assets/assistants/SYSTEM_Adam.glb`.
2. Godot 4.3 imports it and the scene instantiates without missing resources.
3. Face close-up, full-body, armor materials, hands, and boots pass visual review.
4. Rig deformation and required animation clips are tested.
5. Android performance is measured.

The uploaded reference image itself could not be copied into the persistent Library in this session because the Library storage limit was reached. This document records the approved design specification; it is not a replacement for the original image file.
