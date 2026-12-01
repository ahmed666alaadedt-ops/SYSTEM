# SYSTEM WORLD — Text-to-3D Hero Character Generation Briefs

These briefs are for generating editable 3D human assets, not illustrations or videos. Target output: GLB/glTF with a full-body skinned human mesh, armature, PBR materials, separate hair/clothing meshes where practical, and a neutral A-pose. Do not accept a single textured statue, image plane, turntable video, or unrigged sculpture as the finished character.

## Shared quality and technical requirements

- Original, photorealistic human character for a premium third-person action RPG; realistic human anatomy and proportions, natural face asymmetry, believable skin microdetail, physically based eyes, realistic ears, hands and feet.
- High-quality production topology, clean UVs, non-overlapping material assignments, deformation-friendly edge flow at shoulders, elbows, wrists, hips, knees, neck and jaw.
- Full-body humanoid skeleton with fingers and facial controls or blendshapes; skin weights suitable for animation; neutral A-pose; feet on ground; centered origin; consistent scale and forward axis.
- Separate, properly layered hair groom/mesh and clothing/armor pieces. No fused helmet-like hair, no toy-like armor, no mechanical body parts.
- Provide a high-resolution hero mesh plus optimized Android LODs. Preserve enough geometry around face, hands and silhouette. 4K hero textures where supported, efficient 2K/1K mobile texture sets, packed ORM maps, normal maps, base color and roughness.
- Deliver GLB 2.0 plus source project if offered, preview renders from front, side, three-quarter, back and face close-up, and a license/usage statement.
- No copyrighted characters, no imitation of a named game's specific character or costume. *Where Winds Meet* is only a visual quality benchmark, not a design source.
- No cartoon, anime, chibi, doll, mannequin, robot, low-poly, primitive-built or stylized appearance. No traditional Arab garments such as agal, shemagh or dishdasha.

## MAYAR — generation prompt

Create an original photorealistic adult female hero character named MAYAR for SYSTEM WORLD. She should read as a believable living human woman, with elegant but natural proportions, realistic facial anatomy, subtle asymmetry, expressive eyes, detailed eyelids and lips, natural skin pores and soft subsurface scattering. Her hair must be individually shaped and naturally groomed, with believable hairline and flyaways. Her outfit is an original premium contemporary-fantasy field uniform: tailored dark navy/black technical coat, fitted functional layers, restrained cyan SYSTEM accents and subtle metal details; tasteful, practical, non-revealing, with realistic stitching, seams, layered fabric, leather and metal response. The silhouette must remain human and agile, not robotic or over-armored. Full-body neutral A-pose, hands open and anatomically correct, fingers separated, feet visible. Create a detailed face suitable for close-up dialogue shots. The character must be a complete rigged 3D asset, not a 2D image or video.

## ADAM — generation prompt

Create an original photorealistic adult male hero character named ADAM for SYSTEM WORLD. Match the approved identity brief: young adult man, naturally tousled black hair, neat dark beard, realistic masculine facial anatomy, expressive natural eyes, believable skin pores and subtle asymmetry. Outfit: original black/navy contemporary-fantasy combat coat with practical layered armor panels, restrained gold hardware and a small cyan SYSTEM insignia. Keep the anatomy fully human and mobile; armor must be wearable equipment over clothing, not fused mechanical anatomy. Premium fabric, leather and brushed metal PBR materials, detailed stitching and believable folds. Full-body neutral A-pose, anatomically correct hands with separated fingers, visible feet, detailed face suitable for close-up. Create a complete rigged 3D asset, not a 2D image or video.

## Validation checklist — do not mark complete until all pass

1. A real editable mesh is delivered in GLB/glTF, not only a render/video.
2. Skeleton, skin weights, finger rig and facial controls are present and inspectable.
3. Inspect silhouette and anatomy from front/side/back/three-quarter views.
4. Inspect face, hairline, eyes, ears, hands, feet, seams and material response at close range.
5. Test deformation: shoulder raise, elbow bend, wrist twist, hip flexion, knee bend, neck turn, jaw open, blink and gaze.
6. Import into Godot 4.3 and verify scale, forward axis, skeleton, materials and animation playback.
7. Generate LODs and profile on Android; record triangle count, texture memory, draw calls and frame time.
8. Keep generated source and approved output as separate files; never overwrite any existing Mayar base mesh or previous candidates.
9. Record the generator, model/version, date, asset license and generation settings.

**Important:** AI-generated text-to-3D results may be rough, unrigged or structurally unsuitable. They are candidates only until independently validated. A generated result is not automatically cinematic-quality or approved.
