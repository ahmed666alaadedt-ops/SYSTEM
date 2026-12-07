extends SceneTree

const MODEL_PATH := "res://assets/characters/Mayar_Base_Female.glb"
const EXPECTED_BONES := 163


func _initialize() -> void:
	call_deferred("_run_validation")


func _run_validation() -> void:
	if not ResourceLoader.exists(MODEL_PATH):
		push_error("Mayar validation failed: GLB is missing at %s" % MODEL_PATH)
		quit(1)
		return

	var packed := load(MODEL_PATH) as PackedScene
	if packed == null:
		push_error("Mayar validation failed: GLB did not import as PackedScene.")
		quit(1)
		return

	var instance := packed.instantiate()
	var skeleton := _find_skeleton(instance)
	if skeleton == null:
		push_error("Mayar validation failed: no Skeleton3D found in imported GLB.")
		instance.free()
		quit(1)
		return

	var actual_bones := skeleton.get_bone_count()
	instance.free()
	if actual_bones != EXPECTED_BONES:
		push_error(
			"Mayar validation failed: expected %d bones, imported %d."
			% [EXPECTED_BONES, actual_bones]
		)
		quit(1)
		return

	print("MAYAR 163-BONE VALIDATION PASS: %d bones" % actual_bones)
	quit(0)


func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	for child in root.get_children():
		var result := _find_skeleton(child)
		if result != null:
			return result
	return null
