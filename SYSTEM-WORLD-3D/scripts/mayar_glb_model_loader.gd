extends Node3D
class_name MayarGLBModelLoader

## Loads the separately supplied Mayar base GLB without replacing the source asset.
## Godot 4.3. Missing model files are reported clearly and never replaced by a cartoon fallback.

@export_file("*.glb") var model_path: String = "res://assets/characters/Mayar_Base_Female.glb"
@export var expected_joint_count: int = 163
@export var model_scale: Vector3 = Vector3.ONE

var model_instance: Node3D


func _ready() -> void:
	_load_model()


func _load_model() -> void:
	if not ResourceLoader.exists(model_path):
		push_warning("Mayar GLB is not installed yet: %s" % model_path)
		return

	var packed := load(model_path) as PackedScene
	if packed == null:
		push_error("Mayar GLB could not be imported as a PackedScene: %s" % model_path)
		return

	model_instance = packed.instantiate() as Node3D
	if model_instance == null:
		push_error("Mayar GLB root is not a Node3D.")
		return

	model_instance.name = "Mayar_Base_Female"
	model_instance.scale = model_scale
	add_child(model_instance)

	var skeleton := _find_skeleton(model_instance)
	if skeleton == null:
		push_warning("Mayar model loaded, but no Skeleton3D was found.")
		return

	var actual_joint_count := skeleton.get_bone_count()
	if actual_joint_count != expected_joint_count:
		push_warning(
			"Mayar skeleton joint count differs: expected %d, got %d."
			% [expected_joint_count, actual_joint_count]
		)
	else:
		print("Mayar GLB loaded. Verified Skeleton3D bones: %d" % actual_joint_count)


func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D

	for child in root.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found

	return null
