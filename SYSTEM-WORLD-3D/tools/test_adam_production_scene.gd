extends SceneTree

const ADAM_SCENE_PATH := "res://scenes/adam_character.tscn"


func _initialize() -> void:
	call_deferred("_run_adam_scene_test")


func _run_adam_scene_test() -> void:
	var packed := load(ADAM_SCENE_PATH) as PackedScene
	if packed == null:
		_fail("Adam character scene could not be loaded.")
		return

	var adam := packed.instantiate() as Node3D
	if adam == null:
		_fail("Adam scene root is not Node3D.")
		return

	root.add_child(adam)
	await process_frame
	await process_frame

	var loader := adam.get_node_or_null(
		"CharacterModelRoot/ModelAttachmentPoint"
	)
	if loader == null:
		_fail("Adam GLB loader is not attached to the production character scene.")
		return

	var status_value = loader.get("load_status")
	if not status_value is Dictionary:
		_fail("Adam loader did not publish a model status report.")
		return

	var status: Dictionary = status_value
	if str(status.get("model_source", "")) != "glb":
		_fail("Adam did not load the imported GLB; primitive fallback is not accepted.")
		return
	if int(status.get("skeleton_count", 0)) < 1:
		_fail("Adam imported GLB has no Skeleton3D.")
		return
	if int(status.get("mesh_instance_count", 0)) < 7:
		_fail("Adam imported GLB is missing expected body/face mesh groups.")
		return
	if str(status.get("age_group", "")) != "adult":
		_fail("Adam age profile is not adult.")
		return
	if str(status.get("body_type", "")) != "muscular":
		_fail("Adam muscular body profile was not applied.")
		return
	if str(status.get("height_type", "")) != "tall":
		_fail("Adam tall stature profile was not applied.")
		return
	if not bool(status.get("has_animation_player", false)):
		_fail("Adam imported GLB has no AnimationPlayer.")
		return
	var animation_clips: Array = status.get("animation_clips", [])
	if animation_clips.is_empty():
		_fail("Adam imported GLB contains no animation clips.")
		return

	var controller := adam.get_script() as Script
	if controller == null or not controller.can_instantiate():
		_fail("Adam personality controller did not compile.")
		return

	if bool(adam.get("allow_following")):
		_fail("Adam must remain a stationary guide by default.")
		return

	print(
		"ADAM PRODUCTION SCENE PASS: rigged GLB, %d skeleton(s), %d meshes, "
		% [int(status.get("skeleton_count", 0)), int(status.get("mesh_instance_count", 0))]
		+ "%d animation clips, adult muscular/tall profile."
		% animation_clips.size()
	)

	adam.queue_free()
	await process_frame
	quit(0)


func _fail(message: String) -> void:
	push_error("Adam production-scene validation failed: " + message)
	quit(1)
