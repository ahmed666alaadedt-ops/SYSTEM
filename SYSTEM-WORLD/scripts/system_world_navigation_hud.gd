extends CanvasLayer
class_name SYSTEMWorldNavigationHUD

## Touch-friendly in-world navigation. Existing gameplay managers remain authoritative.

var _buttons: Dictionary = {}
var _map_panel: PanelContainer
var _map_content: VBoxContainer
var _map_status: Label
var _settings_panel: PanelContainer
var _settings_status: Label
var _master_volume_slider: HSlider
var _master_volume_label: Label
var _master_bus_index := -1

func _ready() -> void:
	layer = 30
	_build_navigation()
	_build_map_panel()
	_build_settings_panel()

func _build_navigation() -> void:
	var root := Control.new()
	root.name = "WorldNavigationRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)

	var scroll := ScrollContainer.new()
	scroll.name = "WorldNavigationScroll"
	scroll.anchor_left = 0.01
	scroll.anchor_right = 0.99
	scroll.offset_top = 8.0
	scroll.offset_bottom = 62.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var bar := HBoxContainer.new()
	bar.name = "WorldNavigationBar"
	bar.add_theme_constant_override("separation", 6)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(bar)

	_add_button(bar, "map", "الخريطة")
	_add_button(bar, "inventory", "الحقيبة")
	_add_button(bar, "missions", "مهام نقابة الصيادين")
	_add_button(bar, "shop", "المتجر")
	_add_button(bar, "profile", "حسابي")
	_add_button(bar, "worlds", "العوالم")
	_add_button(bar, "settings", "الإعدادات")
	_add_button(bar, "global_chat", "الدردشة العالمية")
	_add_button(bar, "clan_chat", "دردشة الفريق")
	_add_button(bar, "clans", "الكلانات")
	_add_button(bar, "friends", "الأصدقاء")
	_add_button(bar, "character", "تعديل الشخصية")
	_add_button(bar, "close", "إغلاق")

func _add_button(parent: HBoxContainer, key: String, caption: String) -> void:
	var button := Button.new()
	button.name = "Navigation_" + key
	button.text = caption
	button.custom_minimum_size = Vector2(132.0 if key == "missions" else 104.0, 48.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_stretch_ratio = 1.0
	button.add_theme_font_size_override("font_size", 13)
	button.pressed.connect(_on_navigation_pressed.bind(key))
	parent.add_child(button)
	_buttons[key] = button

func _build_map_panel() -> void:
	_map_panel = PanelContainer.new()
	_map_panel.name = "WorldMapOverviewPanel"
	_map_panel.set_anchors_preset(Control.PRESET_CENTER)
	_map_panel.position = Vector2(-230.0, -205.0)
	_map_panel.size = Vector2(460.0, 410.0)
	_map_panel.custom_minimum_size = Vector2(460.0, 410.0)
	add_child(_map_panel)

	_map_content = VBoxContainer.new()
	_map_content.add_theme_constant_override("separation", 8)
	_map_panel.add_child(_map_content)

	var header := HBoxContainer.new()
	_map_content.add_child(header)
	var title := Label.new()
	title.text = "خريطة العالم"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "إغلاق"
	header.add_child(close_button)
	close_button.pressed.connect(_map_panel.hide)

	_map_status = Label.new()
	_map_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_content.add_child(_map_status)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_content.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.name = "DiscoveredMapEntries"
	scroll.add_child(entries)
	_map_content.set_meta("entries", entries)
	_map_panel.hide()

func _build_settings_panel() -> void:
	_settings_panel = PanelContainer.new()
	_settings_panel.name = "WorldSettingsPanel"
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	_settings_panel.position = Vector2(-190.0, -125.0)
	_settings_panel.size = Vector2(380.0, 250.0)
	_settings_panel.custom_minimum_size = Vector2(380.0, 250.0)
	add_child(_settings_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_settings_panel.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "إعدادات اللعب"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "إغلاق"
	header.add_child(close_button)
	close_button.pressed.connect(_settings_panel.hide)

	var camera_button := Button.new()
	camera_button.name = "ToggleCameraView"
	camera_button.text = "تبديل منظور الكاميرا"
	camera_button.custom_minimum_size.y = 48.0
	camera_button.pressed.connect(_toggle_camera_view)
	column.add_child(camera_button)

	_master_bus_index = AudioServer.get_bus_index("Master")
	_master_volume_label = Label.new()
	_master_volume_label.name = "MasterVolumeLabel"
	_master_volume_label.text = "مستوى الصوت"
	column.add_child(_master_volume_label)
	_master_volume_slider = HSlider.new()
	_master_volume_slider.name = "MasterVolumeSlider"
	_master_volume_slider.min_value = 0.0
	_master_volume_slider.max_value = 100.0
	_master_volume_slider.step = 1.0
	_master_volume_slider.custom_minimum_size.y = 32.0
	_master_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _master_bus_index >= 0:
		_master_volume_slider.value = db_to_linear(AudioServer.get_bus_volume_db(_master_bus_index)) * 100.0
		_master_volume_slider.value_changed.connect(_on_master_volume_changed)
	else:
		_master_volume_slider.editable = false
		_master_volume_label.text = "التحكم بالصوت غير متاح"
	column.add_child(_master_volume_slider)
	_update_master_volume_label()

	_settings_status = Label.new()
	_settings_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_settings_status)
	_refresh_settings_status()
	_settings_panel.hide()

func _toggle_map_panel(main: Node) -> void:
	if _map_panel == null:
		return
	if _map_panel.visible:
		_map_panel.hide()
		return
	_refresh_map_panel(main)
	_map_panel.show()

func _refresh_map_panel(main: Node) -> void:
	var map_manager := main.get_node_or_null("WorldMapManager")
	if map_manager == null or not map_manager.has_method("get_map_snapshot"):
		_map_status.text = "بيانات الخريطة غير متاحة حالياً."
		return
	var world_id := ""
	if main.has_method("get_current_map_world_id"):
		world_id = str(main.call("get_current_map_world_id"))
	if world_id.is_empty():
		_map_status.text = "تعذر تحديد العالم الحالي لعرض الخريطة."
		return
	var snapshot: Dictionary = map_manager.call("get_map_snapshot", world_id)
	var regions: Array = snapshot.get("discovered_regions", [])
	var locations: Array = snapshot.get("discovered_locations", [])
	var markers: Array = snapshot.get("personal_markers", [])
	_map_status.text = "المناطق المكتشفة: %d | المواقع: %d | علاماتك: %d" % [regions.size(), locations.size(), markers.size()]
	var entries := _map_content.get_meta("entries") as VBoxContainer
	if entries == null:
		return
	for child in entries.get_children():
		child.queue_free()
	if locations.is_empty() and markers.is_empty():
		var empty := Label.new()
		empty.text = "استكشف العالم لاكتشاف المواقع وإضافتها إلى خريطتك."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entries.add_child(empty)
	for location in locations:
		if typeof(location) != TYPE_DICTIONARY:
			continue
		var item := Label.new()
		item.text = "• " + str(location.get("name", "موقع مكتشف"))
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entries.add_child(item)
	for marker in markers:
		if typeof(marker) != TYPE_DICTIONARY:
			continue
		var item := Label.new()
		item.text = "علامتك: " + str(marker.get("label", "علامة شخصية"))
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entries.add_child(item)

func _on_navigation_pressed(key: String) -> void:
	var main := get_parent()
	if main == null:
		return
	match key:
		"map":
			_toggle_map_panel(main)
		"inventory":
			_toggle_manager_panel(main, "SYSTEMInventoryPanel", "_toggle_panel", "الحقيبة غير جاهزة حالياً.")
		"missions":
			_toggle_manager_panel(main, "HunterGuildMenu", "_toggle_panel", "واجهة المهام غير متاحة حالياً.")
		"shop":
			var towers := main.get_node_or_null("BaghdadTowerOperationsManager")
			if towers != null and towers.has_method("open_tower"):
				towers.call("open_tower", "shopping_tower_baghdad")
			else:
				_show_feedback("متجر برج بغداد غير جاهز حالياً.")
		"profile":
			_toggle_manager_panel(main, "AccountMenu", "_toggle_panel", "واجهة الحساب غير متاحة حالياً.")
		"worlds":
			_toggle_manager_panel(main, "WorldPortalMenu", "_toggle_panel", "مركز العوالم غير متاح حالياً.")
			var portal_menu := main.get_node_or_null("WorldPortalMenu")
			if portal_menu != null and portal_menu.has_method("refresh_status"):
				portal_menu.call("refresh_status")
		"settings":
			_settings_panel.visible = not _settings_panel.visible
			if _settings_panel.visible:
				_refresh_settings_status()
		"global_chat":
			_open_social_channel(main, "global")
		"friends":
			_open_social_channel(main, "friends")
		"clan_chat":
			var clan := main.get_node_or_null("ClanManager")
			if clan != null and clan.has_method("open_clan_chat"):
				clan.call("open_clan_chat")
			else:
				_show_feedback("دردشة الفريق غير متاحة حالياً.")
		"clans":
			_toggle_manager_panel(main, "ClanManager", "_toggle_panel", "واجهة الكلانات غير متاحة حالياً.")
		"character":
			_toggle_manager_panel(main, "SYSTEMPlayerCharacterCreator", "_toggle_panel", "تعديل الشخصية غير متاح حالياً.")
		"close":
			_close_open_panels(main)


func _open_social_channel(main: Node, channel: String) -> void:
	var social := main.get_node_or_null("SocialChat")
	if social == null:
		_show_feedback("مركز الأصدقاء والدردشة غير متاح حالياً.")
		return
	var social_panel: Control = social.get("social_panel")
	if social_panel != null and not social_panel.visible and social.has_method("_toggle_panel"):
		social.call("_toggle_panel")
	if channel == "global" and social.has_method("_show_global_chat"):
		social.call("_show_global_chat")
	elif channel == "friends" and social.has_method("_show_friends"):
		social.call("_show_friends")

func _toggle_manager_panel(main: Node, node_name: String, method_name: String, error_message: String) -> void:
	var manager := main.get_node_or_null(node_name)
	if manager != null and manager.has_method(method_name):
		manager.call(method_name)
	else:
		_show_feedback(error_message)

func _toggle_camera_view() -> void:
	var main := get_parent()
	if main == null or not main.has_method("update_camera_mode"):
		_show_feedback("إعداد الكاميرا غير متاح حالياً.")
		return
	main.set("first_person", not bool(main.get("first_person")))
	main.call("update_camera_mode")
	_refresh_settings_status()

func _on_master_volume_changed(value: float) -> void:
	if _master_bus_index < 0:
		return
	AudioServer.set_bus_volume_db(_master_bus_index, linear_to_db(maxf(clampf(value / 100.0, 0.0, 1.0), 0.0001)))
	_update_master_volume_label()


func _update_master_volume_label() -> void:
	if _master_bus_index < 0 or _master_volume_label == null or _master_volume_slider == null:
		return
	_master_volume_label.text = "مستوى الصوت: %d%%" % int(round(_master_volume_slider.value))


func _refresh_settings_status() -> void:
	if _settings_status == null:
		return
	var main := get_parent()
	if main == null:
		return
	var first_person := bool(main.get("first_person"))
	_settings_status.text = "المنظور الحالي: " + ("الشخص الأول" if first_person else "الشخص الثالث")

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	var main := get_parent()
	if main == null or not _has_open_panels(main):
		return
	_close_open_panels(main)
	get_viewport().set_input_as_handled()


func _has_open_panels(main: Node) -> bool:
	if _map_panel.visible or _settings_panel.visible:
		return true
	var panel_properties := {
		"SYSTEMInventoryPanel": ["panel"],
		"HunterGuildMenu": ["guild_panel"],
		"AccountMenu": ["account_panel"],
		"WorldPortalMenu": ["portal_panel"],
		"BaghdadTowerOperationsManager": ["panel"],
		"ClanManager": ["clan_panel", "clan_chat_panel"],
		"SocialChat": ["social_panel"]
	}
	for node_name in panel_properties:
		var node := main.get_node_or_null(node_name)
		if node == null:
			continue
		for property_name in panel_properties[node_name]:
			if _has_property(node, property_name):
				var panel: Variant = node.get(property_name)
				if panel is Control and panel.visible:
					return true
	return false


func _close_open_panels(main: Node) -> void:
	_map_panel.hide()
	_settings_panel.hide()
	var panel_properties := {
		"SYSTEMInventoryPanel": ["panel"],
		"HunterGuildMenu": ["guild_panel"],
		"AccountMenu": ["account_panel"],
		"WorldPortalMenu": ["portal_panel"],
		"BaghdadTowerOperationsManager": ["panel"]
	}
	for node_name in panel_properties:
		var node := main.get_node_or_null(node_name)
		if node == null:
			continue
		for property_name in panel_properties[node_name]:
			if _has_property(node, property_name):
				var panel: Variant = node.get(property_name)
				if panel is Control:
					panel.hide()

func _has_property(target: Object, property_name: String) -> bool:
	for property_info in target.get_property_list():
		if str(property_info.get("name", "")) == property_name:
			return true
	return false

func _show_feedback(message: String) -> void:
	var toast := Label.new()
	toast.text = message
	toast.position = Vector2(24.0, 72.0)
	toast.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
	toast.add_theme_font_size_override("font_size", 17)
	add_child(toast)
	get_tree().create_timer(2.5).timeout.connect(func():
		if is_instance_valid(toast):
			toast.queue_free()
	)
