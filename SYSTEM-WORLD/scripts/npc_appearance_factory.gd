extends RefCounted
class_name SystemNPCAppearanceFactory

## Deterministic appearance profiles for persistent world residents.
## Explicit society-record appearance values always take precedence over defaults.

const MALE_BODY_TYPES := ["slim", "muscular", "stocky"]
const FEMALE_BODY_TYPES := ["athletic", "average", "curvy"]
const SKIN_TONES := ["fair", "olive", "tan", "dark"]
const HAIR_COLORS := ["black", "brown", "blonde", "gray", "red"]
const EYE_COLORS := ["brown", "green", "gray", "hazel", "blue"]
const FACE_SHAPES := ["balanced", "sharp", "soft", "wide", "long", "round", "heart"]
const MALE_HAIR_STYLES := ["short", "fade", "quiff", "slick_back", "curly", "braided", "dreadlocks"]
const FEMALE_HAIR_STYLES := ["long", "medium", "curly", "braided", "ponytail", "bun", "bob", "pixie", "twin_tails"]

static func build_profile(npc_id: String, npc: Dictionary, seed_index: int = 0) -> Dictionary:
	var profile := npc.duplicate(true)
	profile["name"] = str(npc.get("name", npc.get("display_name", npc_id)))
	profile["job"] = str(npc.get("occupation", npc.get("job", "")))
	profile["age"] = float(npc.get("age_years", npc.get("age", 30.0)))

	var seed_value := absi(npc_id.hash())
	var gender_value := str(profile.get("gender", profile.get("appearance", ""))).to_lower()
	if gender_value.is_empty():
		gender_value = "female" if posmod(seed_value, 2) == 1 else "male"
	var is_female := gender_value in ["female", "woman", "girl", "أنثى", "بنت", "امرأة"]
	profile["gender"] = gender_value

	var body_choices: Array = FEMALE_BODY_TYPES if is_female else MALE_BODY_TYPES
	var hair_choices: Array = FEMALE_HAIR_STYLES if is_female else MALE_HAIR_STYLES
	var defaults := {
		"skin_tone": SKIN_TONES[posmod(int(seed_value / 3), SKIN_TONES.size())],
		"hair_color": HAIR_COLORS[posmod(int(seed_value / 5), HAIR_COLORS.size())],
		"eye_color": EYE_COLORS[posmod(int(seed_value / 7), EYE_COLORS.size())],
		"face": FACE_SHAPES[posmod(int(seed_value / 11), FACE_SHAPES.size())],
		"body_type": body_choices[posmod(int(seed_value / 13), body_choices.size())],
		"height_type": ["short", "average", "tall"][posmod(int(seed_value / 17), 3)],
		"hair_style": hair_choices[posmod(int(seed_value / 19), hair_choices.size())]
	}
	for key in defaults:
		if not profile.has(key) or str(profile.get(key, "")).strip_edges().is_empty():
			profile[key] = defaults[key]

	profile["appearance_seed"] = seed_value
	profile["appearance_profile_version"] = 1
	profile["appearance_locked"] = bool(npc.get("appearance_locked", false))
	return profile
