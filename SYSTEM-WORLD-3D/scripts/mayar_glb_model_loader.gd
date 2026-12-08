extends Node3D
class_name MayarGLBModelLoader

## Loads Mayar from the standalone GLB when available, or directly from the
## supplied import ZIP. The original ZIP/GLB is never modified.
## Godot 4.3; no procedural/cartoon fallback is generated.

@export_file("*.glb") var model_path: String = "res://assets/characters/Mayar_Base_Female.glb"
@export_file("*.zip") var model_package_path: String = "res://assets/characters/Mayar_163Bone_Godot_Import_Package.zip"
@export var package_member_path: String = "Mayar_163Bone_Godot_Import_Package/SYSTEM-WORLD-3D/assets/characters/Mayar_Base_Female.glb"
@export var expected_joint_count: int = 163
@export var model_scale: Vector3 = Vector3.ONE

var model_instance: Node3D


func _ready() -> void:
	_load_model()


func _load_model() -> void:
	if ResourceLoader.exists(model_path):
		var packed := load(model_path) as PackedScene
		if packed == null:
			push_error("Mayar GLB could not be imported as a PackedScene: %s" % model_path)
			return
		model_instance = packed.instantiate() as Node3D
	else:
		model_instance = _load_model_from_package()

	if model_instance == null:
		return

	model_instance.name = "Mayar_Base_Female"
	model_instance.scale = model_scale
	add_child(model_instance)

	var skeleton := _find_skeleton(model_instance)
	if skeleton == null:
		push_error("Mayar model rejected: no Skeleton3D was found.")
		model_instance.queue_free()
		model_instance = null
		return

	var actual_joint_count := skeleton.get_bone_count()
	if actual_joint_count != expected_joint_count:
		push_error(
			"Mayar model rejected: expected %d Skeleton3D bones, got %d."
			% [expected_joint_count, actual_joint_count]
		)
		model_instance.queue_free()
		model_instance = null
		return

	print("Mayar GLB loaded. Verified Skeleton3D bones: %d" % actual_joint_count)
	_attach_procedural_idle(skeleton)
	_attach_facial_motion(skeleton)


func _attach_procedural_idle(skeleton: Skeleton3D) -> void:
	var idle_script := load("res://scripts/mayar_idle_motion.gd") as Script
	if idle_script == null:
		push_warning("Mayar idle-motion script is unavailable; model remains loaded without procedural idle.")
		return

	var driver := Node.new()
	driver.name = "MayarProceduralIdle"
	driver.set_script(idle_script)
	driver.set("skeleton", skeleton)
	driver.set("animation_player", get_node_or_null("../../AnimationPlayer") as AnimationPlayer)
	add_child(driver)


func _attach_facial_motion(skeleton: Skeleton3D) -> void:
	var facial_script := load("res://scripts/mayar_facial_motion.gd") as Script
	if facial_script == null:
		push_warning("Mayar facial-motion script is unavailable; facial rig remains at rest.")
		return
	var driver := Node.new()
	driver.name = "MayarFacialMotion"
	driver.set_script(facial_script)
	driver.set("skeleton", skeleton)
	add_child(driver)


func _load_model_from_package() -> Node3D:
	if not FileAccess.file_exists(model_package_path):
		push_warning(
			"Mayar model is not installed. Expected GLB or package ZIP: %s"
			% model_package_path
		)
		return null

	var zip_reader := ZIPReader.new()
	var open_error := zip_reader.open(model_package_path)
	if open_error != OK:
		push_error("Could not open Mayar model package ZIP. Error: %d" % open_error)
		return null

	var files := zip_reader.get_files()
	if not files.has(package_member_path):
		zip_reader.close()
		push_error("Mayar GLB member is missing from package: %s" % package_member_path)
		return null

	var glb_bytes := zip_reader.read_file(package_member_path)
	zip_reader.close()
	if glb_bytes.is_empty():
		push_error("Mayar GLB extracted from ZIP is empty.")
		return null

	var gltf_document := GLTFDocument.new()
	var gltf_state := GLTFState.new()
	var parse_error := gltf_document.append_from_buffer(
		glb_bytes,
		"res://assets/characters/",
		gltf_state
	)
	if parse_error != OK:
		push_error("Godot could not parse Mayar GLB from ZIP. Error: %d" % parse_error)
		return null

	var generated_scene := gltf_document.generate_scene(gltf_state)
	if generated_scene == null:
		push_error("Godot could not generate a scene from Mayar GLB in ZIP.")
		return null

	print("Mayar GLB loaded directly from package ZIP.")
	return generated_scene


func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D

	for child in root.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found

	return null
