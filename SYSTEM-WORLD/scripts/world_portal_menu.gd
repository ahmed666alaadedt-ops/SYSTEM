extends CanvasLayer
class_name WorldPortalMenu

## This panel is informational only. World travel is performed by physical
## star gates in Baghdad, never by selecting a destination from a menu.

var toggle_button: Button
var portal_panel: PanelContainer
var gate_status_label: Label


func _ready() -> void:
	layer = 20
	call_deferred("_build_interface")


func _build_interface() -> void:
	var root := Control.new()
	root.name = "WorldPortalInterface"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)

	toggle_button = Button.new()
	toggle_button.name = "WorldsToggleButton"
	toggle_button.text = "بوابات العوالم"
	toggle_button.position = Vector2(20, 25)
	toggle_button.custom_minimum_size = Vector2(190, 55)
	toggle_button.add_theme_font_size_override("font_size", 20)
	root.add_child(toggle_button)
	toggle_button.pressed.connect(_toggle_panel)
	toggle_button.hide() # The unified navigation HUD owns the visible worlds shortcut.

	portal_panel = PanelContainer.new()
	portal_panel.name = "WorldPortalPanel"
	portal_panel.position = Vector2(20, 90)
	portal_panel.custom_minimum_size = Vector2(330, 280)
	root.add_child(portal_panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	portal_panel.add_child(content)

	var title := Label.new()
	title.text = "مركز العبور بين العوالم"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	content.add_child(title)

	var message := Label.new()
	message.name = "GateTravelRules"
	message.text = "كل بوابات الانتقال موجودة فعلياً في مركز بغداد.\nاقترب من البوابة وادخل منطقة تفعيلها للانتقال.\nلا يمكن اختيار عالم آخر مباشرة من القائمة."
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size = Vector2(300, 90)
	content.add_child(message)

	gate_status_label = Label.new()
	gate_status_label.name = "GateStatus"
	gate_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gate_status_label.custom_minimum_size = Vector2(300, 100)
	content.add_child(gate_status_label)

	var close_button := Button.new()
	close_button.name = "CloseWorldPortalPanel"
	close_button.text = "إغلاق"
	close_button.custom_minimum_size.y = 44.0
	close_button.pressed.connect(_toggle_panel)
	content.add_child(close_button)

	_refresh_gate_status()
	portal_panel.hide()


func refresh_status() -> void:
	_refresh_gate_status()


func _refresh_gate_status() -> void:
	if gate_status_label == null:
		return
	var gates := get_node_or_null("/root/GreedIslandStarGates")
	if gates == null:
		gate_status_label.text = "حالة مركز بغداد: يجري تجهيز البوابات."
		return
	var hub_ready := bool(gates.get("gates_created"))
	var season_open := bool(gates.get("greed_island_season_open"))
	var hub_text := "جاهز" if hub_ready else "قيد التجهيز"
	var island_text := "مفتوحة بعد استيفاء المفاتيح" if season_open else "مغلقة حالياً بانتظار الموسم"
	gate_status_label.text = "مركز البوابات في بغداد: %s\nبوابة عالم الخيال: ضمن المركز\nبوابة التاريخ والحضارات: ضمن المركز\nبوابة جزيرة الطمع: %s\nالعودة من الجزيرة: عبر منارة العودة، وليست بوابة نجمية." % [hub_text, island_text]


func _toggle_panel() -> void:
	if portal_panel != null:
		portal_panel.visible = not portal_panel.visible
		if portal_panel.visible:
			_refresh_gate_status()
