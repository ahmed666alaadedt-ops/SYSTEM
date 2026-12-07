extends SceneTree

func _initialize() -> void:
	call_deferred("_run_runtime_test")


func _run_runtime_test() -> void:
	var loader_script = load("res://scripts/mayar_glb_model_loader.gd")
	if loader_script == null:
		_fail("Could not load the production Mayar loader script.")
		return

	var loader: Node3D = loader_script.new()
	loader.set("model_path", "res://assets/characters/Mayar_Base_Female.glb")
	loader.set("model_package_path", "res://assets/characters/Mayar_163Bone_Godot_Import_Package.zip")
	loader.set("expected_joint_count", 163)
	root.add_child(loader)
	await process_frame

	var model = loader.get("model_instance") as Node3D
	if model == null:
		_fail("Production loader did not create Mayar from the ZIP fallback.")
		return

	var skeleton := _find_skeleton(model)
	if skeleton == null:
		_fail("Production loader created a model without Skeleton3D.")
		return

	var actual_bones := skeleton.get_bone_count()
	if actual_bones != 163:
		_fail("Production loader expected 163 bones but imported %d." % actual_bones)
		return

	var idle_driver := loader.get_node_or_null("MayarProceduralIdle")
	if idle_driver == null or idle_driver.get_cached_bone_count() != 29:
		_fail("Procedural idle did not bind all 29 verified torso/limb bones.")
		return

	if idle_driver.get_cached_limb_bone_count() != 20:
		_fail("Procedural gait did not bind all 20 verified arm/leg bones.")
		return

	print("MAYAR PRODUCTION ZIP + IDLE + LIMB GAIT PASS: %d bones" % actual_bones)
	quit(0)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var result := _find_skeleton(child)
		if result != null:
			return result
	return null


func _fail(message: String) -> void:
	push_error("Mayar runtime ZIP loader test failed: " + message)
	quit(1)
