# SYSTEM WORLD — Character Customization Profile

**Status:** Runtime profile fields implemented in the canonical NPC loader; Godot import and device validation pending.

This document records the profile fields currently read by `SYSTEM-WORLD/scripts/npc_character_model.gd`. It does not claim that every planned visual control is already available in the player-facing character creator.

## Supported profile fields

| Field | Accepted values / behavior |
|---|---|
| `name` | Display name used to name the character node |
| `gender` or `appearance` | Male/female text values; Arabic and English aliases |
| `age` | Numeric age; under 18 selects child, 60+ selects elder |
| `age_group` | `child`, `adult`, or `elder` (Arabic aliases supported) |
| `body_type` or `body` | Average, slim, heavy, athletic, muscular; changes model width/depth scale |
| `height_type` | Short, average, tall; changes model height scale |
| `skin_tone` | Fair, olive, tan, dark (Arabic aliases supported) |
| `hair_color` | Black, brown, blonde, white, silver/gray, red, yellow/gold, blue/navy/cyan, purple, pink, green, orange/ginger and magenta (English and Arabic aliases supported) |
| `hair_style` | Short, medium, long/very long, curly/afro, braided/dreadlocks, ponytail, twin tails, bun/topknot, bob, pixie, layered, spiky, side-swept, undercut; styles are not gender-locked, including long hair for men |\n| `eye_color` | Brown, green, gray, hazel, blue (Arabic aliases supported) |
| `face` | Balanced/default, sharp, soft, broad, long, round; adjusts head-bone scale |
| `job` or `occupation` | Selects civilian, hunter, guard, or royal outfit palette |

## Example profile

```gdscript
var character_profile := {
    "name": "SYSTEM Resident 001",
    "gender": "female",
    "age": 28,
    "age_group": "adult",
    "body_type": "athletic",
    "height_type": "average",
    "skin_tone": "olive",
    "hair_color": "blue",\n    "hair_style": "long",
    "eye_color": "hazel",
    "face": "soft",
    "job": "hunter"
}
```

## Asset selection

The loader selects one of six generated GLB base models:
- Adult male / female.
- Elder male / female.
- Child male / female.

If the selected GLB is missing or cannot be loaded, the existing procedural Godot fallback remains active. The generated GLB workflow copies validated base models into both the canonical `SYSTEM-WORLD` project and the preserved `SYSTEM-WORLD-3D` prototype.

## Planned, not yet implemented

- Full independent morph controls for jaw, cheekbones, nose, lips, ears, and eye spacing.
- Runtime hairstyle library and hair physics.
- Facial blendshapes for expressions, blinking, and speech synchronization.
- World-specific historical, mythic, and Greed Island clothing meshes (the current role palettes are not a substitute).
- Player-facing customization UI wired to save/load and cloud profile data.
- Visual QA and performance testing on target Android devices.

## User reference-photo selection (2026-12-10)

The canonical in-world player creator now offers a local image picker for PNG, JPEG and WebP reference photos (maximum 8 MB). It copies the selected image into the game's private `user://` storage, previews it in the creator, and stores the local path/status in the player appearance profile. The image is not uploaded to a server by this feature.

**Important boundary:** this is a private reference-photo import and preview only. It does not yet reconstruct the face, generate a full-body mesh, or create a rigged GLB. A photo-to-avatar production stage must generate/fit the likeness, retarget or create the humanoid rig, validate exactly 163 bones, and pass Godot/Android visual tests before the result can replace the player's live model. Current image-to-3D candidates return meshes, but their published contracts do not guarantee a humanoid rig or an exact 163-bone skeleton.

## Adam and adult male NPC base (2026-12-10)

The uploaded Adam source is a GLB 2.0 male base mesh. Its inspected glTF structure contains one skin with exactly 163 joints, two mesh objects (base and high-poly), one material, zero embedded animation clips, and zero morph targets. It is a body base, not a finished dressed character: it does not include separate authored hair or clothing meshes. The original file is preserved separately; the runtime target name is `SYSTEM-WORLD/assets/characters/adam_base_163bones.glb`. A dedicated structural validator is available at `res://tools/validate_adam_163_bone_asset.gd` and must be run after the GLB is installed.

The Adam Power Tower ceremony uses this explicit model path and the `power_staff` outfit profile. It is event-gated to verified milestone-floor completion and does not attach Adam to the player.

Adult male Baghdad residents are routed to the same 163-joint male base only when that exact GLB exists in the canonical assets directory. Their stored/generated resident profiles still determine gender, age, body build, height, skin tone, face shape, hair, eyes, and role outfit. An explicit per-resident `model_path` is never overwritten. The NPC loader rejects a loaded model if its skeleton does not match a profile's exact `required_bone_count`; it does not silently accept a different rig.

Because the Adam GLB has no embedded animations, the shared loader now supplies a limited procedural breathing/idle and walk-cycle motion for imported rigs without an AnimationPlayer. This is a bridge, not a substitute for authored high-quality locomotion, combat, facial blendshapes, or motion-captured animation. The male base includes jaw and eye bones; the current source does not establish dedicated `brow.L`/`brow.R` bones on this asset, so complete brow expression control is not claimed.
**Still required for Adam’s final visual finish:** separately authored realistic hair and outfit geometry fitted to the 163-bone skeleton; high-quality face detailing and expression controls; authored idle, walk, run, gesture, and presentation animations; and visual review on Android. The current runtime profile sets his identity and role palette, but the uploaded base alone does not supply those missing art assets.

**Asset transfer still pending:** the original GLB is verified in the conversation workspace, but has not yet been added to the GitHub repository. Until it is committed at the target path, neither Adam's 3D ceremony nor the 163-joint adult-male NPC route can load that source asset in the game.

## Validation boundary

A successful source commit or GLB structural validation does not prove Godot import, animation playback, facial quality, or Android performance. Those checks must be run in the actual project environment.


## Skeletal facial controls added (2026-11-19)

The Blender generator now adds independent facial control bones:
- `jaw` for basic mouth/jaw articulation.
- `eye.L` and `eye.R` for independent eye control.
- `brow.L` and `brow.R` for eyebrow pose control.

Face geometry is assigned to these bones in semantic groups: left/right eye assemblies, left/right brows, and jaw-driven mouth parts. The canonical Godot NPC loader exposes `set_facial_expression(expression)` with basic presets: happy, angry, sad, surprised, talking, and blink (Arabic aliases are accepted for the presets).

**Limit:** These are skeletal pose presets, not facial blendshapes or a phoneme/lip-sync system. The current blink preset is an immediate pose and needs an animation/timing driver for natural periodic blinking. The current talking preset is a static jaw pose and needs audio/phoneme synchronization for speech.


## Generated model diversity update (2026-11-19)

The Blender generator now assigns deterministic hairstyle silhouettes from three style families per gender: layered/tied-back, flowing/fringe, and braid-like styles for female bases; textured crop, side-swept fringe, and tied-back side locks for male bases. It also varies eye spacing or nose-tip width in selected base identities. Elder bases receive subtle low-poly crow's-foot, under-eye, smile-fold, and forehead age-detail geometry.

The six base GLBs have been generated and passed the workflow's structural validation. This confirms file generation and structure, not final visual quality. Face variety is still a limited base-identity set, not a full morph-target sculpt system; hairstyle swapping in the live player creator is not yet wired.


The generated armature also stores `system_hair_style_index`, `system_face_variant_index`, and `system_age_detail_level` custom properties. These metadata tags identify the base variant for future runtime selection; they do not yet provide a live hairstyle picker in the player UI.


## Child character safety rule (2026-11-19)

Child profiles are normalized to the civilian occupation before either the imported GLB path or procedural fallback is configured. A child cannot be assigned guard, soldier, police, hunter, guild-fighter, or royal combat roles through profile data. If any caller requests an attack/combat/fight/battle activity for a child, the character controller safely resolves the request to idle. Adult combat activity remains unchanged.

Automated headless validation entry point:
`godot --headless --path SYSTEM-WORLD --script res://tools/validate_child_character_safety.gd`

This test verifies both sides of the rule: child combat is blocked and adult combat remains available. The test source is committed; execution in the Godot runtime must still be confirmed.


## Facial micro-animation generation update (2026-11-19)

The Blender source generator now creates two additional named clips for every adult, elder, and child base model:

- `Facial_Blink`: a short eyelid/eye-bone close-and-open cycle with a looping curve.
- `Facial_Talking`: subtle repeated jaw motion intended as a base for later speech animation.

The character showcase QA now requires both clips in addition to idle, walk, run, jump, and attack. These are generated animation assets, not yet a complete runtime facial animation controller: selecting them through the same AnimationPlayer can conflict with locomotion, so concurrent facial/body blending still needs an AnimationTree or a dedicated animation-layer solution. Audio phoneme synchronization is also still pending.


## Runtime expression and gaze controls (2026-11-19)

The canonical Godot NPC loader now supports additional `fear`, `confused`, and `determined` expression presets in addition to happy, angry, sad, surprised, talking, and blink. It also exposes `set_eye_direction(Vector2)`, clamped to a small natural gaze range for dialogue and attention systems. Character status reports whether all six expected head/jaw/eye/brow control bones are present. The character showcase QA invokes the expression and gaze APIs and rejects imported rigs missing any required facial control bone.

The generated blink/talking clips are still assets awaiting a blended runtime animation layer; the current expression API uses direct skeletal poses.


## Player Creator Integration (2026-11-19)

The 3D preview project's player creator now exposes the expanded Arabic hairstyle and hair-color choices in a scrollable profile window. All listed hair styles are available to male and female player avatars, including very long hair for men. The profile is saved locally on the device through Godot's `user://system_player_profile.cfg` and is reloaded when the creator opens in a new session. Confirming the profile immediately rebuilds the live 3D player avatar using the shared rigged character loader, so imported GLB characters and the procedural fallback use the same appearance system.

The command-center player avatar is created from the saved profile and updated whenever the player confirms a new appearance. The current save is device-local; cloud account synchronization is not included in this change.


## Gender-specific hairstyle selection (2026-11-19)

The player creator now filters the hairstyle list by the selected character appearance. Male characters receive contemporary men's cuts (Fade variants, Taper Fade, Undercut, Buzz Cut, Crew Cut, Textured/French Crop, Quiff, Pompadour, Slick Back, Side Part and Spiky) plus explicitly supported long men's styles (long/layered/wavy/curly hair, men's ponytail, man bun and braids). Female characters receive a separate list of short, medium, long, curly, braided and other feminine styling options. The long-hair options remain available to men; the selection is not restricted to short hair. The shared character loader maps the displayed modern cut names to its current procedural hairstyle geometry. Detailed salon-grade meshes for every named barber cut remain future art work.


## Runtime barber-cut geometry update

The 3D preview procedural fallback now exposes runtime hair-color and hairstyle controls, recolors its existing hair cap, and adds attached mesh strands for modern men's cuts. Fade variants, Undercut, Buzz/Crew/French Crop, Quiff/Pompadour/Textured Crop, Slick Back/Side Part and long men's options are mapped to runtime silhouettes. The imported-character loader now gives Fade, Quiff and Slick Back their own procedural hair groups rather than collapsing every modern cut into one generic style. These are stylized procedural meshes; salon-grade strand grooming and dedicated authored hair assets remain future work.


## Minor NPC Life and Protection Rules (2026-11-19)

- All residents under 18 are world NPCs only; they are not player-selectable avatars.
- Minors never receive player missions, guild assignments, administrative duties, police/guard/monitor roles, or employment. Their society occupation is normalized to student (age 6–17) or child resident (under 6), including when loading older saves.
- They remain active residents with family, school, play, social, rest, and ordinary community-life behaviors. The society manager rejects assigning the formal work activity to anyone under 18.
- Minors cannot initiate attacks or enter offensive combat animations. If the threat/combat system reports that a minor has been attacked, it may call `respond_to_attack()` to trigger a defensive-only state (brace, evade, protect, or call for help); this does not grant an attack action or combat role.
- Automated QA checks civilian appearance, blocked child attacks, defensive response, and unchanged adult combat behavior.
