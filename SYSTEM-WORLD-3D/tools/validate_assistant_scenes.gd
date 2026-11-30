extends SceneTree

const REQUIRED_ANIMATIONS := [
	"Idle_Breathing", "Walk", "Run", "Jump_Animation",
	"Attack_Animation", "Block_Animation", "Facial_Blink", "Facial_Talking"
]
const ASSISTANTS := [
	{"name": "Mayar", "scene": "res://scenes/miyar_character.tscn", "identity": "SYSTEM_Mayar", "required": true},
	{"name": "Adam", "scene": "res://scenes/adam_character.tscn", "identity": "SYSTEM_Adam", "required": false}
]

func _initialize() -> void:
	call_deferred("_run_validation")

func _run_validation() -> void:
	var failed := false
	var validated_count := 0
	for assistant in ASSISTANTS:
		var scene_path: String = assistant["scene"]
		if not FileAccess.file_exists(scene_path):
			if assistant["required"]:
				push_error("ASSISTANT QA FAIL: required scene is missing: " + scene_path)
				failed = true
			else:
				print("ASSISTANT QA SKIP: ", assistant["name"], " is not yet supplied; no placeholder substitution")
			continue

		var packed := load(scene_path) as PackedScene
		if packed == null:
			push_error("ASSISTANT QA FAIL: Cannot load " + scene_path)
			failed = true
			continue
		var instance := packed.instantiate()
		root.add_child(instance)
		await process_frame
		validated_count += 1

		var players := instance.find_children("*", "AnimationPlayer", true, false)
		var skeletons := instance.find_children("*", "Skeleton3D", true, false)
		var meshes := instance.find_children("*", "MeshInstance3D", true, false)

		if players.is_empty():
			push_error("ASSISTANT QA FAIL: " + assistant["name"] + " has no AnimationPlayer")
			failed = true
		else:
			var available := {}
			for player_node in players:
				for clip in (player_node as AnimationPlayer).get_animation_list():
					available[String(clip)] = true
			var actual_names: Array[String] = []
			for clip_name in available.keys():
				actual_names.append(String(clip_name))
			actual_names.sort()
			print("ASSISTANT QA: ", assistant["name"], " imported animation names: ", ", ".join(actual_names))
			var missing: Array[String] = []
			for clip_name in REQUIRED_ANIMATIONS:
				if not available.has(clip_name):
					missing.append(clip_name)
			if not missing.is_empty():
				push_error("ASSISTANT QA FAIL: " + assistant["name"] + " missing clips: " + ", ".join(missing))
				failed = true
			else:
				print("ASSISTANT QA: ", assistant["name"], " animation clips PASS (8)")

		if skeletons.is_empty():
			push_error("ASSISTANT QA FAIL: " + assistant["name"] + " has no Skeleton3D")
			failed = true
		else:
			var max_bones := 0
			for skeleton_node in skeletons:
				max_bones = maxi(max_bones, (skeleton_node as Skeleton3D).get_bone_count())
			if max_bones < 20:
				push_error("ASSISTANT QA FAIL: " + assistant["name"] + " skeleton has only " + str(max_bones) + " bones")
				failed = true
			else:
				print("ASSISTANT QA: ", assistant["name"], " skeleton PASS (", max_bones, " bones)")

		if meshes.is_empty():
			push_error("ASSISTANT QA FAIL: " + assistant["name"] + " has no MeshInstance3D")
			failed = true
		else:
			print("ASSISTANT QA: ", assistant["name"], " meshes PASS (", meshes.size(), ")")
		print("ASSISTANT QA: ", assistant["identity"], " scene instantiated")

	if validated_count == 0:
		push_error("SYSTEM ASSISTANT GODOT VALIDATION FAILED: no assistant scene was validated")
		failed = true
	if failed:
		push_error("SYSTEM ASSISTANT GODOT VALIDATION FAILED")
		quit(1)
	else:
		print("SYSTEM ASSISTANT GODOT VALIDATION PASS (validated scenes: ", validated_count, ")")
		quit(0)
