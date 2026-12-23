# SYSTEM WORLD — Character Visual Design Bible

**Purpose:** production specification for finishing Mayar, Adam, and the complete NPC population.
**Status:** design/acceptance specification committed; this file does not claim that missing meshes, textures, or animation clips have been produced.

## Non-negotiable character standard

- Preserve the original Mayar and Adam GLBs unchanged.
- Every accepted master or derived character has exactly one compatible Skeleton3D with exactly 163 bones. Keep joint names, hierarchy, rest pose, skin bindings, and deformation compatibility.
- Reject 45-bone legacy rigs and any model that fails the 163-bone gate.
- Realistic cinematic human appearance only. No cartoon, low-poly, capsule/sphere hair, painted-on clothing, or recolour-only outfit presented as finished.
- Build derived heads, body variants, hair, facial hair, clothing, armor, footwear, and accessories as separate authored assets, skinned/attached to the shared rig.
- Player and NPCs use the same character loader, rig contract, appearance profile, and wardrobe library.

## Hero characters

### Mayar — Hunter Guild leader and guide

**Identity and role**
- Female master character, exact 163-bone rig; female player/NPC base.
- Leader of the Hunter Guild. Explains hunter registration, ranks, contracts, missions, rewards, and guild services.
- Welcome-screen guide only; she does not follow the player around the world.

**Face and hair**
- Distinct realistic feminine face with individually modeled eyelids, eyes, iris/pupil, brows, nose, lips, ears, jaw and cheek forms.
- Natural skin PBR detail: pores, subtle roughness variation, realistic subsurface response; no flat face illustration.
- Signature long, layered dark hair with individually readable locks/strand clumps, natural hairline, secondary motion and facial-clearance.
- Multiple approved alternate hairstyles remain available through player customization.

**Wardrobe**
- Signature Hunter Guild commander outfit: fitted dark midnight-blue and charcoal tailored coat, reinforced leather panels, subtle silver edging, practical shoulder protection, fitted trousers, high-quality boots, gloves, utility belt, guild insignia and reward/contract accessories.
- Must be a real layered garment set with separate upper/lower/sleeve/boot/accessory meshes, cloth/leather PBR maps and safe deformation.
- Provide alternate civilian, modern, historical, mythic and Greed Island looks without changing her recognizable face or rig.

**Performance**
- Natural idle breathing, weight shifts, blinks, gaze, head turns, hand gestures, pointing, talking, explaining rewards, greeting and farewell.
- Facial expressions: neutral, friendly, confident, concerned, surprised, determined and speech/lip-sync poses.
- Preview in welcome UI is a 3D scene, not a 2D portrait and not a follower instance.

### Adam — Power Tower leader and guide

**Identity and role**
- Male master character, exact 163-bone rig; male player/NPC base.
- Leader of the 200-floor Power Tower / Global Hunter Center. Explains tower rules, F–SSS ranks, trials, progression and rewards.
- Welcome-screen guide only; he does not follow the player around the world.

**Face and hair**
- Distinct realistic masculine face with modeled jaw, cheekbones, nose, ears, lips, eyelids, brows and separate eye geometry.
- Natural skin PBR detail, subtle pores and realistic eye highlights.
- Signature well-groomed dark hairstyle with authored strand/clump breakup and natural hairline.
- Separate authored beard/moustache options: clean-shaven, stubble, short, full, goatee and moustache.

**Wardrobe**
- Signature Power Tower commander attire: premium black/graphite long coat, restrained deep-red X-S-X insignia, dark layered tactical-fantasy undercoat, fitted trousers, reinforced boots, gloves, refined metallic trim and rank/authority details.
- No modern firearms or weapons inside the Power Tower. Tower authority is shown through tailoring, insignia and controlled fantasy energy details, not weapon props.
- Provide civilian, modern, historical, mythic and Greed Island wardrobe variants as real garment meshes.

**Performance**
- Natural idle breathing, blinks, gaze, head turns, authoritative but calm gestures, talking, rank/reward explanation and welcome gestures.
- Facial expressions: neutral, confident, determined, serious, encouraging, surprised and speech/lip-sync poses.
- Preview in welcome UI is 3D and separate from the player actor.

## Six adult body families

Create six separately sculpted anatomical bases; do not treat width/depth scaling as final body modeling:

1. Slim male — lean proportions, natural shoulder/waist/limb definition.
2. Muscular male — developed shoulders, chest, arms and legs with believable anatomy.
3. Large/stocky male — broader torso, fuller waist and limbs with natural weight distribution.
4. Athletic female — athletic shoulders, core and legs with natural feminine anatomy.
5. Medium female — balanced everyday proportions and natural silhouette.
6. Curvy female — fuller hips/thighs/bust with believable weight and joint deformation.

Each derived mesh must retain the exact 163-bone skeleton contract and pass skin-weight/deformation checks. Height is independent of body family. Age is independent too: child, adult and senior anatomy must be separately authored and validated; do not label a scaled adult as a child or senior.

## NPC appearance and occupations

NPCs must be recognizably different people, not repeated copies. Stable deterministic profile variation selects face identity, body family, height, age, skin material, eye colour, hair style/colour, facial hair where applicable, and wardrobe combination.

### Role wardrobe sets
- Civilian/resident: layered everyday clothing, seasonal outerwear, practical shoes and bags.
- Hunter: fitted field coat, reinforced panels, utility belt, gloves, boots, guild badge and mission accessories.
- Guard/security: protective uniform, fitted vest/armor, boots, radio/utility accessories; no child can receive this role.
- Royal/noble: tailored formal layers, embroidered trim, cloak/cape where suitable, refined footwear and jewelry.
- Business/investment staff: premium suits, shirts, tailored trousers, formal shoes, restrained accessories.
- Shopping/commerce staff: polished retail uniforms, apron or name badge where role-appropriate, comfortable footwear.
- Hotel/hospitality staff: formal hospitality uniform, fitted jacket/vest, name badge, polished shoes.
- Restaurant staff: chef coat/apron or service uniform, safe footwear and role-specific accessories.
- Technology staff: modern technical jacket, smart utility vest, subtle wearable devices and practical footwear.
- Power Tower staff: graphite/black uniform with red/metallic rank accents; no modern weapons inside the tower.

### World wardrobe families
Each role has compatible real garment combinations for:
- Modern: premium contemporary/futuristic clothing.
- Historical: layered historically inspired garments, belts, wraps and accessories.
- Mythic: fantasy armor, robes, cloaks, fitted guards and magical detailing.
- Greed Island: distinct island-adventure clothing, travel layers, utility packs and environment-ready footwear.

A world palette or material tint alone does not satisfy this requirement. Wardrobe pieces must be authored geometry with PBR materials and validated skinning.

## Face, hair, and material production requirements

- Face geometry: separate, well-shaped head silhouette, jaw, cheeks, nose, ears, lips, eyelids and eye sockets.
- Eyes: separate sclera, iris, pupil, cornea/highlights and eyelid geometry; gaze and blink must visibly work.
- Hair: authored scalp/hairline and groomed strand/clump geometry; hairstyles must not be a cap, capsule, sphere or flat painted texture.
- Facial hair: separate groomed geometry, with style and colour variants for male characters.
- Skin: base-colour, normal and roughness maps with subtle realistic variation; use suitable subsurface response.
- Clothing/armor: separate skinned pieces for torso, sleeves, lower body, footwear and accessories; preserve cloth/leather/metal PBR maps.
- Reference-photo workflow: photo intake alone is not face reconstruction. A consent-aware workflow must derive an editable 3D head, preserve the selected 163-bone body rig, and require player approval before application.

## Animation and expression acceptance

Required authored clips and/or blended animation layers:
- idle with breathing and subtle weight shift;
- walk, run, jump and land;
- talk/gesture with facial animation;
- combat idle, light/heavy attack, defend/block, dodge, hit reaction and recovery;
- sit/stand and ordinary social interaction for NPCs;
- facial blink, gaze, expressions and phoneme/lip-sync capable speech.

Validate transitions, foot contact, hand/prop contact, hair and garment clipping, and face readability at normal and slowed playback. Do not treat a pose function or an unblended facial clip as finished animation.

## Performance and quality gates

For every master, body variant and outfit combination record triangle count, texture memory, material count and draw calls. Optimize without flattening the face or replacing realistic assets with primitive placeholders. Import and run in Godot 4.3, visually inspect the actual scene, then verify Android rendering and performance on HONOR 50.

## Honest current-state boundary

The currently inspected Adam source contains a 163-joint rig, two body meshes, one material and no embedded animation clips. The current loader has appearance fields and role palettes, but its outfit logic recolours named meshes; it is not a complete garment library. Authored hair, beard, face-detail and clothing meshes remain pending unless an asset is separately added and validated. The six adult body families, child/senior anatomy, world wardrobe sets, polished animation clips, visual Godot review and HONOR 50 acceptance must each be reported independently.

Use only these asset states: `missing`, `in_progress`, `structural_pass`, `visually_verified`, `device_verified`. Never mark a design description as a completed 3D asset.
