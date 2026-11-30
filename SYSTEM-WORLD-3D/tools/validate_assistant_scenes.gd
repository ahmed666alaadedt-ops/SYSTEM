extends SceneTree

const REQUIRED_ANIMATIONS := [
	"Idle_Breathing", "Walk", "Run", "Jump_Animation",
	"Attack_Animation", "Block_Animation", "Facial_Blink", "Facial_Talking"
]
const ASSISTANTS := [
	{"name": "Mayar", "scene": "res://scenes/miyar_character.tscn", "identity": "SYSTEM_Mayar"},
	{"name": "Adam", "scene": "res://scenes/adam_character.tscn", "identity": "SYSTEM_Adam"}
]

func _initialize() -> void:
	call_deferred("_run_validation")

func _run_validation() -> void:
	var failed := false
	for assistant in ASSISTANTS:
		var scene_path: String = assistant["scene"]
		var packed := load(scene_path) as PackedScene
		if packed == null:
			push_error("ASSISTANT QA FAIL: Cannot load " + scene_path)
			failed = true
			continue
		var instance := packed.instantiate()
		root.add_child(instance)
		await process_frame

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
		# Keep the imported GLB instances alive until this short headless QA process exits.
		# Freeing them between iterations triggers a null-mesh warning in Godot's dummy renderer.

	if failed:
		push_error("SYSTEM ASSISTANT GODOT VALIDATION FAILED")
		quit(1)
	else:
		print("SYSTEM ASSISTANT GODOT VALIDATION PASS")
		quit(0)
