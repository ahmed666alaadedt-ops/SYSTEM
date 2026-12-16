extends SceneTree

const CHARACTER_SCRIPT := preload("res://scripts/npc_character_model.gd")
const MAIN_SCRIPT := preload("res://scripts/main.gd")


class MockLiveAvatar extends Node3D:
	var appearance_profile: Dictionary = {}
	var appearance_refreshes := 0
	var hair_style_updates := 0
	var beard_style_updates := 0
	var eye_color_updates := 0
	var outfit_updates := 0

	func set_appearance(_variant: int = 0) -> void:
		appearance_refreshes += 1

	func set_hair_style(_style: String) -> void:
		hair_style_updates += 1

	func set_beard_style(_style: String) -> void:
		beard_style_updates += 1

	func set_eye_color(_color: String) -> void:
		eye_color_updates += 1

	func set_outfit(_outfit: String, _variant: int = 0) -> void:
		outfit_updates += 1


func _make_authored_array_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3.ZERO, Vector3.RIGHT, Vector3.UP
	])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _initialize() -> void:
	call_deferred("_run_validation")


func _make_model_with_skeletons(bone_counts: Array[int]) -> Node3D:
	var model := Node3D.new()
	model.name = "RigContractFixture"
	for skeleton_index in range(bone_counts.size()):
		var skeleton := Skeleton3D.new()
		skeleton.name = "Skeleton_%d" % skeleton_index
		for bone_index in range(bone_counts[skeleton_index]):
			skeleton.add_bone("bone_%03d" % bone_index)
		model.add_child(skeleton)
	return model


func _assert_authored_hair_beard_and_outfit_variants_switch_live() -> bool:
	var character := CHARACTER_SCRIPT.new()
	var model := Node3D.new()
	var skeleton := Skeleton3D.new()
	model.add_child(skeleton)
	var hair_short := MeshInstance3D.new()
	hair_short.name = "Hair_short"
	hair_short.mesh = _make_authored_array_mesh()
	var hair_long := MeshInstance3D.new()
	hair_long.name = "Hair_long"
	hair_long.mesh = _make_authored_array_mesh()
	var beard_short := MeshInstance3D.new()
	beard_short.name = "Beard_short"
	beard_short.mesh = _make_authored_array_mesh()
	var beard_full := MeshInstance3D.new()
	beard_full.name = "Beard_full"
	beard_full.mesh = _make_authored_array_mesh()
	var commander := MeshInstance3D.new()
	commander.name = "garment_adam_commander_coat"
	commander.mesh = _make_authored_array_mesh()
	var civilian := MeshInstance3D.new()
	civilian.name = "garment_civilian_jacket"
	civilian.mesh = _make_authored_array_mesh()
	for part in [hair_short, hair_long, beard_short, beard_full, commander, civilian]:
		model.add_child(part)
	character.add_child(model)
	character.set("imported_model", model)
	character.call("set_hair_style", "long")
	character.call("set_beard_style", "short")
	character.call("set_outfit", "adam_commander", 0)
	var first_pass := not hair_short.visible and hair_long.visible \
		and beard_short.visible and not beard_full.visible \
		and commander.visible and not civilian.visible
	character.call("set_hair_style", "short")
	character.call("set_beard_style", "full")
	character.call("set_outfit", "civilian", 0)
	var second_pass := hair_short.visible and not hair_long.visible \
		and not beard_short.visible and beard_full.visible \
		and not commander.visible and civilian.visible
	if not first_pass or not second_pass:
		push_error("SYSTEM LIVE ASSET QA: authored hair, facial-hair, or clothing variants did not switch visibility with the selected profile.")
	character.free()
	return first_pass and second_pass


func _assert_detail_preview_updates_existing_live_avatar() -> bool:
	var runtime := MAIN_SCRIPT.new()
	var actor := CharacterBody3D.new()
	var avatar := MockLiveAvatar.new()
	actor.add_child(avatar)
	runtime.set("player", actor)
	runtime.set("player_mesh", avatar)
	var original_profile := {
		"gender": "male", "body_type": "slim", "age_group": "adult",
		"age": 32, "height_type": "average", "hair_style": "short",
		"hair_color": "black", "beard_style": "none",
		"eye_color": "brown", "outfit_id": "civilian",
		"face_shape": "balanced", "skin_tone": "olive"
	}
	runtime.set("player_appearance_profile", original_profile.duplicate(true))
	var selected_profile := original_profile.duplicate(true)
	selected_profile["hair_style"] = "braided"
	selected_profile["hair_color"] = "silver"
	selected_profile["beard_style"] = "short"
	selected_profile["eye_color"] = "hazel"
	selected_profile["outfit_id"] = "adam_commander"
	runtime.call("preview_player_appearance", selected_profile)
	var passed: bool = runtime.get("player_mesh") == avatar \
		and str(avatar.appearance_profile.get("hair_style", "")) == "braided" \
		and avatar.appearance_refreshes == 1 \
		and avatar.hair_style_updates == 1 \
		and avatar.beard_style_updates == 1 \
		and avatar.eye_color_updates == 1 \
		and avatar.outfit_updates == 1
	if not passed:
		push_error("SYSTEM LIVE PREVIEW QA: a detail selection rebuilt or failed to update the existing player avatar.")
	runtime.free()
	actor.free()
	return passed


func _assert_status(character: Node, counts: Array[int], expected_status: String, expected_pass: bool, label: String) -> bool:
	var model := _make_model_with_skeletons(counts)
	character.add_child(model)
	character.set("imported_model", model)
	var status: Dictionary = character.call("get_character_status")
	var actual_status := str(status.get("rig_status", ""))
	var actual_pass := bool(status.get("rig_validation_passed", false))
	if actual_status != expected_status or actual_pass != expected_pass:
		push_error("SYSTEM RIG QA: %s expected %s/%s, got %s/%s" % [label, expected_status, str(expected_pass), actual_status, str(actual_pass)])
		return false
	model.free()
	character.set("imported_model", null)
	return true


func _assert_age_profiles_keep_the_163_bone_contract(character: Node) -> bool:
	for age in ["child", "adult", "elder"]:
		var age_id: String = str(age)
		var model := _make_model_with_skeletons([163])
		character.add_child(model)
		character.set("imported_model", model)
		character.set("age_group", age_id)
		character.set("age_mesh_variant_status", "pending_age_mesh_derivation" if age_id != "adult" else "not_applicable")
		character.set("age_mesh_variant_mesh_count", 0)
		var status: Dictionary = character.call("get_character_status")
		var rig_valid := bool(status.get("rig_validation_passed", false)) and int(status.get("bone_count", -1)) == 163
		var age_matches: bool = str(status.get("age_group", "")) == age_id
		var age_not_misreported: bool = age_id == "adult" or str(status.get("age_variant_asset_status", "")) == "age_mesh_derivation_failed"
		model.free()
		character.set("imported_model", null)
		if not (rig_valid and age_matches and age_not_misreported):
			push_error("SYSTEM AGE QA: %s profile did not preserve the exact 163-bone rig or was falsely reported as a completed age asset." % age_id)
			return false
	return true


func _assert_face_preset_resets(character: Node) -> bool:
	var model := Node3D.new()
	var skeleton := Skeleton3D.new()
	for bone_name in ["root", "head", "jaw"]:
		skeleton.add_bone(bone_name)
	model.add_child(skeleton)
	character.add_child(model)
	character.set("imported_model", model)
	character.call("set_face_shape", "sharp")
	character.call("set_face_shape", "wide")
	var head_index := skeleton.find_bone("head")
	var jaw_index := skeleton.find_bone("jaw")
	var head_scale := skeleton.get_bone_pose_scale(head_index)
	var jaw_scale := skeleton.get_bone_pose_scale(jaw_index)
	var status: Dictionary = character.call("get_character_status")
	var passed: bool = is_equal_approx(head_scale.x, 1.12) and is_equal_approx(jaw_scale.x, 1.10) and str(status.get("face_shape_application_status", "")) == "bone_pose_applied_not_sculpted_mesh"
	if not passed:
		push_error("SYSTEM FACE QA: face presets accumulated scale or were reported as sculpted geometry.")
	model.free()
	character.set("imported_model", null)
	return passed


func _assert_missing_face_controls_stay_pending(character: Node) -> bool:
	var model := Node3D.new()
	var skeleton := Skeleton3D.new()
	skeleton.add_bone("root")
	model.add_child(skeleton)
	character.add_child(model)
	character.set("imported_model", model)
	character.call("set_face_shape", "sharp")
	var status: Dictionary = character.call("get_character_status")
	var passed: bool = str(status.get("face_shape_application_status", "")) == "pending_required_head_jaw_bones"
	if not passed:
		push_error("SYSTEM FACE QA: missing head/jaw bones were incorrectly reported as applied.")
	model.free()
	character.set("imported_model", null)
	return passed


func _assert_pending_face_and_outfit_choices_without_model(character: Node) -> bool:
	character.set("imported_model", null)
	character.call("set_face_shape", "sharp")
	character.call("set_outfit", "adam_commander", 0)
	var status: Dictionary = character.call("get_character_status")
	var face_pending: bool = str(status.get("face_shape", "")) == "sharp" and str(status.get("face_shape_application_status", "")) == "pending_required_head_jaw_bones"
	var outfit_pending: bool = str(status.get("outfit_id", "")) == "adam_commander" and str(status.get("outfit_asset_status", "")) == "pending_real_clothing_asset" and int(status.get("outfit_authored_mesh_count", -1)) == 0
	if not face_pending or not outfit_pending:
		push_error("SYSTEM CREATOR QA: face/outfit choices were lost or reported applied before a model with authored geometry was loaded.")
	return face_pending and outfit_pending


func _assert_face_asset_status_requires_real_geometry(character: Node) -> bool:
	var model := Node3D.new()
	var empty_face := MeshInstance3D.new()
	empty_face.name = "Face_Head"
	model.add_child(empty_face)
	character.add_child(model)
	character.set("imported_model", model)
	var empty_status: Dictionary = character.call("get_character_status")
	var empty_rejected := int(empty_status.get("face_mesh_count", -1)) == 0 and str(empty_status.get("face_asset_status", "")) == "pending_real_face_asset"
	empty_face.mesh = _make_authored_array_mesh()
	var authored_status: Dictionary = character.call("get_character_status")
	var authored_counted := int(authored_status.get("face_mesh_count", -1)) == 1 and str(authored_status.get("face_asset_status", "")) == "named_face_part_meshes_found_not_quality_verified"
	if not empty_rejected or not authored_counted:
		push_error("SYSTEM FACE QA: face node names without real ArrayMesh geometry were incorrectly counted as face assets.")
	model.free()
	character.set("imported_model", null)
	return empty_rejected and authored_counted


func _assert_hair_style_requires_authored_variant(character: Node) -> bool:
	var model := Node3D.new()
	var skeleton := Skeleton3D.new()
	model.add_child(skeleton)
	var generic_hair := MeshInstance3D.new()
	generic_hair.name = "Hair_Generic"
	model.add_child(generic_hair)
	character.add_child(model)
	character.set("imported_model", model)
	character.call("set_hair_style", "braided")
	var status: Dictionary = character.call("get_character_status")
	var passed: bool = str(status.get("hair_style_application_status", "")) == "pending_style_specific_hair_geometry" and not generic_hair.visible
	if not passed:
		push_error("SYSTEM HAIR QA: generic hair mesh was incorrectly treated as the requested braided hairstyle.")
	model.free()
	character.set("imported_model", null)
	return passed


func _assert_eye_color_targets_iris_only(character: Node) -> bool:
	var model := Node3D.new()
	var iris := MeshInstance3D.new()
	iris.name = "Eye_Iris"
	iris.mesh = _make_authored_array_mesh()
	var sclera := MeshInstance3D.new()
	sclera.name = "Eye_Sclera"
	sclera.mesh = _make_authored_array_mesh()
	var whole_eye := MeshInstance3D.new()
	whole_eye.name = "Eye_Left"
	whole_eye.mesh = _make_authored_array_mesh()
	model.add_child(iris)
	model.add_child(sclera)
	model.add_child(whole_eye)
	character.add_child(model)
	character.set("imported_model", model)
	character.call("set_eye_color", "hazel")
	var status: Dictionary = character.call("get_character_status")
	var passed: bool = int(status.get("eye_iris_mesh_count", -1)) == 1 and int(status.get("eye_mesh_count", -1)) == 1 and str(status.get("eye_color_application_status", "")) == "tinted_named_iris_meshes"
	if not passed:
		push_error("SYSTEM EYE QA: sclera/whole-eye meshes were incorrectly counted as iris geometry.")
	model.free()
	character.set("imported_model", null)
	return passed


func _assert_appearance_refresh_counts_only_real_irises(character: Node) -> bool:
	var model := Node3D.new()
	var skeleton := Skeleton3D.new()
	model.add_child(skeleton)
	var iris := MeshInstance3D.new()
	iris.name = "Eye_Iris"
	iris.mesh = _make_authored_array_mesh()
	var sclera := MeshInstance3D.new()
	sclera.name = "Eye_Sclera"
	sclera.mesh = _make_authored_array_mesh()
	var whole_eye := MeshInstance3D.new()
	whole_eye.name = "Eye_Left"
	whole_eye.mesh = _make_authored_array_mesh()
	model.add_child(iris)
	model.add_child(sclera)
	model.add_child(whole_eye)
	character.add_child(model)
	character.set("imported_model", model)
	character.call("set_appearance", 0)
	var status: Dictionary = character.call("get_character_status")
	var passed: bool = int(status.get("eye_iris_mesh_count", -1)) == 1 and int(status.get("eye_mesh_count", -1)) == 1
	if not passed:
		push_error("SYSTEM EYE QA: full appearance refresh counted sclera/whole-eye meshes as iris geometry.")
	model.free()
	character.set("imported_model", null)
	return passed


func _assert_missing_iris_stays_pending(character: Node) -> bool:
	var model := Node3D.new()
	var sclera := MeshInstance3D.new()
	sclera.name = "Eye_Sclera"
	sclera.mesh = BoxMesh.new()
	model.add_child(sclera)
	character.add_child(model)
	character.set("imported_model", model)
	character.call("set_eye_color", "blue")
	var status: Dictionary = character.call("get_character_status")
	var passed: bool = int(status.get("eye_iris_mesh_count", -1)) == 0 and str(status.get("eye_color_application_status", "")) == "pending_real_iris_mesh"
	if not passed:
		push_error("SYSTEM EYE QA: eye color was reported applied without an iris mesh.")
	model.free()
	character.set("imported_model", null)
	return passed


func _assert_missing_beard_geometry_stays_pending(character: Node) -> bool:
	var model := Node3D.new()
	character.add_child(model)
	character.set("imported_model", model)
	character.call("set_beard_style", "full")
	var status: Dictionary = character.call("get_character_status")
	var passed: bool = str(status.get("beard_style", "")) == "full" and int(status.get("facial_hair_mesh_count", -1)) == 0 and str(status.get("facial_hair_asset_status", "")) == "pending_real_beard_asset"
	if not passed:
		push_error("SYSTEM BEARD QA: a saved beard choice without authored facial-hair geometry was incorrectly reported complete.")
	model.free()
	character.set("imported_model", null)
	return passed


func _assert_missing_clothing_geometry_stays_pending(character: Node) -> bool:
	var model := Node3D.new()
	var body := MeshInstance3D.new()
	body.name = "Body_Base"
	body.mesh = BoxMesh.new()
	model.add_child(body)
	character.add_child(model)
	character.set("imported_model", model)
	character.call("set_outfit", "adam_commander")
	var status: Dictionary = character.call("get_character_status")
	var passed: bool = int(status.get("outfit_authored_mesh_count", -1)) == 0 and str(status.get("outfit_asset_status", "")) == "pending_real_clothing_asset"
	if not passed:
		push_error("SYSTEM OUTFIT QA: tinting a base body mesh was incorrectly reported as authored clothing.")
	model.free()
	character.set("imported_model", null)
	return passed


func _run_validation() -> void:
	var character := CHARACTER_SCRIPT.new()
	root.add_child(character)

	if not _assert_status(character, [163], "verified_163_bone", true, "single 163-bone skeleton"):
		quit(1)
		return
	if not _assert_status(character, [45], "rejected_wrong_bone_count", false, "45-bone skeleton"):
		quit(1)
		return
	if not _assert_status(character, [162], "rejected_wrong_bone_count", false, "162-bone skeleton"):
		quit(1)
		return
	if not _assert_status(character, [164], "rejected_wrong_bone_count", false, "164-bone skeleton"):
		quit(1)
		return
	if not _assert_status(character, [163, 163], "rejected_wrong_bone_count", false, "multiple skeletons"):
		quit(1)
		return
	if not _assert_status(character, [], "unverified_no_skeleton", false, "model without skeleton"):
		quit(1)
		return

	if not _assert_age_profiles_keep_the_163_bone_contract(character):
		quit(1)
		return
	if not _assert_face_preset_resets(character):
		quit(1)
		return
	if not _assert_missing_face_controls_stay_pending(character):
		quit(1)
		return
	if not _assert_pending_face_and_outfit_choices_without_model(character):
		quit(1)
		return
	if not _assert_face_asset_status_requires_real_geometry(character):
		quit(1)
		return
	if not _assert_hair_style_requires_authored_variant(character):
		quit(1)
		return
	if not _assert_eye_color_targets_iris_only(character):
		quit(1)
		return
	if not _assert_appearance_refresh_counts_only_real_irises(character):
		quit(1)
		return
	if not _assert_missing_iris_stays_pending(character):
		quit(1)
		return
	if not _assert_missing_beard_geometry_stays_pending(character):
		quit(1)
		return
	if not _assert_missing_clothing_geometry_stays_pending(character):
		quit(1)
		return
	if not _assert_authored_hair_beard_and_outfit_variants_switch_live():
		quit(1)
		return
	if not _assert_detail_preview_updates_existing_live_avatar():
		quit(1)
		return
	print("SYSTEM RIG/FACE/HAIR/EYE/BEARD/OUTFIT QA PASS: exact 163-bone contract; invalid rigs rejected; face presets reset safely; missing style-specific hair, iris, beard, and authored clothing geometry remain pending.")
	quit(0)
