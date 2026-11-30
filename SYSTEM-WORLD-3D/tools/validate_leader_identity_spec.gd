extends SceneTree

const Profiles = preload("res://scripts/system_leader_character_profiles.gd")


func _initialize() -> void:
	var leaders: Array[Dictionary] = [
		Profiles.get_miyar_profile(),
		Profiles.get_adam_profile()
	]
	for profile in leaders:
		var leader_id := str(profile.get("id", ""))
		if str(profile.get("skin_tone", "")) != "very_fair_ivory":
			_fail(leader_id + " must use very fair ivory skin")
			return
		var skin: Dictionary = profile.get("skin_material", {})
		var tone: Color = skin.get("base_color", Color.BLACK)
		if tone.r < 0.90 or tone.g < 0.82 or tone.b < 0.76:
			_fail(leader_id + " skin material is outside fair ivory range")
			return
		var face: Dictionary = profile.get("facial_identity", {})
		for key in ["face_shape", "jaw", "cheeks", "eyes", "eyebrows", "nose", "lips"]:
			if str(face.get(key, "")).is_empty():
				_fail(leader_id + " missing facial identity detail: " + key)
				return
		var requirements: Array = profile.get("visual_requirements", [])
		for requirement in [
			"fair_ivory_skin_on_face_neck_hands_and_body",
			"face_identity_must_match_head_and_body_rig",
			"facial_expression_shapes_or_bones_must_deform_the_actual_face"
		]:
			if not requirements.has(requirement):
				_fail(leader_id + " missing face/skin rig requirement: " + requirement)
				return
	var miyar_face: Dictionary = leaders[0].get("facial_identity", {})
	var adam_face: Dictionary = leaders[1].get("facial_identity", {})
	if str(miyar_face.get("face_shape", "")) == str(adam_face.get("face_shape", "")):
		_fail("Miyar and Adam facial identities must be distinct")
		return
	print("LEADER IDENTITY SPEC VALIDATION PASSED")
	quit(0)


func _fail(reason: String) -> void:
	push_error("LEADER IDENTITY SPEC VALIDATION FAILED: " + reason)
	quit(1)
