extends CanvasLayer
class_name SYSTEMAdamPowerTowerUI

## Informational guide for Adam, the independent leader of the X-S-X Power Tower.
## The panel reads the existing tower manager; it never starts a duel or grants rewards.

signal guide_opened(section_id: String)

const GOLD := Color(0.92, 0.72, 0.34, 1.0)
const CYAN := Color(0.28, 0.82, 0.88, 1.0)
const PANEL_BG := Color(0.025, 0.045, 0.075, 0.97)
const MUTED := Color(0.72, 0.79, 0.86, 1.0)

const CharacterModelScript = preload("res://scripts/npc_character_model.gd")

var tower_manager: Node
var root_ui: Control
var guide_panel: PanelContainer
var section_title: Label
var body_text: RichTextLabel
var status_text: Label
var preview_model: Node3D
var active_section := "welcome"
var _section_buttons: Dictionary = {}
var _preview_time := 0.0


func _ready() -> void:
	layer = 29
	_build_interface()
	_apply_responsive_panel_layout()
	get_viewport().size_changed.connect(_apply_responsive_panel_layout)
	_show_section("welcome")
	call_deferred("_bind_tower_manager")


func _bind_tower_manager() -> void:
	tower_manager = get_parent().get_node_or_null("PowerTowerManager")
	if is_instance_valid(tower_manager):
		refresh_guide()


func _build_interface() -> void:
	root_ui = Control.new()
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root_ui)

	var open_button := Button.new()
	open_button.name = "AdamOpenButton"
	open_button.text = "⚔ آدم"
	open_button.tooltip_text = "افتح دليل آدم — قائد برج القوة"
	open_button.anchor_left = 0.0
	open_button.anchor_right = 0.0
	open_button.anchor_top = 0.0
	open_button.anchor_bottom = 0.0
	open_button.offset_left = 22.0
	open_button.offset_right = 174.0
	open_button.offset_top = 22.0
	open_button.offset_bottom = 76.0
	open_button.add_theme_font_size_override("font_size", 20)
	open_button.add_theme_color_override("font_color", GOLD)
	root_ui.add_child(open_button)
	# The guide button is an explicit open action, not a toggle: pressing it
	# while the panel is already visible must keep the guide open.
	open_button.pressed.connect(open_guide)

	guide_panel = PanelContainer.new()
	guide_panel.name = "AdamPowerTowerPanel"
	guide_panel.anchor_left = 0.02
	guide_panel.anchor_right = 0.52
	guide_panel.anchor_top = 0.12
	guide_panel.anchor_bottom = 0.90
	guide_panel.custom_minimum_size = Vector2(0, 380)
	guide_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = PANEL_BG
	panel_style.border_color = Color(GOLD, 0.88)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(16)
	panel_style.content_margin_left = 18
	panel_style.content_margin_right = 18
	panel_style.content_margin_top = 16
	panel_style.content_margin_bottom = 16
	guide_panel.add_theme_stylebox_override("panel", panel_style)
	root_ui.add_child(guide_panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 9)
	guide_panel.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)

	var heading_box := VBoxContainer.new()
	heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading_box)

	var heading := Label.new()
	heading.text = "آدم"
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", GOLD)
	heading_box.add_child(heading)

	var subtitle := Label.new()
	subtitle.text = "قائد برج X-S-X للقوة — 200 طابق"
	subtitle.add_theme_color_override("font_color", CYAN)
	subtitle.add_theme_font_size_override("font_size", 14)
	heading_box.add_child(subtitle)

	_build_adam_3d_preview(header)

	var close_button := Button.new()
	close_button.name = "AdamHeaderCloseButton"
	close_button.text = "✕"
	close_button.custom_minimum_size = Vector2(42, 42)
	header.add_child(close_button)
	close_button.pressed.connect(close_guide)

	layout.add_child(HSeparator.new())

	var tabs := GridContainer.new()
	tabs.columns = 2
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	layout.add_child(tabs)
	_add_tab(tabs, "التعريف", "welcome")
	_add_tab(tabs, "نظام الطوابق", "floors")
	_add_tab(tabs, "الرتب والمنافسات", "ranks")
	_add_tab(tabs, "المكافآت", "rewards")

	section_title = Label.new()
	section_title.add_theme_font_size_override("font_size", 19)
	section_title.add_theme_color_override("font_color", GOLD)
	layout.add_child(section_title)

	status_text = Label.new()
	status_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_text.add_theme_color_override("font_color", CYAN)
	layout.add_child(status_text)

	body_text = RichTextLabel.new()
	body_text.bbcode_enabled = true
	body_text.fit_content = false
	body_text.scroll_active = true
	body_text.custom_minimum_size = Vector2(0, 150)
	body_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_text.add_theme_color_override("default_color", Color(0.92, 0.94, 0.97, 1.0))
	body_text.add_theme_font_size_override("normal_font_size", 16)
	layout.add_child(body_text)

	var footer := HBoxContainer.new()
	layout.add_child(footer)
	var refresh_button := Button.new()
	refresh_button.text = "تحديث حالة البرج"
	refresh_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(refresh_button)
	refresh_button.pressed.connect(refresh_guide)
	var close_footer := Button.new()
	close_footer.name = "AdamFooterCloseButton"
	close_footer.text = "إغلاق"
	footer.add_child(close_footer)
	close_footer.pressed.connect(close_guide)

	guide_panel.hide()


func _apply_responsive_panel_layout(viewport_width: float = -1.0, viewport_height: float = -1.0) -> void:
	if not is_instance_valid(guide_panel):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var width := viewport_width if viewport_width > 0.0 else viewport_size.x
	var height := viewport_height if viewport_height > 0.0 else viewport_size.y
	var compact_height := height < 520.0
	guide_panel.custom_minimum_size = Vector2.ZERO
	if width < 760.0:
		guide_panel.anchor_left = 0.03
		guide_panel.anchor_right = 0.97
		guide_panel.anchor_top = 0.02 if compact_height else 0.08
		guide_panel.anchor_bottom = 0.98 if compact_height else 0.94
	else:
		guide_panel.anchor_left = 0.02
		guide_panel.anchor_right = 0.52
		guide_panel.anchor_top = 0.04 if compact_height else 0.12
		guide_panel.anchor_bottom = 0.96 if compact_height else 0.90
	body_text.custom_minimum_size.y = 48.0 if compact_height else 180.0
	var layout := guide_panel.get_child(0) as VBoxContainer
	if layout != null:
		layout.add_theme_constant_override("separation", 4 if compact_height else 9)
	for tab_value in _section_buttons.values():
		var tab := tab_value as Button
		if is_instance_valid(tab):
			tab.custom_minimum_size.y = 32.0 if compact_height else 42.0
	var close_button := find_child("AdamHeaderCloseButton", true, false) as Button
	if close_button != null:
		close_button.custom_minimum_size = Vector2(34.0, 34.0) if compact_height else Vector2(42.0, 42.0)
	var preview := find_child("Adam3DPreview", true, false) as Control
	if preview != null:
		preview.custom_minimum_size = Vector2(72.0, 54.0) if compact_height else Vector2(112.0, 138.0)
	var panel_style := guide_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if panel_style != null:
		var margin := 8.0 if compact_height else 18.0
		panel_style.content_margin_left = margin
		panel_style.content_margin_right = margin
		panel_style.content_margin_top = 8.0 if compact_height else 16.0
		panel_style.content_margin_bottom = 8.0 if compact_height else 16.0


func _build_adam_3d_preview(parent: HBoxContainer) -> void:
	var preview_container := SubViewportContainer.new()
	preview_container.name = "Adam3DPreview"
	preview_container.custom_minimum_size = Vector2(112, 138)
	preview_container.size_flags_horizontal = Control.SIZE_SHRINK_END
	preview_container.stretch = true
	parent.add_child(preview_container)

	var viewport := SubViewport.new()
	viewport.name = "AdamCharacterViewport"
	viewport.size = Vector2i(256, 320)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	preview_container.add_child(viewport)

	var stage := Node3D.new()
	stage.name = "AdamPreviewStage"
	viewport.add_child(stage)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.22, 3.15)
	camera.fov = 34.0
	stage.add_child(camera)
	camera.look_at_from_position(camera.position, Vector3(0.0, 1.08, 0.0), Vector3.UP)
	camera.current = true

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-24.0, -28.0, 0.0)
	key_light.light_energy = 1.35
	stage.add_child(key_light)

	var fill_light := OmniLight3D.new()
	fill_light.position = Vector3(-1.1, 1.7, 1.8)
	fill_light.light_color = GOLD
	fill_light.light_energy = 0.45
	fill_light.omni_range = 4.0
	stage.add_child(fill_light)

	preview_model = CharacterModelScript.new() as Node3D
	if preview_model == null:
		push_warning("SYSTEM Adam: character model script could not be instantiated.")
		return
	preview_model.name = "Adam3DCharacter"
	stage.add_child(preview_model)
	preview_model.call("configure", {
		"name": "آدم",
		"gender": "male",
		"age": 35,
		"age_group": "adult",
		"body_type": "athletic",
		"height_type": "tall",
		"skin_tone": "olive",
		"hair_style": "short",
		"hair_color": "black",
		"eye_color": "brown",
		"face_shape": "sharp",
		"job": "power_tower_leader",
		"world_id": "modern",
		"is_player_character": false,
		"enable_idle_blink": true,
		"require_dedicated_model": true,
		"model_path": "res://assets/characters/assistants/desktop/SYSTEM_Adam_Cinematic.glb",
		"model_path_mobile": "res://assets/characters/assistants/mobile/SYSTEM_Adam_Mobile.glb"
	}, 2)
	preview_model.rotation.y = PI
	preview_model.scale = Vector3.ONE * 0.88
	if preview_model.has_method("set_activity"):
		preview_model.call("set_activity", "idle")
	if preview_model.has_method("set_facial_expression"):
		preview_model.call("set_facial_expression", "serious")


func _process(delta: float) -> void:
	if not is_instance_valid(preview_model):
		return
	_preview_time += delta
	preview_model.rotation.y = PI + sin(_preview_time * 0.26) * 0.045


func _add_tab(parent: GridContainer, title: String, section_id: String) -> void:
	var button := Button.new()
	button.name = "AdamTab_" + section_id
	button.text = title
	button.custom_minimum_size = Vector2(112, 42)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.toggle_mode = true
	button.add_theme_color_override("font_color", MUTED)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.pressed.connect(_show_section.bind(section_id))
	parent.add_child(button)
	_section_buttons[section_id] = button


func toggle_panel() -> void:
	if not is_instance_valid(guide_panel):
		return
	guide_panel.visible = not guide_panel.visible
	if guide_panel.visible:
		_close_other_guide()
		refresh_guide()


func open_guide(section_id: String = "welcome") -> void:
	if not is_instance_valid(guide_panel):
		return
	_close_other_guide()
	guide_panel.show()
	_show_section(section_id)


func close_guide() -> void:
	if is_instance_valid(guide_panel):
		guide_panel.hide()


func _close_other_guide() -> void:
	var miyar_ui := get_parent().get_node_or_null("MiyarGuideUI")
	if is_instance_valid(miyar_ui) and miyar_ui.has_method("close_guide"):
		miyar_ui.call("close_guide")


func refresh_guide() -> void:
	_show_section(active_section)


func _show_section(section_id: String) -> void:
	active_section = section_id
	if is_instance_valid(preview_model) and preview_model.has_method("set_facial_expression"):
		preview_model.call("set_facial_expression", "serious" if section_id in ["floors", "ranks"] else "happy")
	if not is_instance_valid(body_text) or not is_instance_valid(section_title):
		return
	for key in _section_buttons:
		var tab: Button = _section_buttons[key]
		tab.set_pressed_no_signal(key == section_id)
		tab.add_theme_color_override("font_color", GOLD if key == section_id else MUTED)

	var tower_status := _get_tower_status()
	status_text.text = _status_summary(tower_status)
	match section_id:
		"floors":
			section_title.text = "رحلة البرج — 200 طابق"
			body_text.text = "[b]كل طابق يرفع مستوى التحدي.[/b]\n\nالمنافسات الرسمية فردية 1 ضد 1 بين لاعبين. لا توجد فرق ولا خصوم آليون بدلاء عن اللاعب. الطوابق الخاصة تتضمن مواجهات النخبة والزعماء وفق قواعد البرج."
		"ranks":
			section_title.text = "الرتب وسجل المنافسات"
			var career := _get_career_status()
			body_text.text = "[b]رتبتك الحالية: %s[/b]\n\nسلم الرتب: F → E → D → C → B → A → S → SS → SSS\n\nالانتصارات: %s\nالخسائر: %s\nالخسائر المتتالية: %s من %s\n\nيُحدّث نظام البرج الرتبة والسجل بعد اعتماد نتيجة المواجهة." % [
				str(career.get("rank", "F")),
				str(career.get("total_wins", 0)),
				str(career.get("total_losses", 0)),
				str(career.get("consecutive_losses", 0)),
				str(career.get("max_consecutive_losses", 3))
			]
		"rewards":
			section_title.text = "مكافآت الطابق القادم"
			body_text.text = _next_floor_reward_text(tower_status)
		_:
			section_title.text = "مرحباً بك في برج القوة"
			body_text.text = "[b]أنا آدم، قائد برج X-S-X للقوة.[/b]\n\nأشرح لك نظام الطوابق والمواجهات الفردية والرتب وسجل الإنجازات والمكافآت. البرج مستقل عن أبراج بغداد ويتكون من 200 طابق.\n\n[color=#eab856]هذه الواجهة للتعريف وعرض حالة البرج فقط؛ بدء المواجهات واعتماد نتائجها وصرف المكافآت يبقى من أنظمة البرج الرسمية.[/color]"
	guide_opened.emit(section_id)


func _get_tower_status() -> Dictionary:
	if not is_instance_valid(tower_manager) or not tower_manager.has_method("get_tower_status"):
		return {}
	return tower_manager.call("get_tower_status")


func _get_career_status() -> Dictionary:
	if not is_instance_valid(tower_manager) or not tower_manager.has_method("get_duel_career_status"):
		return {}
	return tower_manager.call("get_duel_career_status")


func _status_summary(status: Dictionary) -> String:
	if status.is_empty():
		return "حالة البرج غير متاحة حالياً."
	return "التقدم: %s / %s طابق   •   الرتبة: %s   •   التالي: %s" % [
		str(status.get("highest_cleared_floor", 0)),
		str(status.get("max_floors", 200)),
		str(status.get("highest_rank", "F")),
		str(status.get("next_floor", 1))
	]


func _next_floor_reward_text(status: Dictionary) -> String:
	if status.is_empty() or not is_instance_valid(tower_manager) or not tower_manager.has_method("get_floor_data"):
		return "بيانات المكافآت غير متاحة حالياً."
	var next_floor := int(status.get("next_floor", 1))
	if next_floor <= 0:
		return "[b]أكملت جميع طوابق البرج![/b]\n\nسجل إنجازك محفوظ في نظام البرج."
	var floor_data: Dictionary = tower_manager.call("get_floor_data", next_floor)
	if floor_data.is_empty():
		return "تعذر قراءة بيانات الطابق القادم."
	var items: Array = floor_data.get("reward_items", [])
	var item_names := PackedStringArray()
	for item in items:
		item_names.append(str(item))
	var item_names_text := ", ".join(item_names) if not item_names.is_empty() else "لا توجد عناصر إضافية"
	return "[b]الطابق %s[/b]\nالرتبة المرتبطة: %s\nالخبرة: %s XP\nرصيد SYSTEM: %s\nالعناصر: %s\n\nهذه معاينة للمكافآت؛ لا يتم صرفها من لوحة آدم." % [
		str(next_floor),
		str(floor_data.get("rank", "F")),
		str(floor_data.get("reward_xp", 0)),
		str(floor_data.get("reward_credits", 0)),
		item_names_text
	]
