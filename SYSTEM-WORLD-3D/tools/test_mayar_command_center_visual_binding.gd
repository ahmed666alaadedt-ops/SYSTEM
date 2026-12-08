extends SceneTree

const MAIN_SCENE_PATH := "res://scenes/premium_command_center.tscn"
const EXPECTED_BONES := 163
const LEGACY_MIYAR_NODES := [
	"MiyarChairBack",
	"MiyarChairSeat",
	"MiyarBody",
	"MiyarHead",
	"MiyarHair",
	"MiyarLeftArm",
	"MiyarRightArm",
	"MiyarLeftLeg",
	"MiyarRightLeg",
	"MiyarHologramRing",
	"MiyarInnerOrbit"
]


func _initialize() -> void:
	call_deferred("_run_integration_test")


func _run_integration_test() -> void:
	var packed := load(MAIN_SCENE_PATH) as PackedScene
	if packed == null:
		_fail("Could not load the actual SYSTEM WORLD main scene.")
		return

	var command_center := packed.instantiate() as Node3D
	if command_center == null:
		_fail("Main command-center scene root is not Node3D.")
		return

	root.add_child(command_center)
	await process_frame
	await process_frame

	var attached_script := command_center.get_script() as Script
	if attached_script == null or not attached_script.can_instantiate():
		_fail("Main command-center bridge script did not compile.")
		return

	for legacy_name in LEGACY_MIYAR_NODES:
		if command_center.get_node_or_null(legacy_name) != null:
			_fail("Legacy circular/primitive Mayar placeholder remains: " + legacy_name)
			return

	var mayar := command_center.get_node_or_null("MiyarCharacter") as Node3D
	if mayar == null:
		_fail("Main scene did not instantiate the Mayar character.")
		return

	var loader := mayar.get_node_or_null(
		"CharacterModelRoot/ModelAttachmentPoint"
	)
	if loader == null:
		_fail("Mayar GLB loader is not attached to the main-scene character.")
		return

	var model := loader.get("model_instance") as Node3D
	if model == null:
		_fail("Main scene did not load the original Mayar GLB.")
		return

	var skeleton := _find_skeleton(model)
	if skeleton == null:
		_fail("Loaded Mayar model has no Skeleton3D.")
		return

	var bone_count := skeleton.get_bone_count()
	if bone_count != EXPECTED_BONES:
		_fail("Main scene loaded %d bones instead of 163." % bone_count)
		return

	var mesh_count := _count_mesh_instances(model)
	if mesh_count < 1:
		_fail("Loaded Mayar GLB contains no renderable MeshInstance3D.")
		return

	var stage := command_center.get_node_or_null("Assistant3DStage")
	if stage == null:
		_fail("Main scene did not create the assistant display stage.")
		return

	for circular_name in ["AssistantPlatform", "OuterEnergyRing", "InnerEnergyRing"]:
		if stage.get_node_or_null(circular_name) != null:
			_fail("Rejected circular assistant-stage geometry remains: " + circular_name)
			return

	if bool(stage.get("create_procedural_avatars")):
		_fail("Procedural primitive-avatar fallback must remain disabled.")
		return

	print(
		"MAYAR MAIN-SCENE BINDING PASS: legacy circle removed; "
		+ "original GLB loaded; %d bones; %d mesh instances."
		% [bone_count, mesh_count]
	)

	command_center.queue_free()
	await process_frame
	quit(0)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


func _count_mesh_instances(node: Node) -> int:
	var count := 0
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		count += 1
	for child in node.get_children():
		count += _count_mesh_instances(child)
	return count


func _fail(message: String) -> void:
	push_error("Mayar main-scene integration test failed: " + message)
	quit(1)
