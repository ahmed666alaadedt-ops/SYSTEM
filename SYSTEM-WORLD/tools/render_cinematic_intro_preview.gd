extends SceneTree

const FPS := 30
const WORLD_MANAGER_SCRIPT = preload("res://tools/cinematic_preview_world_manager.gd")
const CHARACTER_MODEL_SCRIPT = preload("res://scripts/npc_character_model.gd")
const TOTAL_SEGMENTS := [
	{"id":"nen","world":0,"title":"حين تستيقظ الطاقة","caption":"قتال النين — إرادة تصنع المستحيل","outfit":"mythic","fight":true,"seconds":4.0,"camera":Vector3(0.0, 3.2, 8.0),"target":Vector3(0.0, 1.0, 0.0)},
	{"id":"weapons","world":1,"title":"صراع الفولاذ","caption":"السيوف والرماح والدروع التاريخية","outfit":"historical","fight":true,"seconds":4.0,"camera":Vector3(0.0, 3.2, 8.0),"target":Vector3(0.0, 1.0, 0.0)},
	{"id":"modern_combat","world":2,"title":"الحرب الحديثة","caption":"معدات معاصرة ومواجهات تكتيكية","outfit":"modern","fight":true,"seconds":4.0,"camera":Vector3(0.0, 3.2, -37.0),"target":Vector3(0.0, 1.0, -45.0)},
	{"id":"elements","world":0,"title":"قوة العناصر","caption":"النار والبرق والجليد وقوى الطبيعة","outfit":"mythic","fight":true,"seconds":4.0,"camera":Vector3(0.0, 3.5, 8.0),"target":Vector3(0.0, 1.0, 0.0)},
	{"id":"world_modern","world":2,"title":"العالم الحديث","caption":"مدن معاصرة وشوارع نابضة وحياة لا تتوقف","outfit":"modern","fight":false,"seconds":8.0,"camera":Vector3(0.0, 34.0, 48.0),"target":Vector3(0.0, 9.0, -45.0)},
	{"id":"world_historical","world":1,"title":"العالم التاريخي","caption":"بابل والحضارات القديمة ومعالمها العظيمة","outfit":"historical","fight":false,"seconds":8.0,"camera":Vector3(0.0, 40.0, 70.0),"target":Vector3(0.0, 8.0, 0.0)},
	{"id":"world_fantasy","world":0,"title":"العالم الخيالي","caption":"جبال وقلاع وغابات وبلورات سحرية","outfit":"mythic","fight":false,"seconds":8.0,"camera":Vector3(0.0, 42.0, 72.0),"target":Vector3(0.0, 8.0, 0.0)},
	{"id":"world_greed","world":3,"title":"جزيرة الطمع","caption":"مملكة عائمة واختبارات وأسرار نادرة","outfit":"greed_island","fight":false,"seconds":8.0,"camera":Vector3(0.0, 42.0, 36.0),"target":Vector3(0.0, 7.0, -45.0)}
]

var _stage_root: Node3D
var _world_manager: Node
var _camera: Camera3D
var _player_actor: Node3D
var _rival_actor: Node3D
var _overlay: CanvasLayer
var _background: ColorRect
var _title: Label
var _caption: Label
var _logo: Label
var _crest: TextureRect
var _frame_index := 0
var _output_dir := ""
var _shot_target := Vector3.ZERO

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	print("SYSTEM INTRO RENDER: boot — 56 second live-world cinematic preview")
	root.size = Vector2i(1920, 1080)
	print("SYSTEM INTRO RENDER: native 1920x1080 at 30 FPS")
	Engine.max_fps = FPS
	_output_dir = OS.get_environment("SYSTEM_INTRO_RENDER_DIR")
	if _output_dir.is_empty():
		_output_dir = OS.get_user_data_dir().path_join("system_intro_preview_frames")
	DirAccess.make_dir_recursive_absolute(_output_dir)

	_stage_root = Node3D.new()
	_stage_root.name = "SYSTEMCinematicPreviewStage"
	root.add_child(_stage_root)

	_build_environment()
	_world_manager = WORLD_MANAGER_SCRIPT.new()
	_world_manager.name = "WorldManager"
	_stage_root.add_child(_world_manager)
	for frame in range(12):
		await process_frame
	print("SYSTEM INTRO RENDER: canonical WorldManager ready")

	_player_actor = CHARACTER_MODEL_SCRIPT.new() as Node3D
	_player_actor.name = "SYSTEMIntroPlayerSharedModel"
	_stage_root.add_child(_player_actor)
	_player_actor.call("configure", {
		"name":"SYSTEMIntroPlayer",
		"gender":"male",
		"age":25,
		"age_group":"adult",
		"body_type":"athletic",
		"height_type":"average",
		"skin_tone":"olive",
		"hair_style":"short",
		"hair_color":"black",
		"eye_color":"brown",
		"job":"hunter",
		"world_id":"modern",
		"is_player_character":true
	}, 0)

	_rival_actor = CHARACTER_MODEL_SCRIPT.new() as Node3D
	_rival_actor.name = "SYSTEMIntroRivalSharedModel"
	_stage_root.add_child(_rival_actor)
	_rival_actor.call("configure", {
		"name":"SYSTEMIntroRival",
		"gender":"female",
		"age":26,
		"age_group":"adult",
		"body_type":"athletic",
		"height_type":"average",
		"skin_tone":"warm",
		"hair_style":"long",
		"hair_color":"black",
		"eye_color":"brown",
		"job":"hunter",
		"world_id":"modern",
		"is_player_character":true
	}, 2)

	_camera = Camera3D.new()
	_camera.name = "SYSTEMIntroRenderCamera"
	_camera.fov = 42.0
	_camera.near = 0.05
	_camera.far = 1200.0
	_stage_root.add_child(_camera)
	_camera.current = true

	_build_overlay()
	print("SYSTEM INTRO RENDER: shared character models ready")
	await _render_logo("XSX", "A NEW WORLD AWAKENS", 4.0)

	for segment in TOTAL_SEGMENTS:
		print("SYSTEM INTRO RENDER: segment start ", segment.id)
		await _prepare_segment(segment)
		await _render_segment(segment)
		print("SYSTEM INTRO RENDER: segment complete ", segment.id, " frames=", _frame_index)

	await _render_logo("SYSTEM\nWORLD", "الإنسان نحو الارتقاء", 4.0)
	print("SYSTEM CINEMATIC PREVIEW RENDER PASS: ", _frame_index, " frames saved to ", _output_dir)
	quit(0)

func _build_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.025, 0.055, 0.12)
	sky_material.sky_horizon_color = Color(0.62, 0.39, 0.25)
	sky_material.ground_bottom_color = Color(0.025, 0.03, 0.045)
	sky_material.ground_horizon_color = Color(0.16, 0.18, 0.22)
	sky_material.sun_angle_max = 18.0
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.56, 0.62, 0.78)
	environment.ambient_light_energy = 0.82
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.28
	environment.glow_strength = 0.65
	world_environment.environment = environment
	_stage_root.add_child(world_environment)

	var key_light := DirectionalLight3D.new()
	key_light.name = "CinematicKeyLight"
	key_light.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	key_light.light_color = Color(1.0, 0.84, 0.68)
	key_light.light_energy = 1.55
	key_light.shadow_enabled = true
	_stage_root.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.name = "CinematicCoolRim"
	rim_light.rotation_degrees = Vector3(-18.0, 148.0, 0.0)
	rim_light.light_color = Color(0.32, 0.56, 1.0)
	rim_light.light_energy = 0.72
	_stage_root.add_child(rim_light)

func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "SYSTEMIntroRenderOverlay"
	_overlay.layer = 120
	_stage_root.add_child(_overlay)

	var root_control := Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(root_control)

	_background = ColorRect.new()
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.color = Color.BLACK
	root_control.add_child(_background)

	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.position = Vector2(-780, 123)
	_title.size = Vector2(1560, 108)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 63)
	_title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.64))
	root_control.add_child(_title)

	_caption = Label.new()
	_caption.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_caption.position = Vector2(-780, 225)
	_caption.size = Vector2(1560, 81)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 36)
	_caption.add_theme_color_override("font_color", Color(0.9, 0.88, 0.82))
	root_control.add_child(_caption)

	_logo = Label.new()
	_logo.set_anchors_preset(Control.PRESET_CENTER)
	_logo.position = Vector2(-630, -210)
	_logo.size = Vector2(1260, 420)
	_logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_logo.add_theme_font_size_override("font_size", 168)
	_logo.add_theme_color_override("font_color", Color(0.92, 0.72, 0.38))
	_logo.add_theme_color_override("font_shadow_color", Color(0.62, 0.12, 0.06, 0.85))
	_logo.add_theme_constant_override("shadow_offset_y", 7)
	root_control.add_child(_logo)

	_crest = TextureRect.new()
	_crest.name = "ApprovedXSXCrest"
	_crest.texture = load("res://assets/system_world_icon.svg") as Texture2D
	_crest.set_anchors_preset(Control.PRESET_CENTER)
	_crest.position = Vector2(-285, -285)
	_crest.size = Vector2(570, 570)
	_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crest.hide()
	root_control.add_child(_crest)

	var frame_top := ColorRect.new()
	frame_top.color = Color(0.006, 0.006, 0.009, 0.98)
	frame_top.anchor_right = 1.0
	frame_top.offset_bottom = 81
	frame_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(frame_top)

	var frame_bottom := ColorRect.new()
	frame_bottom.color = Color(0.006, 0.006, 0.009, 0.98)
	frame_bottom.anchor_top = 1.0
	frame_bottom.anchor_right = 1.0
	frame_bottom.offset_top = -81
	frame_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(frame_bottom)

func _render_logo(text_value: String, caption_value: String, duration: float) -> void:
	_background.color = Color(0.008, 0.007, 0.012, 1.0)
	_background.modulate.a = 1.0
	_title.text = "كل العوالم تبدأ من هنا" if text_value.begins_with("SYSTEM") else "بوابة إلى عوالم لا تنتهي"
	_caption.text = caption_value
	_logo.text = text_value
	var show_crest := text_value == "XSX"
	if is_instance_valid(_crest):
		_crest.visible = show_crest
	_logo.visible = not show_crest
	_title.show()
	_caption.show()
	var total := int(duration * FPS)
	for frame in range(total):
		var pulse := 1.0 + sin(float(frame) / FPS * 1.2) * 0.018
		if show_crest and is_instance_valid(_crest):
			_crest.scale = Vector2.ONE * pulse
		else:
			_logo.scale = Vector2.ONE * pulse
		await _capture_frame()

func _measure_world_bounds(world_root: Node3D) -> AABB:
	var bounds := AABB()
	var has_bounds := false
	var meshes := world_root.find_children("*", "MeshInstance3D", true, false)
	for item in meshes:
		var mesh_instance := item as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var local_bounds := mesh_instance.get_aabb()
		for corner_index in range(8):
			var world_point: Vector3 = mesh_instance.global_transform * local_bounds.get_endpoint(corner_index)
			if not has_bounds:
				bounds = AABB(world_point, Vector3.ZERO)
				has_bounds = true
			else:
				bounds = bounds.expand(world_point)
	return bounds

func _prepare_segment(segment: Dictionary) -> void:
	var world_id := int(segment.world)
	_world_manager.call("switch_world", world_id)
	for frame in range(18):
		await process_frame
	var active_root := _world_manager.call("get_active_world") as Node3D
	if active_root == null:
		_fail("A world root was not initialized for " + str(segment.id))
		return
	if _player_actor.get_parent() != active_root:
		_player_actor.reparent(active_root, false)
	if _rival_actor.get_parent() != active_root:
		_rival_actor.reparent(active_root, false)

	var is_fight := bool(segment.fight)
	var target: Vector3 = segment.target
	var camera_position: Vector3 = segment.camera
	if is_fight:
		var fight_z := -45.0 if world_id == 2 else 0.0
		_player_actor.position = Vector3(-1.28, 0.0, fight_z)
		_rival_actor.position = Vector3(1.28, 0.0, fight_z)
		_player_actor.rotation.y = -PI * 0.5
		_rival_actor.rotation.y = PI * 0.5
		_rival_actor.visible = true
		_player_actor.call("set_outfit", str(segment.outfit), 0)
		_player_actor.call("set_activity", "attack")
		_rival_actor.call("set_outfit", str(segment.outfit), 2)
		_rival_actor.call("set_activity", "defend")
		target = Vector3(0.0, 1.0, fight_z)
		camera_position = Vector3(0.0, 3.2, fight_z + 8.0)
	else:
		_player_actor.position = Vector3(0.0, 0.0, -45.0 if world_id == 3 else 0.0)
		_player_actor.rotation.y = 0.0
		_player_actor.call("set_outfit", str(segment.outfit), 0)
		_player_actor.call("set_activity", "walk")
		_rival_actor.visible = false
		var bounds := _measure_world_bounds(active_root)
		if bounds.size.length() > 0.1:
			var center := bounds.get_center()
			var span := maxf(bounds.size.x, bounds.size.z)
			var distance := clampf(span * 0.72, 58.0, 250.0)
			target = center + Vector3(0.0, bounds.size.y * 0.06, 0.0)
			camera_position = target + Vector3(distance * 0.62, maxf(bounds.size.y * 0.42, 24.0), distance)
			print("SYSTEM INTRO RENDER: world bounds ", segment.id, " center=", center, " size=", bounds.size)
		else:
			push_warning("SYSTEM INTRO RENDER: no mesh bounds found for " + str(segment.id))

	_shot_target = target
	_camera.global_position = camera_position
	_camera.look_at(_shot_target, Vector3.UP)
	_camera.current = true
	_background.modulate.a = 0.0
	_logo.hide()
	if is_instance_valid(_crest):
		_crest.hide()
	_title.text = str(segment.title)
	_caption.text = str(segment.caption)
	_title.show()
	_caption.show()

func _render_segment(segment: Dictionary) -> void:
	var total := int(float(segment.seconds) * FPS)
	var camera_origin := _camera.global_position
	var camera_offset := camera_origin - _shot_target
	for frame in range(total):
		var t := float(frame) / maxf(1.0, float(total - 1))
		var orbit_angle := lerpf(-0.075, 0.075, t)
		var drifted_offset := camera_offset.rotated(Vector3.UP, orbit_angle)
		var crane := sin(t * PI) * 1.8
		_camera.global_position = _shot_target + drifted_offset + Vector3(0.0, crane, 0.0)
		_camera.look_at(_shot_target + Vector3(0.0, sin(t * PI) * 0.6, 0.0), Vector3.UP)
		if bool(segment.fight):
			_player_actor.position.x = -1.28 + sin(t * TAU) * 0.22
			_rival_actor.position.x = 1.28 - sin(t * TAU) * 0.22
			if frame == total / 2:
				_player_actor.call("set_activity", "defend")
				_rival_actor.call("set_activity", "attack")
		await _capture_frame()

func _capture_frame() -> void:
	await process_frame
	var image := root.get_texture().get_image()
	if image.is_empty():
		_fail("The render viewport returned an empty frame.")
		return
	if image.get_width() != 1920 or image.get_height() != 1080:
		_fail("The cinematic capture is not native 1920x1080.")
		return
	var frame_path := _output_dir.path_join("frame_%05d.png" % _frame_index)
	var error := image.save_png(frame_path)
	if error != OK:
		_fail("Could not save cinematic frame " + str(_frame_index))
		return
	_frame_index += 1
	if _frame_index % 48 == 0:
		print("SYSTEM INTRO RENDER: captured frames=", _frame_index)

func _fail(message: String) -> void:
	push_error("SYSTEM CINEMATIC PREVIEW FAIL: " + message)
	quit(1)
