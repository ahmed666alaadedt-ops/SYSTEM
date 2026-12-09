extends SceneTree

## Structural validation for the original Adam male base GLB.
## Run after installing the preserved source at:
## res://assets/characters/adam_base_163bones.glb

const MODEL_PATH := "res://assets/characters/adam_base_163bones.glb"


func _initialize() -> void:
	call_deferred("_validate")


func _validate() -> void:
	if not FileAccess.file_exists(MODEL_PATH):
		_fail("Original Adam GLB is missing: " + MODEL_PATH)
		return
	var packed := load(MODEL_PATH) as PackedScene
	if packed == null:
		_fail("Adam GLB could not be imported as a PackedScene")
		return
	var instance := packed.instantiate()
	if instance == null:
		_fail("Adam GLB scene could not be instantiated")
		return
	var skeletons: Array[Node] = []
	var meshes: Array[Node] = []
	_collect(instance, skeletons, meshes)
	if skeletons.is_empty():
		_fail("Adam GLB has no imported Skeleton3D")
		instance.free()
		return
	var maximum_bones := 0
	for item in skeletons:
		maximum_bones = maxi(maximum_bones, (item as Skeleton3D).get_bone_count())
	if maximum_bones != 163:
		_fail("Adam rig must contain exactly 163 bones; found " + str(maximum_bones))
		instance.free()
		return
	if meshes.size() < 1:
		_fail("Adam GLB contains no visible mesh instances")
		instance.free()
		return
	print("SYSTEM ADAM BASE OK: skeletons=", skeletons.size(),
		" bones=", maximum_bones, " mesh_instances=", meshes.size())
	print("Note: this validates the imported base rig, not clothing, hair, animation quality, or final visual realism.")
	instance.free()
	quit(0)


func _collect(root_node: Node, skeletons: Array[Node], meshes: Array[Node]) -> void:
	for child in root_node.get_children():
		if child is Skeleton3D:
			skeletons.append(child)
		if child is MeshInstance3D:
			meshes.append(child)
		_collect(child, skeletons, meshes)


func _fail(reason: String) -> void:
	push_error("SYSTEM ADAM BASE VALIDATION FAILED: " + reason)
	quit(1)
