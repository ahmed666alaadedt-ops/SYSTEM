extends CanvasLayer
class_name SYSTEMOpeningExperience

## A real-time, animated opening sequence and cinematic world-selection front end.
## It is intentionally an overlay: existing world systems and scenes remain intact.

const CHARACTER_MODEL_SCRIPT = preload("res://scripts/npc_character_model.gd")

const WORLD_DATA := [
	{"id":"modern","name":"العالم الحديث","subtitle":"مدن نابضة وصراعات معاصرة","accent":Color(0.78,0.48,0.24),"base":Color(0.055,0.045,0.04)},
	{"id":"historical","name":"العالم التاريخي","subtitle":"حضارات وأسرار من الماضي","accent":Color(0.82,0.67,0.38),"base":Color(0.09,0.055,0.035)},
	{"id":"fantasy","name":"العالم الخيالي","subtitle":"سحر وعناصر ووحوش أسطورية","accent":Color(0.46,0.72,0.48),"base":Color(0.025,0.075,0.055)},
	{"id":"greed_island","name":"جزيرة الطمع","subtitle":"جزيرة الاختبار والمغامرة","accent":Color(0.68,0.42,0.78),"base":Color(0.065,0.035,0.09)}
]
const WORLD_EXPLANATIONS := [
	"هذا هو العالم الحديث: مدن ضخمة وشوارع مزدحمة، حياة يومية، تقنيات متطورة، ومواجهات بأسلحة ومعدات معاصرة. هنا تبدأ رحلتك بين المدن والمهام.",
	"وهنا العالم التاريخي: حضارات قديمة ومدن أثرية وقصور ومعابد وأسرار من الماضي. ستكتشف آثاراً وتواجه تحديات بأسلحة ودروع مستوحاة من العصور القديمة.",
	"أما العالم الخيالي، فهو عالم السحر والعناصر والمخلوقات الأسطورية. ستواجه وحوشاً قوية، وتتعلم قدرات خارقة، وتستكشف أماكن لا تخضع لقوانين عالمنا.",
	"وهذه جزيرة الطمع: جزيرة مليئة بالاختبارات والألغاز والمخاطر والفرص النادرة. الاستكشاف والذكاء والشجاعة هي طريقك لاكتشاف أسرارها."
]
const INTRO_BEATS := [
	{"title":"XSX","caption":"A NEW WORLD AWAKENS","kind":"opening_logo","color":Color(0.82,0.66,0.38)},
	{"title":"حين تستيقظ الطاقة","caption":"قتال النين — إرادة تصنع المستحيل","kind":"nen","color":Color(0.75,0.38,0.92)},
	{"title":"صراع الفولاذ","caption":"السيوف والرماح والأسلحة القتالية","kind":"weapons","color":Color(0.88,0.68,0.34)},
	{"title":"قوة العناصر","caption":"النار والبرق والجليد وقوى الطبيعة","kind":"elements","color":Color(0.32,0.72,0.88)},
	{"title":"الحرب الحديثة","caption":"أسلحة نارية ومواجهات تكتيكية","kind":"modern","color":Color(0.78,0.34,0.28)},
	{"title":"ما وراء البوابات","caption":"أربعة عوالم… وأسرار لا تنتهي","kind":"worlds","color":Color(0.82,0.68,0.4)},
	{"title":"العالم الحديث","caption":"مدينة معاصرة… حيث تبدأ الحكاية","kind":"world_modern","color":Color(0.78,0.48,0.24)},
	{"title":"العالم التاريخي","caption":"حضارات عريقة وأسرار مطمورة","kind":"world_historical","color":Color(0.82,0.67,0.38)},
	{"title":"العالم الخيالي","caption":"سحر وعناصر ووحوش من الأساطير","kind":"world_fantasy","color":Color(0.35,0.7,0.43)},
	{"title":"جزيرة الطمع","caption":"جزيرة غامضة تختبر شجاعة الصياد","kind":"world_greed","color":Color(0.68,0.42,0.78)}
]

var _root: Control
var _backdrop: ColorRect
var _glow: ColorRect
var _title: Label
var _caption: Label
var _logo: Label
var _skip_button: Button
var _menu: Control
var _world_buttons: Array[Button] = []
var _selected_world := 0
var _intro_running := false
var _intro_finished := false
var _menu_visible := false
var _beat_index := 0
var _elapsed := 0.0
var _miyar_viewport: SubViewport
var _miyar_model: Node3D
var _miyar_camera: Camera3D
var _miyar_key_light: DirectionalLight3D
var _miyar_dialogue: Label
var _miyar_frame: PanelContainer
var _guide_tour_active := false
var _guide_tour_timer := 0.0
var _guide_tour_index := 0
var _guide_move_tween: Tween
var _miyar_name: Label
var _character_choice := "miyar"
var _particle_layer: Control
var _fighters: Array[Polygon2D] = []
var _combat_lines: Array[Line2D] = []
var _cinematic_viewport_container: SubViewportContainer
var _cinematic_viewport: SubViewport
var _cinematic_stage: Node3D
var _cinematic_camera: Camera3D
var _cinematic_key_light: DirectionalLight3D
var _cinematic_fill_light: OmniLight3D
var _cinematic_fighters: Array[Node3D] = []
var _monster_visual: Polygon2D
var _weapon_visual: Line2D
var _element_visual: Polygon2D
var _world_preview: Label
var _ambient_tween: Tween
var _world_motif: Label
var _world_outfit_id := "modern"
var _world_backdrop_layers: Dictionary = {}
var _ambient_motes: Array[ColorRect] = []
var _ambient_mote_speeds: Array[float] = []
var _ambient_mote_phases: Array[float] = []
var _letterbox_top: ColorRect
var _letterbox_bottom: ColorRect
var _cinematic_flash: ColorRect

func _ready() -> void:
	layer = 100
	_build_root()
	_build_world_backdrops()
	_build_ambient_particles()
	_build_intro_combat_art()
	_start_intro()

func _process(delta: float) -> void:
	_elapsed += delta
	if is_instance_valid(_miyar_model) and _menu_visible:
		_miyar_model.rotation.y = sin(_elapsed * 0.55) * 0.13
		_miyar_model.position.y = 0.04 + sin(_elapsed * 1.25) * 0.045
		if is_instance_valid(_miyar_camera):
			_miyar_camera.position.x = sin(_elapsed * 0.28) * 0.16
			_miyar_camera.position.z = 3.2 + cos(_elapsed * 0.22) * 0.06
			_miyar_camera.look_at(Vector3(0,1.0,0),Vector3.UP)
		if is_instance_valid(_miyar_key_light):
			_miyar_key_light.light_energy = 1.25 + (sin(_elapsed * 0.9) + 1.0) * 0.12
		if fposmod(_elapsed,4.0) < 0.08 and _miyar_model.has_method("set_facial_expression"):
			_miyar_model.call("set_facial_expression","happy")
	for i in _fighters.size():
		var fighter := _fighters[i]
		if is_instance_valid(fighter):
			fighter.position.x = sin(_elapsed * (1.15 + i * 0.17) + i) * 34.0
			fighter.position.y = cos(_elapsed * 1.4 + i) * 11.0
	if is_instance_valid(_cinematic_viewport_container) and _cinematic_viewport_container.visible:
		if is_instance_valid(_cinematic_camera):
			_cinematic_camera.position.x = sin(_elapsed * 0.24) * 0.22
			_cinematic_camera.position.y = 1.72 + sin(_elapsed * 0.38) * 0.07
			_cinematic_camera.position.z = 6.2 + cos(_elapsed * 0.21) * 0.16
			_cinematic_camera.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)
		for fighter_index in _cinematic_fighters.size():
			var cinematic_fighter := _cinematic_fighters[fighter_index]
			if is_instance_valid(cinematic_fighter):
				var side := -1.0 if fighter_index == 0 else 1.0
				cinematic_fighter.position.x = side * 1.22 + sin(_elapsed * 1.15 + fighter_index) * 0.12
				cinematic_fighter.position.y = absf(sin(_elapsed * 2.1 + fighter_index)) * 0.035
				cinematic_fighter.rotation.y = (-PI * 0.5 if fighter_index == 0 else PI * 0.5) + sin(_elapsed * 0.7 + fighter_index) * 0.08
	for i in _combat_lines.size():
		var trail := _combat_lines[i]
		if is_instance_valid(trail):
			trail.rotation = sin(_elapsed * 0.8 + i) * 0.14
	if is_instance_valid(_monster_visual):
		_monster_visual.scale = Vector2.ONE * (1.18 + sin(_elapsed * 1.7) * 0.035)
		_monster_visual.rotation = sin(_elapsed * 0.65) * 0.045
	if is_instance_valid(_weapon_visual):
		_weapon_visual.modulate.a = 0.68 + absf(sin(_elapsed * 4.0)) * 0.32
	if is_instance_valid(_element_visual):
		_element_visual.rotation += delta * 0.42
		_element_visual.scale = Vector2.ONE * (1.0 + sin(_elapsed * 2.2) * 0.07)
	for i in _ambient_motes.size():
		var mote := _ambient_motes[i]
		if not is_instance_valid(mote):
			continue
		mote.position.y -= _ambient_mote_speeds[i] * delta
		mote.position.x += sin(_elapsed * 0.55 + _ambient_mote_phases[i]) * 5.0 * delta
		mote.modulate.a = 0.22 + (sin(_elapsed * 1.7 + _ambient_mote_phases[i]) + 1.0) * 0.22
		if mote.position.y < -12.0:
			mote.position.y = get_viewport().get_visible_rect().size.y + randf_range(8.0, 90.0)
			mote.position.x = randf_range(0.0, get_viewport().get_visible_rect().size.x)
	for world_key in _world_backdrop_layers:
		var backdrop_layer: Node2D = _world_backdrop_layers[world_key]
		if is_instance_valid(backdrop_layer) and backdrop_layer.visible:
			backdrop_layer.position.x = sin(_elapsed * 0.16) * 7.0
			backdrop_layer.position.y = cos(_elapsed * 0.13) * 3.5
			var atmosphere_breath := 1.0 + sin(_elapsed * 0.24) * 0.008
			backdrop_layer.scale = Vector2(atmosphere_breath,atmosphere_breath)
	if _menu_visible and _world_buttons.size() == WORLD_DATA.size():
		for i in _world_buttons.size():
			var pulse := 1.0 + sin(_elapsed * 1.8 + float(i) * 0.7) * 0.012
			_world_buttons[i].scale = Vector2.ONE * pulse * (1.035 if i == _selected_world else 1.0)
		if _guide_tour_active:
			_guide_tour_timer += delta
			if _guide_tour_timer >= 6.5:
				_guide_tour_timer = 0.0
				_guide_tour_index += 1
				if _guide_tour_index >= WORLD_DATA.size():
					_guide_tour_active = false
				else:
					_on_world_selected(_guide_tour_index)

func _build_root() -> void:
	_root = Control.new()
	_root.name = "SYSTEMCinematicOpening"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_backdrop = ColorRect.new()
	_backdrop.name = "MysteryBackdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.018,0.016,0.021,1)
	_root.add_child(_backdrop)

	_glow = ColorRect.new()
	_glow.name = "WorldAtmosphere"
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.color = Color(0.18,0.08,0.035,0.15)
	_root.add_child(_glow)

	_particle_layer = Control.new()
	_particle_layer.name = "FloatingEmbersAndStars"
	_particle_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_particle_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_particle_layer)

	_world_motif = Label.new()
	_world_motif.name = "WorldAtmosphereMotif"
	_world_motif.set_anchors_preset(Control.PRESET_CENTER)
	_world_motif.position = Vector2(-360,-210)
	_world_motif.size = Vector2(720,420)
	_world_motif.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_motif.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_world_motif.add_theme_font_size_override("font_size",112)
	_world_motif.add_theme_color_override("font_color",Color(1,1,1,0.07))
	_world_motif.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_world_motif)

	_title = Label.new()
	_title.name = "CinematicTitle"
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.position = Vector2(-500,92)
	_title.size = Vector2(1000,78)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size",42)
	_title.add_theme_color_override("font_color",Color(0.94,0.82,0.61))
	_title.add_theme_color_override("font_shadow_color",Color(0,0,0,0.9))
	_title.add_theme_constant_override("shadow_offset_x",2)
	_title.add_theme_constant_override("shadow_offset_y",3)
	_root.add_child(_title)

	_caption = Label.new()
	_caption.name = "CinematicCaption"
	_caption.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_caption.position = Vector2(-500,166)
	_caption.size = Vector2(1000,54)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size",23)
	_caption.add_theme_color_override("font_color",Color(0.82,0.78,0.71))
	_root.add_child(_caption)

	_logo = Label.new()
	_logo.name = "XSXEmblem"
	_logo.text = "X  S  X"
	_logo.set_anchors_preset(Control.PRESET_CENTER)
	_logo.position = Vector2(-260,-100)
	_logo.size = Vector2(520,170)
	_logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_logo.add_theme_font_size_override("font_size",86)
	_logo.add_theme_color_override("font_color",Color(0.88,0.68,0.34))
	_logo.add_theme_color_override("font_shadow_color",Color(0.7,0.16,0.08,0.8))
	_logo.add_theme_constant_override("shadow_offset_x",0)
	_logo.add_theme_constant_override("shadow_offset_y",5)
	_logo.hide()
	_root.add_child(_logo)

	_skip_button = _make_button("تخطي المقدمة",Vector2(30,26),Vector2(180,48))
	_skip_button.pressed.connect(_finish_intro)

	_cinematic_flash = ColorRect.new()
	_cinematic_flash.name = "CinematicImpactFlash"
	_cinematic_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cinematic_flash.color = Color.WHITE
	_cinematic_flash.modulate.a = 0.0
	_cinematic_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinematic_flash.z_index = 40
	_root.add_child(_cinematic_flash)

	_letterbox_top = ColorRect.new()
	_letterbox_top.name = "CinematicLetterboxTop"
	_letterbox_top.color = Color(0.008,0.007,0.009,0.98)
	_letterbox_top.anchor_right = 1.0
	_letterbox_top.offset_bottom = 54.0
	_letterbox_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letterbox_top.z_index = 50
	_root.add_child(_letterbox_top)

	_letterbox_bottom = ColorRect.new()
	_letterbox_bottom.name = "CinematicLetterboxBottom"
	_letterbox_bottom.color = Color(0.008,0.007,0.009,0.98)
	_letterbox_bottom.anchor_top = 1.0
	_letterbox_bottom.anchor_right = 1.0
	_letterbox_bottom.offset_top = -54.0
	_letterbox_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letterbox_bottom.z_index = 50
	_root.add_child(_letterbox_bottom)

func _build_world_backdrops() -> void:
	var size := get_viewport().get_visible_rect().size
	var center := size * 0.5
	var layer_specs := {
		"modern": [
			{"points":[Vector2(0,size.y),Vector2(0,size.y*0.62),Vector2(size.x*0.08,size.y*0.62),Vector2(size.x*0.08,size.y*0.38),Vector2(size.x*0.16,size.y*0.38),Vector2(size.x*0.16,size.y*0.58),Vector2(size.x*0.25,size.y*0.58),Vector2(size.x*0.25,size.y*0.28),Vector2(size.x*0.34,size.y*0.28),Vector2(size.x*0.34,size.y*0.56),Vector2(size.x*0.44,size.y*0.56),Vector2(size.x*0.44,size.y*0.42),Vector2(size.x*0.55,size.y*0.42),Vector2(size.x*0.55,size.y*0.6),Vector2(size.x*0.68,size.y*0.6),Vector2(size.x*0.68,size.y*0.32),Vector2(size.x*0.78,size.y*0.32),Vector2(size.x*0.78,size.y*0.57),Vector2(size.x*0.9,size.y*0.57),Vector2(size.x*0.9,size.y*0.45),Vector2(size.x,size.y*0.45),Vector2(size.x,size.y)],"color":Color(0.12,0.13,0.16,0.82)},
		],
		"historical": [
			{"points":[center+Vector2(-420,220),center+Vector2(-420,20),center+Vector2(-330,-35),center+Vector2(-240,20),center+Vector2(-240,220)],"color":Color(0.38,0.22,0.12,0.72)},
			{"points":[center+Vector2(-150,220),center+Vector2(-150,-10),center+Vector2(-95,-75),center+Vector2(-40,-10),center+Vector2(-40,220)],"color":Color(0.46,0.29,0.16,0.75)},
			{"points":[center+Vector2(90,220),center+Vector2(90,-10),center+Vector2(145,-75),center+Vector2(200,-10),center+Vector2(200,220)],"color":Color(0.46,0.29,0.16,0.75)},
		],
		"fantasy": [
			{"points":[center+Vector2(-500,230),center+Vector2(-420,-100),center+Vector2(-350,230)],"color":Color(0.12,0.2,0.16,0.8)},
			{"points":[center+Vector2(-260,230),center+Vector2(-190,-220),center+Vector2(-120,230)],"color":Color(0.16,0.24,0.18,0.86)},
			{"points":[center+Vector2(80,230),center+Vector2(155,-260),center+Vector2(230,230)],"color":Color(0.16,0.24,0.18,0.86)},
			{"points":[center+Vector2(300,230),center+Vector2(385,-120),center+Vector2(470,230)],"color":Color(0.12,0.2,0.16,0.8)}
		],
		"greed_island": [
			{"points":[Vector2(0,size.y),Vector2(0,size.y*0.72),Vector2(size.x*0.18,size.y*0.62),Vector2(size.x*0.32,size.y*0.72),Vector2(size.x*0.48,size.y*0.58),Vector2(size.x*0.65,size.y*0.7),Vector2(size.x*0.82,size.y*0.6),Vector2(size.x,size.y*0.7),Vector2(size.x,size.y)],"color":Color(0.08,0.22,0.2,0.82)},
			{"points":[center+Vector2(-480,220),center+Vector2(-420,-40),center+Vector2(-360,220)],"color":Color(0.16,0.28,0.17,0.82)},
			{"points":[center+Vector2(330,220),center+Vector2(390,-35),center+Vector2(450,220)],"color":Color(0.16,0.28,0.17,0.82)}
		]
	}
	for world_id in layer_specs:
		var group := Node2D.new()
		group.name = "Backdrop_" + str(world_id)
		group.z_index = 0
		group.hide()
		for spec in layer_specs[world_id]:
			var shape := Polygon2D.new()
			shape.polygon = PackedVector2Array(spec.points)
			shape.color = spec.color
			group.add_child(shape)
		_root.add_child(group)
		_root.move_child(group,2)
		_world_backdrop_layers[world_id] = group

func _build_ambient_particles() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	for i in 72:
		var mote := ColorRect.new()
		mote.name = "Ember_%02d" % i
		var s := randf_range(2.0,5.0)
		mote.size = Vector2(s,s)
		mote.position = Vector2(randf_range(0,viewport_size.x),randf_range(0,viewport_size.y))
		mote.color = Color(0.92,0.57,0.27,randf_range(0.12,0.55))
		mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_particle_layer.add_child(mote)
		_ambient_motes.append(mote)
		_ambient_mote_speeds.append(randf_range(12.0,34.0))
		_ambient_mote_phases.append(randf_range(0.0,TAU))

func _build_intro_combat_art() -> void:
	# Render the intro combat with the same rigged humanoid GLB source assets
	# used by the playable world. Miyar is intentionally not instantiated here.
	_cinematic_viewport_container = SubViewportContainer.new()
	_cinematic_viewport_container.name = "CinematicCombat3DViewport"
	_cinematic_viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cinematic_viewport_container.stretch = true
	_cinematic_viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinematic_viewport_container.z_index = 2
	_root.add_child(_cinematic_viewport_container)
	_root.move_child(_cinematic_viewport_container, 2)

	_cinematic_viewport = SubViewport.new()
	_cinematic_viewport.name = "CinematicCombat3D"
	_cinematic_viewport.size = Vector2i(960, 540)
	_cinematic_viewport.own_world_3d = true
	_cinematic_viewport.transparent_bg = false
	_cinematic_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_cinematic_viewport_container.add_child(_cinematic_viewport)

	_cinematic_stage = Node3D.new()
	_cinematic_stage.name = "SharedGameplayCharacterStage"
	_cinematic_viewport.add_child(_cinematic_stage)

	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.012, 0.016, 0.028)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.48, 0.62)
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	_cinematic_stage.add_child(world_environment)

	var floor := MeshInstance3D.new()
	floor.name = "CinematicCombatFloor"
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(18.0, 12.0)
	floor.mesh = floor_mesh
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.025, 0.032, 0.052)
	floor_material.roughness = 0.42
	floor_material.metallic = 0.28
	floor.material_override = floor_material
	floor.position.y = -0.035
	_cinematic_stage.add_child(floor)

	var rear_platform := MeshInstance3D.new()
	rear_platform.name = "CinematicStageRiser"
	var riser_mesh := CylinderMesh.new()
	riser_mesh.top_radius = 3.8
	riser_mesh.bottom_radius = 4.2
	riser_mesh.height = 0.18
	rear_platform.mesh = riser_mesh
	var riser_material := StandardMaterial3D.new()
	riser_material.albedo_color = Color(0.055, 0.065, 0.09)
	riser_material.metallic = 0.58
	riser_material.roughness = 0.32
	rear_platform.material_override = riser_material
	rear_platform.position = Vector3(0.0, -0.13, 0.0)
	_cinematic_stage.add_child(rear_platform)

	_cinematic_camera = Camera3D.new()
	_cinematic_camera.name = "CinematicCombatCamera"
	_cinematic_camera.position = Vector3(0.0, 1.72, 6.2)
	_cinematic_camera.fov = 37.0
	_cinematic_camera.current = true
	_cinematic_stage.add_child(_cinematic_camera)
	_cinematic_camera.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)

	_cinematic_key_light = DirectionalLight3D.new()
	_cinematic_key_light.name = "CinematicKeyLight"
	_cinematic_key_light.rotation_degrees = Vector3(-34.0, -28.0, 0.0)
	_cinematic_key_light.light_color = Color(1.0, 0.82, 0.62)
	_cinematic_key_light.light_energy = 1.65
	_cinematic_key_light.shadow_enabled = true
	_cinematic_stage.add_child(_cinematic_key_light)

	_cinematic_fill_light = OmniLight3D.new()
	_cinematic_fill_light.name = "CinematicRimLight"
	_cinematic_fill_light.position = Vector3(2.4, 2.4, -2.2)
	_cinematic_fill_light.light_color = Color(0.28, 0.62, 1.0)
	_cinematic_fill_light.light_energy = 1.35
	_cinematic_fill_light.omni_range = 8.0
	_cinematic_stage.add_child(_cinematic_fill_light)

	var fighter_profiles := [
		{
			"name": "XSXIntroHunterA",
			"gender": "male",
			"age": 28,
			"age_group": "adult",
			"body_type": "athletic",
			"height_type": "tall",
			"skin_tone": "olive",
			"hair_style": "short",
			"hair_color": "black",
			"eye_color": "brown",
			"job": "hunter",
			"world_id": "modern",
			"is_player_character": true
		},
		{
			"name": "XSXIntroHunterB",
			"gender": "female",
			"age": 26,
			"age_group": "adult",
			"body_type": "athletic",
			"height_type": "average",
			"skin_tone": "warm",
			"hair_style": "long",
			"hair_color": "black",
			"eye_color": "brown",
			"job": "hunter",
			"world_id": "modern",
			"is_player_character": true
		}
	]

	for fighter_index in fighter_profiles.size():
		var fighter := CHARACTER_MODEL_SCRIPT.new() as Node3D
		fighter.name = "CinematicGameplayFighter_%d" % fighter_index
		_cinematic_stage.add_child(fighter)
		fighter.position = Vector3(-1.22 if fighter_index == 0 else 1.22, 0.0, 0.0)
		fighter.rotation.y = -PI * 0.5 if fighter_index == 0 else PI * 0.5
		fighter.scale = Vector3.ONE * 0.94
		fighter.call("configure", fighter_profiles[fighter_index], fighter_index)
		fighter.call("set_activity", "run")
		_cinematic_fighters.append(fighter)

	_cinematic_viewport_container.hide()

func _start_intro() -> void:
	_intro_running = true
	_menu_visible = false
	if is_instance_valid(_menu):
		_menu.hide()
	_skip_button.show()
	if is_instance_valid(_letterbox_top):
		_letterbox_top.offset_bottom = 54.0
		_letterbox_bottom.offset_top = -54.0
		var bars_tween := create_tween()
		bars_tween.tween_interval(0.45)
		bars_tween.tween_property(_letterbox_top,"offset_bottom",62.0,0.35)
		bars_tween.parallel().tween_property(_letterbox_bottom,"offset_top",-62.0,0.35)
	_show_beat(0)

func _show_beat(index: int) -> void:
	if not _intro_running:
		return
	_beat_index = index
	if index >= INTRO_BEATS.size():
		_show_logo()
		return
	var beat: Dictionary = INTRO_BEATS[index]
	var beat_kind := str(beat.kind)
	_title.text = str(beat.title)
	_caption.text = str(beat.caption)
	if beat_kind == "opening_logo":
		_logo.text = "X  S  X"
		_logo.show()
		_logo.scale = Vector2(0.72,0.72)
		_logo.modulate.a = 0.0
		var opening_logo_tween := create_tween()
		opening_logo_tween.tween_property(_logo,"modulate:a",1.0,0.85)
		opening_logo_tween.parallel().tween_property(_logo,"scale",Vector2.ONE,1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_logo.hide()
	_glow.color = beat.color * Color(0.28,0.28,0.28,0.55)
	_backdrop.color = Color(0.018,0.015,0.022).lerp(beat.color * 0.12,0.55)
	_apply_beat_visual(str(beat.kind),beat.color)
	if is_instance_valid(_cinematic_flash):
		_cinematic_flash.modulate.a = 0.16 if str(beat.kind) in ["weapons","elements","modern"] else 0.07
		var flash_tween := create_tween()
		flash_tween.tween_property(_cinematic_flash,"modulate:a",0.0,0.42)
	var tw := create_tween()
	_title.modulate.a = 0.0
	_caption.modulate.a = 0.0
	tw.tween_property(_title,"modulate:a",1.0,0.65)
	tw.parallel().tween_property(_caption,"modulate:a",1.0,0.8)
	tw.tween_interval(3.1)
	tw.tween_property(_title,"modulate:a",0.0,0.35)
	tw.parallel().tween_property(_caption,"modulate:a",0.0,0.35)
	tw.tween_callback(_show_beat.bind(index+1))

func _apply_beat_visual(kind: String, accent: Color) -> void:
	var world_preview_id := ""
	match kind:
		"world_modern": world_preview_id = "modern"
		"world_historical": world_preview_id = "historical"
		"world_fantasy": world_preview_id = "fantasy"
		"world_greed": world_preview_id = "greed_island"
	for world_key in _world_backdrop_layers:
		var backdrop_layer: Node2D = _world_backdrop_layers[world_key]
		backdrop_layer.visible = str(world_key) == world_preview_id and not world_preview_id.is_empty()

	var combat_visible := kind in ["nen","weapons","elements","modern"]
	if is_instance_valid(_cinematic_viewport_container):
		_cinematic_viewport_container.visible = combat_visible
	if combat_visible:
		var outfit_id := "modern" if kind == "modern" else ("historical" if kind == "weapons" else "mythic")
		for fighter_index in _cinematic_fighters.size():
			var fighter := _cinematic_fighters[fighter_index]
			if not is_instance_valid(fighter):
				continue
			if fighter.has_method("set_outfit"):
				fighter.call("set_outfit", outfit_id, fighter_index)
			var requested_activity := "attack" if fighter_index == 0 else "defend"
			if kind == "nen" or kind == "elements":
				requested_activity = "run" if fighter_index == 0 else "jump"
			elif kind == "modern":
				requested_activity = "attack" if fighter_index == 0 else "evade"
			if fighter.has_method("set_activity"):
				fighter.call("set_activity", requested_activity)
			if fighter.has_method("set_facial_expression"):
				fighter.call("set_facial_expression", "determined" if fighter_index == 0 else "angry")
		if is_instance_valid(_cinematic_key_light):
			_cinematic_key_light.light_color = accent.lightened(0.18)
		if is_instance_valid(_cinematic_fill_light):
			_cinematic_fill_light.light_color = accent.darkened(0.08)
	for i in _fighters.size():
		_fighters[i].visible = combat_visible
	for i in _combat_lines.size():
		_combat_lines[i].default_color = accent.lightened(0.12)
		_combat_lines[i].visible = combat_visible
	if is_instance_valid(_monster_visual):
		_monster_visual.visible = kind == "elements" or kind == "modern"
		_monster_visual.color = Color(0.035,0.025,0.035,0.94) if kind == "modern" else Color(0.12,0.045,0.16,0.94)
	if is_instance_valid(_weapon_visual):
		_weapon_visual.visible = kind == "weapons" or kind == "modern"
		_weapon_visual.default_color = accent.lightened(0.18)
	if is_instance_valid(_element_visual):
		_element_visual.visible = kind == "nen" or kind == "elements"
		_element_visual.color = accent
	if kind == "nen":
		_caption.text += "  ✦ هالة النين تتصاعد"
	elif kind == "weapons":
		_caption.text += "  ⚔"
	elif kind == "elements":
		_caption.text += "  ✧"
	elif kind == "modern":
		_caption.text += "  ▰"
	elif kind == "worlds":
		_caption.text = "الحديث • التاريخي • الخيالي • جزيرة الطمع"

func _show_logo() -> void:
	if is_instance_valid(_cinematic_viewport_container):
		_cinematic_viewport_container.hide()
	_fighters.map(func(f): f.hide())
	_combat_lines.map(func(l): l.hide())
	_title.text = "كل العوالم تبدأ من هنا"
	_caption.text = "SYSTEM WORLD"
	_logo.text = "SYSTEM\nWORLD"
	_logo.add_theme_font_size_override("font_size",58)
	_logo.show()
	_logo.scale = Vector2(0.35,0.35)
	_logo.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_logo,"modulate:a",1.0,1.0)
	tw.parallel().tween_property(_logo,"scale",Vector2.ONE,1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.0)
	tw.tween_callback(_finish_intro)

func _finish_intro() -> void:
	if _intro_finished:
		return
	_intro_finished = true
	_intro_running = false
	_skip_button.hide()
	if is_instance_valid(_cinematic_viewport_container):
		_cinematic_viewport_container.hide()
	_logo.hide()
	_title.hide()
	if is_instance_valid(_letterbox_top):
		var release_tween := create_tween()
		release_tween.tween_property(_letterbox_top,"offset_bottom",0.0,0.55)
		release_tween.parallel().tween_property(_letterbox_bottom,"offset_top",0.0,0.55)
	_caption.hide()
	_fighters.map(func(f): f.hide())
	_combat_lines.map(func(l): l.hide())
	_build_main_menu()
	_menu.modulate.a = 0.0
	_menu.show()
	var menu_reveal := create_tween()
	menu_reveal.tween_property(_menu,"modulate:a",1.0,0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_menu_visible = true
	_start_guide_world_tour()
	if is_instance_valid(_monster_visual):
		_monster_visual.hide()
	if is_instance_valid(_weapon_visual):
		_weapon_visual.hide()
	if is_instance_valid(_element_visual):
		_element_visual.hide()
	_update_world_theme(_selected_world)
	var navigation_hud := get_parent().get_node_or_null("WorldNavigationHUD")
	if navigation_hud != null:
		navigation_hud.show()

func _build_main_menu() -> void:
	if is_instance_valid(_menu):
		return
	_menu = Control.new()
	_menu.name = "CinematicMainMenu"
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.hide()
	_root.add_child(_menu)

	var header := Label.new()
	header.text = "SYSTEM  WORLD"
	header.set_anchors_preset(Control.PRESET_CENTER_TOP)
	header.position = Vector2(-350,26)
	header.size = Vector2(700,58)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size",34)
	header.add_theme_color_override("font_color",Color(0.9,0.76,0.52))
	_menu.add_child(header)

	var hint := Label.new()
	hint.text = "اختر بوابتك… ودع المغامرة تكشف أسرارها"
	hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hint.position = Vector2(-420,84)
	hint.size = Vector2(840,42)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size",19)
	hint.add_theme_color_override("font_color",Color(0.8,0.76,0.68))
	_menu.add_child(hint)

	_build_miyar_center()

	var world_row := HBoxContainer.new()
	world_row.name = "FourWorldSelection"
	world_row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	world_row.position = Vector2(-570,-150)
	world_row.size = Vector2(1140,112)
	world_row.add_theme_constant_override("separation",14)
	_menu.add_child(world_row)

	for i in WORLD_DATA.size():
		var data: Dictionary = WORLD_DATA[i]
		var button := Button.new()
		button.name = "World_" + str(data.id)
		button.text = str(data.name) + "\n" + str(data.subtitle)
		button.custom_minimum_size = Vector2(270,100)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",18)
		button.add_theme_color_override("font_color",Color(0.94,0.88,0.76))
		button.add_theme_color_override("font_hover_color",data.accent.lightened(0.3))
		button.add_theme_stylebox_override("normal",_panel_style(data.accent,0.72))
		button.add_theme_stylebox_override("hover",_panel_style(data.accent,0.92))
		button.add_theme_stylebox_override("pressed",_panel_style(data.accent,1.0))
		button.pressed.connect(_on_world_selected.bind(i))
		world_row.add_child(button)
		_world_buttons.append(button)

	var start_button := _make_button("ابدأ المغامرة",Vector2(-135,-68),Vector2(270,58))
	start_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	start_button.add_theme_font_size_override("font_size",23)
	start_button.pressed.connect(_enter_selected_world)
	_menu.add_child(start_button)

	var character_row := HBoxContainer.new()
	character_row.name = "GuideSelection"
	character_row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	character_row.position = Vector2(-310,26)
	character_row.size = Vector2(280,48)
	_menu.add_child(character_row)
	var miyar_button := Button.new()
	miyar_button.text = "ميار"
	miyar_button.custom_minimum_size = Vector2(125,46)
	miyar_button.pressed.connect(_select_guide.bind("miyar"))
	character_row.add_child(miyar_button)
	var adam_button := Button.new()
	adam_button.text = "آدم"
	adam_button.custom_minimum_size = Vector2(125,46)
	adam_button.pressed.connect(_select_guide.bind("adam"))
	character_row.add_child(adam_button)

	_world_preview = Label.new()
	_world_preview.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_world_preview.position = Vector2(32,-42)
	_world_preview.size = Vector2(330,100)
	_world_preview.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_world_preview.add_theme_font_size_override("font_size",22)
	_world_preview.add_theme_color_override("font_color",Color(0.9,0.8,0.64))
	_menu.add_child(_world_preview)

func _build_miyar_center() -> void:
	_miyar_frame = PanelContainer.new()
	_miyar_frame.name = "MiyarCinematicPresence"
	_miyar_frame.set_anchors_preset(Control.PRESET_CENTER)
	_miyar_frame.position = Vector2(-150,-260)
	_miyar_frame.size = Vector2(300,430)
	_miyar_frame.add_theme_stylebox_override("panel",_panel_style(Color(0.78,0.56,0.28),0.34))
	_menu.add_child(_miyar_frame)
	var frame := _miyar_frame

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",4)
	frame.add_child(column)

	var viewport_container := SubViewportContainer.new()
	viewport_container.name = "Miyar3DViewportContainer"
	viewport_container.custom_minimum_size = Vector2(280,290)
	viewport_container.stretch = true
	column.add_child(viewport_container)
	_miyar_viewport = SubViewport.new()
	_miyar_viewport.name = "Miyar3DViewport"
	_miyar_viewport.size = Vector2i(420,500)
	_miyar_viewport.transparent_bg = true
	_miyar_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(_miyar_viewport)

	var world := World3D.new()
	_miyar_viewport.world_3d = world
	_miyar_camera = Camera3D.new()
	_miyar_camera.position = Vector3(0,1.45,3.2)
	_miyar_camera.look_at(Vector3(0,1.0,0),Vector3.UP)
	_miyar_viewport.add_child(_miyar_camera)
	_miyar_camera.current = true
	_miyar_key_light = DirectionalLight3D.new()
	_miyar_key_light.rotation_degrees = Vector3(-25,-25,0)
	_miyar_key_light.light_energy = 1.4
	_miyar_viewport.add_child(_miyar_key_light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-1.4,1.8,1.1)
	fill.light_color = Color(0.8,0.48,0.24)
	fill.light_energy = 1.2
	_miyar_viewport.add_child(fill)
	_miyar_model = CHARACTER_MODEL_SCRIPT.new()
	_miyar_model.name = "MiyarGuideCharacter"
	_miyar_viewport.add_child(_miyar_model)
	_miyar_model.call("configure",{
		"name":"ميار","gender":"female","age":27,"age_group":"adult",
		"body_type":"average","height_type":"average","skin_tone":"olive","world_id":"modern",
		"hair_style":"long","hair_color":"black","eye_color":"brown",
		"face_shape":"soft","job":"civilian","is_player_character":false
	},2)
	_miyar_model.call("set_activity","idle")

	_miyar_name = Label.new()
	_miyar_name.text = "ميار — دليلتك بين العوالم"
	_miyar_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_miyar_name.add_theme_font_size_override("font_size",18)
	_miyar_name.add_theme_color_override("font_color",Color(0.92,0.78,0.56))
	column.add_child(_miyar_name)
	_miyar_dialogue = Label.new()
	_miyar_dialogue.text = "أهلاً بك… سأرافقك بين العوالم الأربعة وأشرح لك أسرار كل واحد منها."
	_miyar_dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_miyar_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_miyar_dialogue.custom_minimum_size = Vector2(270,82)
	_miyar_dialogue.add_theme_font_size_override("font_size",15)
	_miyar_dialogue.add_theme_color_override("font_color",Color(0.9,0.86,0.78))
	column.add_child(_miyar_dialogue)

func _start_guide_world_tour() -> void:
	if _character_choice != "miyar" or _world_buttons.size() != WORLD_DATA.size():
		return
	_guide_tour_active = true
	_guide_tour_timer = 0.0
	_guide_tour_index = 0
	_on_world_selected(0)

func _move_miyar_beside_world(index: int) -> void:
	if not is_instance_valid(_miyar_frame) or index < 0 or index >= _world_buttons.size():
		return
	var button := _world_buttons[index]
	var rect := button.get_global_rect()
	var viewport_size := get_viewport().get_visible_rect().size
	var frame_size := Vector2(300,430)
	var place_left := rect.get_center().x > viewport_size.x * 0.5
	var target_x := rect.position.x - frame_size.x - 18.0 if place_left else rect.end.x + 18.0
	target_x = clampf(target_x,12.0,viewport_size.x-frame_size.x-12.0)
	var target_y := clampf(rect.get_center().y - frame_size.y * 0.5 - 22.0,12.0,viewport_size.y-frame_size.y-12.0)
	var target_position := Vector2(target_x,target_y) - viewport_size * 0.5
	if _guide_move_tween != null and _guide_move_tween.is_running():
		_guide_move_tween.kill()
	if is_instance_valid(_miyar_model) and _miyar_model.has_method("set_activity"):
		_miyar_model.call("set_activity","walk")
	_guide_move_tween = create_tween()
	_guide_move_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_guide_move_tween.tween_property(_miyar_frame,"position",target_position,0.72)
	_guide_move_tween.tween_callback(func():
		if is_instance_valid(_miyar_model) and _miyar_model.has_method("set_activity"):
			_miyar_model.call("set_activity","idle")
	)

func _select_guide(guide: String) -> void:
	_guide_tour_active = false
	_character_choice = guide
	if guide == "adam":
		_miyar_name.text = "آدم — دليل التحديات"
		_miyar_dialogue.text = "مرحباً. سأرشدك إلى التحديات والمهام وأسرار العوالم."
		if is_instance_valid(_miyar_model):
			_miyar_model.queue_free()
		_miyar_model = CHARACTER_MODEL_SCRIPT.new()
		_miyar_model.name = "AdamGuideCharacter"
		_miyar_viewport.add_child(_miyar_model)
		_miyar_model.call("configure",{"name":"آدم","gender":"male","age":30,"age_group":"adult","body_type":"athletic","height_type":"average","skin_tone":"olive","hair_style":"short","hair_color":"black","eye_color":"brown","job":"civilian","is_player_character":false},1)
	else:
		_miyar_name.text = "ميار — دليلتك بين العوالم"
		_miyar_dialogue.text = "أهلاً بك… أي عالم تود أن تكتشف أولاً؟"
		if is_instance_valid(_miyar_model):
			_miyar_model.queue_free()
		_miyar_model = CHARACTER_MODEL_SCRIPT.new()
		_miyar_model.name = "MiyarGuideCharacter"
		_miyar_viewport.add_child(_miyar_model)
		_miyar_model.call("configure",{"name":"ميار","gender":"female","age":27,"age_group":"adult","body_type":"average","height_type":"average","skin_tone":"olive","hair_style":"long","hair_color":"black","eye_color":"brown","job":"civilian","is_player_character":false},2)
	_miyar_model.call("set_activity","idle")
	if is_instance_valid(_miyar_camera):
		_miyar_camera.position = Vector3(0,1.45,3.2)
		_miyar_camera.look_at(Vector3(0,1.0,0),Vector3.UP)
	if is_instance_valid(_miyar_key_light):
		_miyar_key_light.light_energy = 1.4
	if _miyar_model.has_method("set_facial_expression"):
		_miyar_model.call("set_facial_expression","happy")
	_miyar_model.scale = Vector3.ONE * 0.92
	var entrance_tween := create_tween()
	entrance_tween.tween_property(_miyar_model,"scale",Vector3.ONE,0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_apply_guide_world_outfit()

func _on_world_selected(index: int) -> void:
	_selected_world = clampi(index,0,WORLD_DATA.size()-1)
	_update_world_theme(_selected_world)
	_apply_guide_world_outfit()
	var selected_data: Dictionary = WORLD_DATA[_selected_world]
	if is_instance_valid(_miyar_key_light):
		_miyar_key_light.light_color = selected_data.accent.lightened(0.16)
		var light_tween := create_tween()
		light_tween.tween_property(_miyar_key_light,"light_energy",1.65,0.42)
	if is_instance_valid(_miyar_camera):
		var camera_tween := create_tween()
		camera_tween.tween_property(_miyar_camera,"position",Vector3(0.0,1.45,2.98),0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in _world_buttons.size():
		_world_buttons[i].scale = Vector2.ONE * (1.04 if i == _selected_world else 1.0)
	var data: Dictionary = WORLD_DATA[_selected_world]
	_world_preview.text = str(data.name) + "\n" + str(data.subtitle) + "\n\n" + "البوابة المختارة"
	if _character_choice == "miyar":
		_miyar_dialogue.text = str(WORLD_EXPLANATIONS[_selected_world])
	else:
		_miyar_dialogue.text = "تم تحديد " + str(data.name) + ". استعد للمهمة."
	_move_miyar_beside_world(_selected_world)
	_miyar_dialogue.modulate.a = 0.0
	var dialogue_tween := create_tween()
	dialogue_tween.tween_property(_miyar_dialogue,"modulate:a",1.0,0.38)
	if is_instance_valid(_miyar_model) and _miyar_model.has_method("set_facial_expression"):
		_miyar_model.call("set_facial_expression","talking")
		var face_tween := create_tween()
		face_tween.tween_interval(1.0)
		face_tween.tween_callback(_miyar_model.call.bind("set_facial_expression","happy"))

func _apply_guide_world_outfit() -> void:
	if _character_choice != "miyar" or not is_instance_valid(_miyar_model):
		return
	var world_id := str(WORLD_DATA[_selected_world].id)
	var outfit_id := "modern"
	match world_id:
		"historical": outfit_id = "babylonian"
		"fantasy": outfit_id = "royal_witch"
		"greed_island": outfit_id = "angelic"
	_world_outfit_id = outfit_id
	if _miyar_model.has_method("set_outfit"):
		_miyar_model.call("set_outfit",outfit_id,2)
	if _miyar_model.has_method("set_hair_style"):
		_miyar_model.call("set_hair_style","long" if world_id != "fantasy" else "braided")

func _update_world_theme(index: int) -> void:
	var data: Dictionary = WORLD_DATA[clampi(index,0,WORLD_DATA.size()-1)]
	var motifs := {"modern":"◈","historical":"❖","fantasy":"✧","greed_island":"✦"}
	_world_motif.text = str(motifs.get(str(data.id),"◈"))
	for world_key in _world_backdrop_layers:
		_world_backdrop_layers[world_key].visible = str(world_key) == str(data.id)
	_world_motif.add_theme_color_override("font_color",Color(data.accent.r,data.accent.g,data.accent.b,0.11))
	var tw := create_tween()
	tw.tween_property(_backdrop,"color",data.base,0.65)
	tw.parallel().tween_property(_glow,"color",Color(data.accent.r,data.accent.g,data.accent.b,0.19),0.65)
	for child in _particle_layer.get_children():
		if child is ColorRect:
			child.color = data.accent.lightened(0.1)
	if is_instance_valid(_menu):
		for i in _world_buttons.size():
			var accent: Color = WORLD_DATA[i].accent
			_world_buttons[i].add_theme_stylebox_override("normal",_panel_style(accent,0.9 if i == index else 0.48))

func _enter_selected_world() -> void:
	var world_id := str(WORLD_DATA[_selected_world].id)
	var world_manager := get_parent().get("world_manager") as Node
	if world_manager == null:
		push_warning("SYSTEM opening: WorldManager is unavailable; keep the world menu open.")
		return
	var target_id := 2
	match world_id:
		"fantasy":
			target_id = 0
		"historical":
			target_id = 1
		"modern":
			target_id = 2
		"greed_island":
			target_id = 3
	world_manager.call("switch_world",target_id)
	var active_root: Node3D = world_manager.call("get_active_world")
	get_parent().set("active_world_root",active_root)
	var navigation_hud := get_parent().get_node_or_null("WorldNavigationHUD")
	if navigation_hud != null:
		navigation_hud.show()
	visible = false
	queue_free()

func _make_button(text_value: String, pos: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text_value
	button.position = pos
	button.size = button_size
	button.add_theme_font_size_override("font_size",18)
	button.add_theme_color_override("font_color",Color(0.94,0.86,0.72))
	button.add_theme_stylebox_override("normal",_panel_style(Color(0.76,0.55,0.29),0.82))
	button.add_theme_stylebox_override("hover",_panel_style(Color(0.95,0.7,0.35),1.0))
	return button

func _panel_style(accent: Color, alpha: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025,0.022,0.025,0.88)
	style.border_color = Color(accent.r,accent.g,accent.b,clampf(alpha,0.0,1.0))
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.shadow_color = Color(accent.r,accent.g,accent.b,0.18)
	style.shadow_size = 10
	return style
