extends Node3D
class_name SYSTEMNPCCharacterShowcase

## Review stage for NPCs built from the same Adam/Mayar master rigs as players.
const NPC_MODEL_SCRIPT := preload("res://scripts/npc_character_model.gd")

var characters: Array[Node3D] = []
var guide_characters: Array[Node3D] = []
var _turning := true
var initial_guide_focus := "both"
var selected_guide := "both"

const ROSTER: Array[Dictionary] = [
	{"world_id":"modern","name":"Resident 01","gender":"male","age":28,"age_group":"adult","body_type":"athletic","height_type":"average","skin_tone":"olive","hair_style":"fade","hair_color":"black","eye_color":"brown","face":"sharp","job":"civilian"},
	{"world_id":"modern","name":"Resident 02","gender":"female","age":27,"age_group":"adult","body_type":"athletic","height_type":"average","skin_tone":"tan","hair_style":"long","hair_color":"brown","eye_color":"hazel","face":"soft","job":"civilian"},
	{"world_id":"historical","name":"Resident 03","gender":"male","age":68,"age_group":"elder","body_type":"heavy","height_type":"short","skin_tone":"dark","hair_style":"short","hair_color":"gray","eye_color":"brown","face":"long","job":"civilian"},
	{"world_id":"historical","name":"Resident 04","gender":"female","age":66,"age_group":"elder","body_type":"average","height_type":"short","skin_tone":"fair","hair_style":"bob","hair_color":"silver","eye_color":"blue","face":"round","job":"civilian"},
	{"world_id":"fantasy","name":"Resident 05","gender":"male","age":15,"age_group":"child","body_type":"slim","height_type":"short","skin_tone":"tan","hair_style":"curly","hair_color":"black","eye_color":"brown","face":"round","job":"civilian"},
	{"world_id":"fantasy","name":"Resident 06","gender":"female","age":13,"age_group":"child","body_type":"slim","height_type":"short","skin_tone":"olive","hair_style":"ponytail","hair_color":"brown","eye_color":"green","face":"soft","job":"civilian"},
	{"world_id":"greed_island","name":"Resident 07","gender":"male","age":32,"age_group":"adult","body_type":"muscular","height_type":"tall","skin_tone":"dark","hair_style":"short","hair_color":"black","eye_color":"brown","face":"broad","job":"civilian"},
	{"world_id":"greed_island","name":"Resident 08","gender":"female","age":29,"age_group":"adult","body_type":"curvy","height_type":"average","skin_tone":"olive","hair_style":"braided","hair_color":"black","eye_color":"gray","face":"soft","job":"civilian"}
]

const WORLD_ROWS := [
	{"id":"modern","label":"العالم الحديث","z":4.5,"color":Color(0.20,0.78,0.95)},
	{"id":"historical","label":"العالم التاريخي","z":1.5,"color":Color(0.91,0.67,0.32)},
	{"id":"fantasy","label":"العالم الخيالي","z":-1.5,"color":Color(0.69,0.52,1.0)},
	{"id":"greed_island","label":"جزيرة الطمع","z":-4.5,"color":Color(0.30,0.85,0.62)}
]

func _ready() -> void:
	_build_environment()
	_build_stage()
	_build_roster()
	_build_guides()
	set_guide_focus(initial_guide_focus)
	print("SYSTEM NPC SHOWCASE READY: ", characters.size(), " NPCs plus ", guide_characters.size(), " guides; focus=", selected_guide)

func _build_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.018,0.032,0.058)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.68,0.76,0.90)
	environment.ambient_light_energy = 0.9
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	add_child(world_environment)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38,-28,0)
	key.light_energy = 1.35
	key.shadow_enabled = true
	add_child(key)

	var fill := OmniLight3D.new()
	fill.position = Vector3(0,5,7)
	fill.light_color = Color(0.38,0.68,1.0)
	fill.light_energy = 1.5
	fill.omni_range = 22.0
	add_child(fill)

	var camera := Camera3D.new()
	camera.name = "NPCShowcaseCamera"
	camera.position = Vector3(0,4.8,15.8)
	camera.fov = 58.0
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0,1.2,5.4),Vector3.UP)

func _build_stage() -> void:
	var floor := MeshInstance3D.new()
	floor.name = "NPCShowcaseFloor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(15,18)
	floor.mesh = plane
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.035,0.055,0.085)
	floor_material.metallic = 0.32
	floor_material.roughness = 0.38
	floor.material_override = floor_material
	floor.position.y = -0.04
	add_child(floor)

	for row in WORLD_ROWS:
		var platform := MeshInstance3D.new()
		var ring := CylinderMesh.new()
		ring.top_radius = 1.55
		ring.bottom_radius = 1.55
		ring.height = 0.055
		platform.mesh = ring
		var material := StandardMaterial3D.new()
		material.albedo_color = row.color
		material.emission_enabled = true
		material.emission = row.color * 0.12
		platform.material_override = material
		platform.position = Vector3(0,0.015,float(row.z))
		add_child(platform)

		var label := Label3D.new()
		label.text = str(row.label)
		label.font_size = 34
		label.pixel_size = 0.007
		label.modulate = row.color
		label.position = Vector3(0,2.75,float(row.z)-0.55)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(label)

func _build_roster() -> void:
	for index in range(ROSTER.size()):
		var profile: Dictionary = ROSTER[index].duplicate(true)
		var row_index := int(index / 2)
		var column_index := index % 2
		var character := NPC_MODEL_SCRIPT.new() as Node3D
		if character == null:
			push_error("SYSTEM NPC SHOWCASE: failed to instantiate model loader for " + str(profile.name))
			continue
		character.name = "NPCShowcase_" + str(index + 1).pad_zeros(2)
		add_child(character)
		character.position = Vector3(-1.65 if column_index == 0 else 1.65,0.0,float(WORLD_ROWS[row_index].z))
		character.call("configure",profile,index)
		character.call("set_activity","idle")
		characters.append(character)


func _build_guides() -> void:
	var guide_profiles := [
		{"name":"ميار","gender":"female","age":32,"age_group":"adult","body_type":"athletic","height_type":"average","skin_tone":"olive","hair_style":"long","hair_color":"black","eye_color":"brown","face":"balanced","job":"hunter","world_id":"modern"},
		{"name":"آدم","gender":"male","age":34,"age_group":"adult","body_type":"muscular","height_type":"tall","skin_tone":"olive","hair_style":"short","hair_color":"black","eye_color":"brown","face":"balanced","job":"power_tower","world_id":"modern"}
	]
	for index in range(guide_profiles.size()):
		var profile: Dictionary = guide_profiles[index]
		var guide := NPC_MODEL_SCRIPT.new() as Node3D
		if guide == null:
			push_error("SYSTEM NPC SHOWCASE: failed to create guide " + str(profile.get("name","")))
			continue
		guide.name = "Guide_" + str(profile.get("name",""))
		add_child(guide)
		guide.position = Vector3(-1.25 if index == 0 else 1.25,0.0,7.0)
		guide.scale = Vector3.ONE * 0.9
		guide.call("configure",profile,index)
		guide.call("set_activity","idle")
		guide_characters.append(guide)

func set_guide_focus(guide_id: String) -> void:
	selected_guide = guide_id if guide_id in ["miyar", "adam"] else "both"
	for index in range(guide_characters.size()):
		var guide := guide_characters[index]
		if not is_instance_valid(guide):
			continue
		var is_selected := selected_guide == "both" or (selected_guide == "miyar" and index == 0) or (selected_guide == "adam" and index == 1)
		if selected_guide == "both":
			guide.position = Vector3(-1.25 if index == 0 else 1.25, 0.0, 7.0)
			guide.scale = Vector3.ONE * 0.9
		else:
			guide.position = (Vector3(-0.85 if index == 0 else 0.85, 0.0, 7.0) if is_selected else Vector3(3.2 if index == 0 else -3.2, 0.0, 5.8))
			guide.scale = Vector3.ONE * (1.12 if is_selected else 0.55)
		guide.visible = true
		guide.set_meta("system_selected_guide", is_selected)
	print("SYSTEM GUIDE FOCUS: ", selected_guide)

func _process(delta: float) -> void:
	if _turning:
		for character in characters + guide_characters:
			if is_instance_valid(character):
				character.rotate_y(delta * 0.12)

func get_showcase_status() -> Dictionary:
	var male_count := 0
	var female_count := 0
	for character in characters:
		var profile: Dictionary = character.get("appearance_profile")
		if str(profile.get("gender","")) == "female":
			female_count += 1
		else:
			male_count += 1
	return {"npc_count":characters.size(),"guide_count":guide_characters.size(),"male_count":male_count,"female_count":female_count,"world_count":WORLD_ROWS.size()}
