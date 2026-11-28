extends CanvasLayer
class_name SYSTEMWorldNavigationHUD

## Unified in-world shortcuts. Existing managers remain the source of truth.

var _buttons: Dictionary = {}
var _ready_to_route := false
var _map_panel: PanelContainer
var _map_content: VBoxContainer
var _map_status: Label

func _ready() -> void:
	layer = 30
	_build_navigation()
	_build_map_panel()
	set_process(true)

func _process(_delta: float) -> void:
	if _ready_to_route:
		set_process(false)
		return
	if get_parent() == null:
		return
	_ready_to_route = true
	for button in _buttons.values():
		button.disabled = false

func _build_navigation() -> void:
	var root := Control.new()
	root.name = "WorldNavigationRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)

	var bar := HBoxContainer.new()
	bar.name = "WorldNavigationBar"
	bar.anchor_left = 0.02
	bar.anchor_right = 0.98
	bar.offset_top = 12.0
	bar.offset_bottom = 62.0
	bar.add_theme_constant_override("separation", 5)
	root.add_child(bar)

	_add_button(bar, "map", "الخريطة")
	_add_button(bar, "inventory", "الحقيبة")
	_add_button(bar, "missions", "المهام")
	_add_button(bar, "shop", "المتجر")
	_add_button(bar, "profile", "حسابي")
	_add_button(bar, "worlds", "العوالم")
	_add_button(bar, "close", "إغلاق")

func _add_button(parent: HBoxContainer, key: String, caption: String) -> void:
	var button := Button.new()
	button.name = "Navigation_" + key
	button.text = caption
	button.custom_minimum_size = Vector2(72.0, 46.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 14)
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
	title.text = "خريطة العالم — بغداد"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "إغلاق"
	header.add_child(close_button)
	close_button.pressed.connect(func(): _map_panel.hide())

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
		empty.text = "استكشف بغداد لاكتشاف المواقع وإضافتها إلى خريطتك."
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
			var inventory := main.get_node_or_null("SYSTEMInventoryPanel")
			if inventory != null and inventory.has_method("_toggle_panel"):
				inventory.call("_toggle_panel")
			else:
				_show_feedback("الحقيبة غير جاهزة حالياً.")
		"missions":
			var guild := main.get_node_or_null("HunterGuildMenu")
			if guild != null and guild.has_method("_toggle_panel"):
				guild.call("_toggle_panel")
			else:
				_show_feedback("واجهة المهام غير متاحة حالياً.")
		"shop":
			var towers := main.get_node_or_null("BaghdadTowerOperationsManager")
			if towers != null and towers.has_method("open_tower"):
				towers.call("open_tower", "shopping_tower_baghdad")
			else:
				_show_feedback("متجر برج بغداد غير جاهز حالياً.")
		"profile":
			var account := main.get_node_or_null("AccountMenu")
			if account != null and account.has_method("_toggle_panel"):
				account.call("_toggle_panel")
			else:
				_show_feedback("واجهة الحساب غير متاحة حالياً.")
		"worlds":
			var portals := main.get_node_or_null("WorldPortalMenu")
			if portals != null and portals.has_method("_toggle_panel"):
				portals.call("_toggle_panel")
			else:
				_show_feedback("مركز العوالم غير متاح حالياً.")
		"close":
			_close_open_panels(main)

func _close_open_panels(main: Node) -> void:
	if _map_panel != null:
		_map_panel.hide()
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
			var panel: Variant = node.get(property_name)
			if panel is Control:
				panel.hide()

func _show_feedback(message: String) -> void:
	var toast := Label.new()
	toast.text = message
	toast.position = Vector2(24.0, 78.0)
	toast.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42))
	toast.add_theme_font_size_override("font_size", 17)
	add_child(toast)
	var timer := get_tree().create_timer(2.5)
	timer.timeout.connect(func():
		if is_instance_valid(toast):
			toast.queue_free()
	)
