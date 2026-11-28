extends CanvasLayer
class_name SYSTEMWorldNavigationHUD

## Unified in-world navigation shortcuts. Each action delegates to the existing
## feature panel/manager; this HUD does not create duplicate game systems.

var _buttons: Dictionary = {}
var _ready_to_route := false

func _ready() -> void:
	layer = 30
	_build_navigation()
	set_process(true)

func _process(_delta: float) -> void:
	if _ready_to_route:
		set_process(false)
		return
	var main := get_parent()
	if main == null:
		return
	_ready_to_route = true
	for key in _buttons:
		_buttons[key].disabled = false

func _build_navigation() -> void:
	var root := Control.new()
	root.name = "WorldNavigationRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)

	var bar := HBoxContainer.new()
	bar.name = "WorldNavigationBar"
	bar.anchor_left = 1.0
	bar.anchor_right = 1.0
	bar.offset_left = -760.0
	bar.offset_top = 16.0
	bar.offset_right = -16.0
	bar.offset_bottom = 66.0
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation", 7)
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
	button.custom_minimum_size = Vector2(94.0, 46.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(_on_navigation_pressed.bind(key))
	parent.add_child(button)
	_buttons[key] = button

func _on_navigation_pressed(key: String) -> void:
	var main := get_parent()
	if main == null:
		return
	match key:
		"map":
			var map_ui := main.get_node_or_null("SYSTEMWorldMapUI")
			if map_ui != null and map_ui.has_method("_open_map"):
				map_ui.call("_open_map")
			else:
				_show_feedback("الخريطة قيد التهيئة، حاول بعد لحظات.")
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
	for node_name in ["SYSTEMWorldMapUI", "SYSTEMInventoryPanel", "HunterGuildMenu", "AccountMenu", "WorldPortalMenu", "BaghdadTowerOperationsManager"]:
		var node := main.get_node_or_null(node_name)
		if node == null:
			continue
		for child in node.get_children():
			if child is Control and child.visible:
				child.hide()
		var panel := node.get("panel")
		if panel is Control:
			panel.hide()
		var map_panel := node.get("map_panel")
		if map_panel is Control:
			map_panel.hide()
		var guild_panel := node.get("guild_panel")
		if guild_panel is Control:
			guild_panel.hide()
		var account_panel := node.get("account_panel")
		if account_panel is Control:
			account_panel.hide()
		var portal_panel := node.get("portal_panel")
		if portal_panel is Control:
			portal_panel.hide()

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
