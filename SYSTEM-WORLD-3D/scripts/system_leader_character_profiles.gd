extends RefCounted
class_name SystemLeaderCharacterProfiles

# Approved identity data for the two permanent SYSTEM WORLD leaders.
# These profiles preserve the user-approved concept art; they are not a
# substitute for the final custom 3D face, hair cards, garment meshes or rig.

const MIYAR := {
	"id": "system_miyar",
	"display_name": "ميار",
	"role": "قائدة نقابة الصيادين",
	"gender": "female",
	"age_group": "adult",
	"hair_color": "brown",
	"hair_style": "long",
	"face": "ناعم",
	"body_type": "slim",
	"height_type": "average",
	"signature_palette": {
		"primary": Color(0.035, 0.025, 0.045),
		"secondary": Color(0.72, 0.48, 0.18),
		"accent": Color(0.12, 0.62, 0.95),
		"cape": Color(0.78, 0.86, 0.98, 0.42)
	},
	"signature_details": [
		"long_wavy_dark_brown_hair",
		"black_gold_fitted_outfit",
		"blue_gemstone_accents",
		"long_translucent_light_cape",
		"blue_earrings"
	],
	"visual_requirements": [
		"preserve_approved_face_identity",
		"natural_facial_proportions",
		"high_quality_hair_strands",
		"physically_based_fabric_and_metal",
		"cloth_secondary_motion"
	]
}

const ADAM := {
	"id": "system_adam",
	"display_name": "آدم",
	"role": "قائد برج القوة",
	"gender": "male",
	"age_group": "adult",
	"hair_color": "black",
	"hair_style": "medium",
	"face": "حاد",
	"body_type": "athletic",
	"height_type": "tall",
	"signature_palette": {
		"primary": Color(0.025, 0.035, 0.065),
		"secondary": Color(0.62, 0.43, 0.18),
		"accent": Color(0.08, 0.48, 0.95)
	},
	"signature_details": [
		"medium_dark_swept_hair",
		"black_high_collar_coat",
		"gold_trim",
		"blue_glowing_emblems"
	],
	"visual_requirements": [
		"preserve_approved_face_identity",
		"natural_facial_proportions",
		"high_quality_hair_strands",
		"physically_based_fabric_and_metal",
		"coat_secondary_motion"
	]
}

static func get_miyar_profile() -> Dictionary:
	return MIYAR.duplicate(true)

static func get_adam_profile() -> Dictionary:
	return ADAM.duplicate(true)

static func get_profile(character_id: String) -> Dictionary:
	match character_id.to_lower():
		"miyar", "system_miyar":
			return get_miyar_profile()
		"adam", "system_adam":
			return get_adam_profile()
		_:
			return {}

static func get_leader_ids() -> Array:
	return ["system_miyar", "system_adam"]
