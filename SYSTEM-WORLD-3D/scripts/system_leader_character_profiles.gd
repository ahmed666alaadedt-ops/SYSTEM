extends RefCounted
class_name SystemLeaderCharacterProfiles

# Approved identity data for the two permanent SYSTEM WORLD leaders.
# Profiles define art direction; they do not claim that final meshes exist.

const MIYAR := {
	"id":"system_miyar","display_name":"ميار","role":"قائدة نقابة الصيادين","gender":"female","age_group":"adult",
	"skin_tone":"very_fair_ivory",
	"skin_description":"بشرة بيضاء فاتحة جداً بلون عاجي طبيعي؛ ليست سمراء ولا حنطاوية ولا داكنة.",
	"skin_material":{"base_color":Color(0.95,0.89,0.84),"roughness":0.48,"subsurface_scattering":true},
	"hair_color":"brown","hair_style":"long","face":"ناعم بيضاوي",
	"facial_identity":{
		"face_shape":"soft_oval","jaw":"slim_gently_tapered","cheeks":"soft_high_cheekbones",
		"eyes":"large_almond_shaped","eyebrows":"soft_natural_arch","nose":"small_straight_refined",
		"lips":"defined_cupid_bow_natural_fullness",
		"expression_range":["neutral","warm_smile","confident","concerned","thinking","presenting"]
	},
	"body_type":"slim","height_type":"average",
	"signature_palette":{"primary":Color(0.035,0.025,0.045),"secondary":Color(0.72,0.48,0.18),"accent":Color(0.12,0.62,0.95),"cape":Color(0.78,0.86,0.98,0.42)},
	"signature_details":["long_wavy_dark_brown_hair","black_gold_fitted_outfit","blue_gemstone_accents","long_translucent_light_cape","blue_earrings"],
	"visual_requirements":["preserve_approved_face_identity","natural_facial_proportions","high_quality_hair_strands","physically_based_fabric_and_metal","cloth_secondary_motion","fair_ivory_skin_on_face_neck_hands_and_body","face_identity_must_match_head_and_body_rig","facial_expression_shapes_or_bones_must_deform_the_actual_face"]
}

const ADAM := {
	"id":"system_adam","display_name":"آدم","role":"قائد برج القوة","gender":"male","age_group":"adult",
	"skin_tone":"very_fair_ivory",
	"skin_description":"بشرة بيضاء فاتحة جداً بلون عاجي طبيعي؛ ليست سمراء ولا حنطاوية ولا داكنة.",
	"skin_material":{"base_color":Color(0.91,0.82,0.75),"roughness":0.48,"subsurface_scattering":true},
	"hair_color":"black","hair_style":"medium","face":"حاد",
	"facial_identity":{
		"face_shape":"defined_angular_oval","jaw":"strong_defined_masculine_jaw","cheeks":"subtle_defined_cheekbones",
		"eyes":"deep_set_almond","eyebrows":"strong_straight_brows","nose":"straight_defined_bridge",
		"lips":"natural_medium_fullness",
		"expression_range":["neutral","confident","focused","concerned","thinking","presenting"]
	},
	"body_type":"athletic","height_type":"tall",
	"signature_palette":{"primary":Color(0.025,0.035,0.065),"secondary":Color(0.62,0.43,0.18),"accent":Color(0.08,0.48,0.95)},
	"signature_details":["medium_dark_swept_hair","black_high_collar_coat","gold_trim","blue_glowing_emblems"],
	"visual_requirements":["preserve_approved_face_identity","natural_facial_proportions","high_quality_hair_strands","physically_based_fabric_and_metal","coat_secondary_motion","fair_ivory_skin_on_face_neck_hands_and_body","face_identity_must_match_head_and_body_rig","facial_expression_shapes_or_bones_must_deform_the_actual_face"]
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
