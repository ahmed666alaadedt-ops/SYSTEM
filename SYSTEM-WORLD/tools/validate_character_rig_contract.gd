extends SceneTree

const CHARACTER_SCRIPT := preload("res://scripts/npc_character_model.gd")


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
	model.queue_free()
	character.set("imported_model", null)
	return true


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

	print("SYSTEM RIG QA PASS: exact 163-bone contract; wrong counts, duplicate rigs and missing rigs rejected.")
	quit(0)
