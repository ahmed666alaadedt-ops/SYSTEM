# SYSTEM WORLD — Character Visual Fidelity Standard

Status: **APPROVED ART-DIRECTION REQUIREMENT — IMPLEMENTATION AND VISUAL ACCEPTANCE ARE SEPARATE**

## 1. Primary visual benchmark

Use the character presentation and realism level of **Where Winds Meet** as the primary visual-quality benchmark for SYSTEM WORLD's original human characters. This is a fidelity target for realism, finish, anatomy, materials, grooming, and animation—not permission to copy its characters, likenesses, costumes, proprietary assets, or distinctive designs.

The target is believable, detailed, cinematic human characters. Cartoon, anime, toy-like, low-poly placeholder, and primitive assembled figures are not acceptable as final character assets.

## 2. Human appearance and anatomy

- Build anatomically credible human proportions, silhouettes, joints, hands, feet, necks, shoulders, and facial structure.
- Faces need coherent skull and jaw forms, natural eye placement, eyelids, lips, ears, nose structure, and facial asymmetry.
- Skin must have layered physically based response: controlled roughness variation, subtle color variation, believable highlights, and appropriate detail at close camera distances.
- Expressions must read naturally in dialogue and gameplay; avoid frozen or exaggerated default expressions.
- Body shape must remain believable across age, height, weight, and body-type variations.

## 3. Six foundational body families

Maintain six editable base body families:
- Male: slim, athletic/muscular, and broad/heavy.
- Female: athletic, medium, and full.

Age, height, weight, facial identity, hair, and other appearance options are independent character parameters, not hard-coded into one body mesh. Share rigs, skeleton conventions, clothing patterns, and animation systems where technically appropriate without flattening the visible differences between body families.

**Age boundary:** all six foundational body families represent adults only. Do not include child or elderly bodies among these six. Child and elderly character models are permitted only in the separate general-NPC population system; they must not be counted as part of the six foundational families.

## 4. Hair, clothing, and equipment

- Hair must have a believable hairline, layered volume, strand or groom detail appropriate to camera distance, and natural motion.
- Clothing must show material identity, construction, seams, folds, layered fabric, and convincing fit during animation.
- Armor and hard-surface equipment must be separate, rig-aware components with believable thickness and attachment.
- Use physically based materials for skin, hair, fabric, leather, metals, glass, and emissive elements. Avoid a uniform plastic/gloss finish.
- Wardrobes should remain varied and contemporary/fantasy as appropriate to each world. Do not add the specifically excluded traditional Arab garments (agal, shemagh, dishdasha, or similar traditional outfits).

## 5. Motion and character performance

- Characters require natural idle breathing, blinking, eye focus, facial expression, walking, running, turning, sitting, interaction, and combat animation.
- Skin deformation must be checked at shoulders, elbows, wrists, hips, knees, neck, and face.
- Hair, cloth, coat panels, straps, and accessories must not visibly clip or float during representative motion.
- Retargeting is accepted only after pose and motion checks, not merely because an animation imports.

## 6. Cinematic rendering and Android scalability

- Use coherent cinematic lighting, readable facial exposure, contact shadows, and material response.
- Preserve close-up detail for hero characters while using tested LODs, texture budgets, and scalable rendering settings for Android.
- Provide representative front, side, three-quarter, back, face close-up, and in-motion inspection views for visual review.
- A neutral inspection render is diagnostic evidence only; it is not a final cinematic presentation or proof of production readiness.

## 7. Character-specific application

- **Mayar:** use the owner-approved original `ميار_base_female.glb` as the protected source when it is available. Never overwrite it. Work on a separate copy, inspect its original rig and weights, and preserve the approved identity while developing face, skin, hair, clothing, and animation.
- **Adam:** follow the owner-approved Adam visual identity documented in `ADAM_APPROVED_VISUAL_REFERENCE.md`, rebuilt as an original 3D character to this standard.
- **All other characters and NPCs:** follow the same realism direction, with detail budgets scaled by narrative importance and camera distance. The six body families remain the foundation.

## 8. Acceptance gates — never conflate them

1. **Source integrity:** original files preserved; working copies are separate.
2. **Structural validation:** mesh, topology indicators, materials, rig, weights, and animation data inspected.
3. **Deformation validation:** representative poses and motion checked for skinning, clipping, and attachment problems.
4. **Visual review:** face, full body, materials, hair, clothing, and multiple angles reviewed from actual renders or in-engine captures.
5. **Performance validation:** target Android device/profile tested for frame time, memory, texture use, and LOD transitions.
6. **Final approval:** only after the required visual and technical gates pass.

A successful import, bone count, automated audit, or neutral preview alone must never be described as cinematic completion.