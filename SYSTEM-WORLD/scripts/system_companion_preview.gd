extends Node3D

## Lightweight 3D stage used only by the Android companion preview surface.
## It loads the same untouched 163-bone GLBs used by the player/NPC runtime.
const CHARACTER_MODEL_SCRIPT := preload("res://scripts/npc_character_model.gd")

var mayar: Node3D
var adam: Node3D


func _ready() -> void:
	_build_stage()


func _build_stage() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.025, 0.045, 0.075, 1.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.80, 0.92, 1.0)
	environment.ambient_light_energy = 0.8
	world_environment.environment = environment
	add_child(world_environment)

	var camera := Camera3D.new()
	camera.name = "CompanionPreviewCamera"
	camera.position = Vector3(0.0, 1.55, 5.0)
	camera.fov = 38.0
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)

	var key_light := DirectionalLight3D.new()
	key_light.name = "CompanionPreviewKeyLight"
	key_light.rotation_degrees = Vector3(-34.0, -28.0, 0.0)
	key_light.light_energy = 1.25
	key_light.shadow_enabled = true
	add_child(key_light)

	var fill_light := OmniLight3D.new()
	fill_light.name = "CompanionPreviewFillLight"
	fill_light.position = Vector3(0.0, 2.4, 2.2)
	fill_light.light_color = Color(0.35, 0.72, 0.95, 1.0)
	fill_light.light_energy = 0.55
	fill_light.omni_range = 7.0
	add_child(fill_light)

	var floor := MeshInstance3D.new()
	floor.name = "CompanionPreviewFloor"
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(8.0, 8.0)
	floor.mesh = floor_mesh
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.035, 0.065, 0.095, 1.0)
	floor_material.metallic = 0.42
	floor_material.roughness = 0.34
	floor_material.emission_enabled = true
	floor_material.emission = Color(0.02, 0.11, 0.16, 1.0)
	floor_material.emission_energy_multiplier = 0.35
	floor.set_surface_override_material(0, floor_material)
	floor.position.y = -0.025
	add_child(floor)

	mayar = _create_companion({
		"name": "ميار",
		"gender": "female",
		"age": 32,
		"age_group": "adult",
		"job": "hunter",
		"world_id": "modern",
		"body_type": "athletic",
		"height_type": "average",
		"hair_style": "long",
		"hair_color": "black",
		"skin_tone": "olive",
		"eye_color": "brown",
		"face_shape": "balanced"
	}, Vector3(-0.72, 0.0, 0.0), "Mayar3D")
	if is_instance_valid(mayar):
		mayar.call("set_activity", "present")

	adam = _create_companion({
		"name": "آدم",
		"gender": "male",
		"age": 34,
		"age_group": "adult",
		"job": "power_tower",
		"world_id": "modern",
		"body_type": "muscular",
		"height_type": "tall",
		"hair_style": "short",
		"hair_color": "black",
		"facial_hair": "short_beard",
		"skin_tone": "olive",
		"eye_color": "brown",
		"face_shape": "balanced"
	}, Vector3(0.72, 0.0, 0.0), "Adam3D")
	if is_instance_valid(adam):
		adam.call("set_activity", "present")


func _create_companion(profile: Dictionary, world_position: Vector3, node_name: String) -> Node3D:
	var character := CHARACTER_MODEL_SCRIPT.new() as Node3D
	if character == null:
		push_error("SYSTEM companion preview: character model script did not create Node3D for " + node_name)
		return null
	character.name = node_name
	add_child(character)
	character.position = world_position
	character.scale = Vector3.ONE * 0.92
	character.call("configure", profile, 1 if str(profile.get("gender", "")) == "female" else 0)
	return character


func get_preview_status() -> Dictionary:
	var mayar_status: Dictionary = mayar.call("get_character_status") if is_instance_valid(mayar) else {}
	var adam_status: Dictionary = adam.call("get_character_status") if is_instance_valid(adam) else {}
	return {
		"companion_count": int(is_instance_valid(mayar)) + int(is_instance_valid(adam)),
		"mayar": mayar_status,
		"adam": adam_status,
		"has_camera": is_instance_valid(get_node_or_null("CompanionPreviewCamera"))
	}
