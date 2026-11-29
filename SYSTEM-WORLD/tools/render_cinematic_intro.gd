extends SceneTree
const OUTPUT_DIR := "/tmp/system-cinematic-render"
const FPS := 30
const WIDTH := 1280
const HEIGHT := 720
const LOGO_SECONDS := 4
const WORLD_SECONDS := 10
const COMBAT_SECONDS := 8
var frame_index := 0
var main_scene: Node3D
var world_manager: Node
var camera: Camera3D

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(WIDTH, HEIGHT)
	DirAccess.make_dir_recursive_absolute(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(OUTPUT_DIR.path_join("frames"))
	var packed := load("res://MainScene.tscn") as PackedScene
	if packed == null:
		_fail("Canonical MainScene.tscn could not be loaded.")
		return
	main_scene = packed.instantiate() as Node3D
	if main_scene == null:
		_fail("Canonical main scene did not instantiate as Node3D.")
		return
	root.add_child(main_scene)
	for _index in range(90):
		await process_frame
	world_manager = main_scene.get("world_manager") as Node
	if world_manager == null:
		_fail("main.gd did not initialize WorldManager.")
		return
	_hide_game_hud_and_player()
	await _render_logo("SYSTEM", LOGO_SECONDS, false)
	var shots := [
		{"id": 2, "name": "MODERN WORLD", "target": Vector3.ZERO, "distance": 170.0, "height": 68.0},
		{"id": 1, "name": "HISTORICAL WORLD", "target": Vector3(0.0, 10.0, 0.0), "distance": 105.0, "height": 48.0},
		{"id": 0, "name": "FANTASY WORLD", "target": Vector3(65.0, 12.0, -45.0), "distance": 112.0, "height": 52.0},
		{"id": 3, "name": "GREED ISLAND", "target": Vector3(0.0, 12.0, -45.0), "distance": 148.0, "height": 62.0}
	]
	for shot in shots:
		await _render_world_shot(shot)
	await _render_combat(COMBAT_SECONDS)
	await _render_logo("XSX", LOGO_SECONDS, true)
	print("SYSTEM CINEMATIC RENDER PASS: frames=", frame_index, " fps=", FPS,
		" size=", WIDTH, "x", HEIGHT, " duration_seconds=", float(frame_index) / float(FPS))
	quit(0)

func _hide_game_hud_and_player() -> void:
	for layer in main_scene.get_children():
		if layer is CanvasLayer:
			(layer as CanvasLayer).visible = false
	var player := main_scene.get("player") as Node3D
	if is_instance_valid(player):
		player.visible = false
		var player_camera := player.find_child("Camera3D", true, false) as Camera3D
		if player_camera != null:
			player_camera.current = false

func _render_logo(wordmark: String, duration: int, closing: bool) -> void:
	var stage := Node3D.new()
	stage.name = "SYSTEMCinematicLogoStage"
	main_scene.add_child(stage)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.008, 0.012, 0.028)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.48, 0.52, 0.66)
	environment.ambient_light_energy = 0.72
	environment.glow_enabled = true
	environment.glow_intensity = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	stage.add_child(world_environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-28.0, -24.0, 0.0)
	light.light_color = Color(1.0, 0.72, 0.34)
	light.light_energy = 2.0
	light.shadow_enabled = true
	stage.add_child(light)
	camera = Camera3D.new()
	camera.name = "CinematicLogoCamera"
	camera.position = Vector3(0.0, 0.0, 18.0)
	camera.fov = 42.0
	stage.add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	var emblem := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 2.55
	ring.outer_radius = 2.72
	ring.rings = 48
	ring.ring_segments = 12
	emblem.mesh = ring
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.92, 0.62, 0.20)
	gold.metallic = 0.88
	gold.roughness = 0.2
	gold.emission_enabled = true
	gold.emission = Color(0.42, 0.19, 0.035)
	gold.emission_energy_multiplier = 0.7
	emblem.material_override = gold
	stage.add_child(emblem)
	var title := Label3D.new()
	title.text = wordmark
	title.font_size = 116 if closing else 92
	title.pixel_size = 0.018
	title.modulate = Color(1.0, 0.79, 0.38)
	title.outline_size = 12
	title.outline_modulate = Color(0.08, 0.035, 0.012, 1.0)
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.no_depth_test = true
	stage.add_child(title)
	var subtitle := Label3D.new()
	subtitle.text = "SYSTEM WORLD" if not closing else "THE WORLD IS YOURS"
	subtitle.font_size = 25
	subtitle.pixel_size = 0.012
	subtitle.modulate = Color(0.70, 0.82, 1.0)
	subtitle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	subtitle.no_depth_test = true
	subtitle.position = Vector3(0.0, -1.55, 0.0)
	stage.add_child(subtitle)
	for frame in range(duration * FPS):
		var progress := float(frame) / float(maxi(1, duration * FPS - 1))
		camera.position = Vector3(sin(progress * TAU * 0.12) * 1.3,
			cos(progress * TAU * 0.18) * 0.35, 18.0 - progress * 1.2)
		camera.look_at(Vector3.ZERO)
		emblem.rotation.z = progress * TAU * 0.12
		title.scale = Vector3.ONE * (0.94 + 0.06 * minf(progress * 3.0, 1.0))
		var frame_saved := await _capture_frame()
		if not frame_saved:
			return
	stage.queue_free()
	await process_frame

func _render_world_shot(shot: Dictionary) -> void:
	var world_id := int(shot["id"])
	world_manager.call("switch_world", world_id)
	for _index in range(30):
		await process_frame
	var world_root := world_manager.call("get_world_root", world_id) as Node3D
	if world_root == null:
		_fail("World root is missing for " + str(shot["name"]))
		return
	var target: Vector3 = shot["target"]
	if world_id == 2:
		var baghdad := world_root.find_child("DetailedCity_Baghdad", true, false) as Node3D
		if baghdad != null:
			target = baghdad.position + Vector3(0.0, 16.0, 0.0)
	if world_id == 1:
		var historical := world_root.find_child("HistoricalCivilizationsEnvironment", true, false) as Node3D
		if historical != null:
			target = historical.position + Vector3(0.0, 10.0, 0.0)
	if world_id == 0:
		var fantasy := world_root.find_child("FantasyWorldEnvironment", true, false) as Node3D
		if fantasy != null:
			target = fantasy.position + Vector3(65.0, 12.0, -45.0)
	if world_id == 3:
		var island := world_root.find_child("GreedIslandEnvironment", true, false) as Node3D
		if island != null:
			target = island.position + Vector3(0.0, 12.0, -45.0)
	camera = Camera3D.new()
	camera.name = "SYSTEMCinematicWorldCamera"
	camera.fov = 52.0
	world_root.add_child(camera)
	camera.make_current()
	var title := Label3D.new()
	title.text = str(shot["name"])
	title.font_size = 46
	title.pixel_size = 0.012
	title.modulate = Color(0.88, 0.91, 1.0)
	title.outline_size = 8
	title.outline_modulate = Color(0.015, 0.02, 0.04, 1.0)
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.no_depth_test = true
	title.position = Vector3(-5.0, -3.0, -12.0)
	camera.add_child(title)
	var distance := float(shot["distance"])
	var height := float(shot["height"])
	for frame in range(WORLD_SECONDS * FPS):
		var progress := float(frame) / float(maxi(1, WORLD_SECONDS * FPS - 1))
		var angle := -0.92 + progress * 1.58
		var radius := lerpf(distance, distance * 0.66, progress)
		var look_target := target + Vector3(0.0, 4.0 + sin(progress * PI) * 3.0, 0.0)
		camera.position = target + Vector3(cos(angle) * radius,
			height + sin(progress * PI) * 8.0, sin(angle) * radius)
		camera.look_at(look_target)
		var frame_saved := await _capture_frame()
		if not frame_saved:
			return
	camera.queue_free()
	await process_frame

func _render_combat(duration: int) -> void:
	var arena := Node3D.new()
	arena.name = "SYSTEMCinematicCombatArena"
	main_scene.add_child(arena)
	var floor := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(28.0, 28.0)
	floor.mesh = floor_mesh
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.025, 0.035, 0.055)
	floor_material.metallic = 0.72
	floor_material.roughness = 0.32
	floor.material_override = floor_material
	arena.add_child(floor)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	key_light.light_color = Color(0.55, 0.72, 1.0)
	key_light.light_energy = 2.2
	arena.add_child(key_light)
	camera = Camera3D.new()
	camera.position = Vector3(0.0, 5.2, 12.5)
	camera.fov = 48.0
	arena.add_child(camera)
	camera.look_at(Vector3(0.0, 1.0, 0.0))
	camera.make_current()
	var character_script = load("res://scripts/npc_character_model.gd")
	if character_script == null:
		_fail("The canonical rigged character model script is unavailable.")
		return
	var fighter_a := character_script.new() as Node3D
	var fighter_b := character_script.new() as Node3D
	arena.add_child(fighter_a)
	arena.add_child(fighter_b)
	fighter_a.call("configure", {"name": "CinematicHero", "gender": "male", "age": 30,
		"job": "hunter", "world_id": "modern", "is_player_character": true}, 0)
	fighter_b.call("configure", {"name": "CinematicRival", "gender": "female", "age": 28,
		"job": "hunter", "world_id": "modern", "is_player_character": true}, 1)
	fighter_a.position = Vector3(-1.8, 0.0, 0.0)
	fighter_b.position = Vector3(1.8, 0.0, 0.0)
	fighter_a.call("set_activity", "attack")
	fighter_b.call("set_activity", "attack")
	var sword_material := StandardMaterial3D.new()
	sword_material.albedo_color = Color(0.62, 0.78, 0.92)
	sword_material.metallic = 0.92
	sword_material.roughness = 0.16
	sword_material.emission_enabled = true
	sword_material.emission = Color(0.08, 0.2, 0.42)
	sword_material.emission_energy_multiplier = 0.8
	var sword_a := _make_cinematic_sword(fighter_a, sword_material)
	var sword_b := _make_cinematic_sword(fighter_b, sword_material)
	var clash := MeshInstance3D.new()
	var clash_mesh := SphereMesh.new()
	clash_mesh.radius = 0.32
	clash_mesh.height = 0.64
	clash.mesh = clash_mesh
	var clash_material := StandardMaterial3D.new()
	clash_material.albedo_color = Color(0.35, 0.8, 1.0)
	clash_material.emission_enabled = true
	clash_material.emission = Color(0.12, 0.62, 1.0)
	clash_material.emission_energy_multiplier = 3.0
	clash.material_override = clash_material
	arena.add_child(clash)
	for frame in range(duration * FPS):
		var t := float(frame) / float(FPS)
		var beat := sin(t * 8.0)
		fighter_a.position = Vector3(-1.8 + maxf(0.0, beat) * 0.85, 0.0, 0.0)
		fighter_b.position = Vector3(1.8 - maxf(0.0, beat) * 0.85, 0.0, 0.0)
		fighter_a.look_at(Vector3(fighter_b.position.x, 0.0, fighter_b.position.z), Vector3.UP)
		fighter_b.look_at(Vector3(fighter_a.position.x, 0.0, fighter_a.position.z), Vector3.UP)
		sword_a.rotation.z = sin(t * 9.0) * 0.62
		sword_b.rotation.z = -sin(t * 9.0 + 1.2) * 0.62
		clash.position = Vector3(0.0, 1.25 + absf(beat) * 0.42, -0.7)
		clash.scale = Vector3.ONE * (0.25 + absf(beat) * 0.9)
		clash.visible = absf(beat) > 0.62
		camera.position = Vector3(sin(t * 0.34) * 1.2, 5.2, 12.5 - sin(t * 0.2) * 1.1)
		camera.look_at(Vector3(0.0, 1.1, 0.0))
		var frame_saved := await _capture_frame()
		if not frame_saved:
			return
	arena.queue_free()
	await process_frame

func _make_cinematic_sword(parent: Node3D, material: Material) -> MeshInstance3D:
	var sword := MeshInstance3D.new()
	sword.name = "CinematicSwordProp"
	var blade := CapsuleMesh.new()
	blade.radius = 0.055
	blade.height = 1.35
	sword.mesh = blade
	sword.material_override = material
	sword.position = Vector3(0.0, 1.15, -0.55)
	sword.rotation_degrees.x = 90.0
	parent.add_child(sword)
	return sword

func _capture_frame() -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("Godot returned an empty rendered frame.")
		return false
	var path := OUTPUT_DIR.path_join("frames").path_join("frame_%06d.png" % frame_index)
	var error := image.save_png(path)
	if error != OK:
		_fail("Could not save rendered frame %s (error %d)." % [path, error])
		return false
	frame_index += 1
	if frame_index % 120 == 0:
		print("SYSTEM CINEMATIC: captured ", frame_index, " frames.")
	return true

func _fail(message: String) -> void:
	push_error("SYSTEM CINEMATIC RENDER FAIL: " + message)
	quit(1)
