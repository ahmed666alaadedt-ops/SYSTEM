extends SceneTree

const MODEL_PATH := "res://assets/characters/Mayar_Base_Female.glb"
const PACKAGE_PATH := "res://assets/characters/Mayar_163Bone_Godot_Import_Package.zip"
const PACKAGE_MEMBER := "Mayar_163Bone_Godot_Import_Package/SYSTEM-WORLD-3D/assets/characters/Mayar_Base_Female.glb"
const EXPECTED_BONES := 163


func _initialize() -> void:
	call_deferred("_run_validation")


func _run_validation() -> void:
	var instance: Node3D = null

	if ResourceLoader.exists(MODEL_PATH):
		var packed := load(MODEL_PATH) as PackedScene
		if packed == null:
			_fail("Standalone GLB did not import as PackedScene.")
			return
		instance = packed.instantiate() as Node3D
	else:
		instance = _load_from_package()

	if instance == null:
		_fail("Could not load Mayar from standalone GLB or package ZIP.")
		return

	var skeleton := _find_skeleton(instance)
	if skeleton == null:
		instance.free()
		_fail("No Skeleton3D found in imported Mayar model.")
		return

	var actual_bones := skeleton.get_bone_count()
	if actual_bones == EXPECTED_BONES:
		print("MAYAR SKELETON BONE MAP BEGIN")
		for bone_id in range(actual_bones):
			print("BONE|%03d|%s|parent=%d" % [bone_id, skeleton.get_bone_name(bone_id), skeleton.get_bone_parent(bone_id)])
		print("MAYAR SKELETON BONE MAP END")
	instance.free()
	if actual_bones != EXPECTED_BONES:
		_fail("Expected %d bones, imported %d." % [EXPECTED_BONES, actual_bones])
		return

	print("MAYAR 163-BONE VALIDATION PASS: %d bones" % actual_bones)
	quit(0)


func _load_from_package() -> Node3D:
	if not FileAccess.file_exists(PACKAGE_PATH):
		return null

	var zip_reader := ZIPReader.new()
	if zip_reader.open(PACKAGE_PATH) != OK:
		return null

	if not zip_reader.get_files().has(PACKAGE_MEMBER):
		zip_reader.close()
		return null

	var glb_bytes := zip_reader.read_file(PACKAGE_MEMBER)
	zip_reader.close()
	if glb_bytes.is_empty():
		return null

	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_buffer(glb_bytes, "res://assets/characters/", state) != OK:
		return null
	return document.generate_scene(state)


func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	for child in root.get_children():
		var result := _find_skeleton(child)
		if result != null:
			return result
	return null


func _fail(message: String) -> void:
	push_error("Mayar validation failed: " + message)
	quit(1)
