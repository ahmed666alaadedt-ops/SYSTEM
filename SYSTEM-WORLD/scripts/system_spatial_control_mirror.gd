extends Node
class_name SYSTEMSpatialControlMirror

const CONTROL_DEPTH := 1.62
const MAX_VISIBLE_ROWS := 8

var model_panel: Control
var model_content: Control
var title_source: Label
var credits_source: Label
var status_source: Label
var _camera: Camera3D
var _root: Node3D
var _hits: Array[Dictionary] = []
var _items: Array = []
var _page := 0
var _connected_models: Array[WeakRef] = []

func configure(panel: Control, content: Control, title: Label, credits: Label, status: Label) -> void:
	model_panel = panel
	model_content = content
	title_source = title
	credits_source = credits
	status_source = status
	set_process(true)
	call_deferred("refresh")

func _process(_delta: float) -> void:
	if not is_instance_valid(model_panel):
		_hide_root()
		return
	if not model_panel.visible:
		_hide_root()
		return
	var active_camera := get_viewport().get_camera_3d()
	if not is_instance_valid(active_camera):
		return
	if active_camera != _camera or not is_instance_valid(_root):
		refresh()

func _exit_tree() -> void:
	_hide_root()

func get_spatial_root() -> Node3D:
	return _root if is_instance_valid(_root) else null

func refresh() -> void:
	if not is_instance_valid(model_panel) or not model_panel.visible:
		_hide_root()
		return
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		return
	_build_page()

func _hide_root() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_hits.clear()

func _build_page() -> void:
	_hide_root()
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var top_left := _camera.to_local(_camera.project_position(Vector2.ZERO, CONTROL_DEPTH))
	var bottom_right := _camera.to_local(_camera.project_position(viewport_size, CONTROL_DEPTH))
	var view_width := absf(bottom_right.x - top_left.x)
	var view_height := absf(top_left.y - bottom_right.y)
	var panel_width := minf(2.65, maxf(0.92, view_width * 0.86))
	var panel_height := minf(1.92, maxf(1.35, view_height * 0.86))

	_root = Node3D.new()
	_root.name = "SYSTEMBaghdadTowerOperationsSpatialUI"
	_camera.add_child(_root)
	_add_panel_backing(panel_width, panel_height)
	_add_text(str(title_source.text) if is_instance_valid(title_source) else "SYSTEM", Vector2(0.0, panel_height * 0.5 - 0.12), panel_width * 0.78, 20, Color(0.95, 0.82, 0.48))
	_add_text(str(credits_source.text) if is_instance_valid(credits_source) else "", Vector2(0.0, panel_height * 0.5 - 0.25), panel_width * 0.82, 13, Color(0.72, 0.86, 1.0))
	_add_text(str(status_source.text) if is_instance_valid(status_source) else "", Vector2(0.0, panel_height * 0.5 - 0.42), panel_width * 0.82, 12, Color(0.88, 0.91, 0.98))
	_add_button("إغلاق", Vector2(panel_width * 0.5 - 0.20, panel_height * 0.5 - 0.12), Vector2(0.30, 0.105), func(): model_panel.hide(), true)

	_items.clear()
	if is_instance_valid(model_content):
		_collect_controls(model_content, _items)
	var page_count := maxi(1, ceili(float(_items.size()) / float(MAX_VISIBLE_ROWS)))
	_page = clampi(_page, 0, page_count - 1)
	var start_index := _page * MAX_VISIBLE_ROWS
	var visible_count := mini(MAX_VISIBLE_ROWS, maxi(0, _items.size() - start_index))
	var row_start_y := panel_height * 0.5 - 0.62
	var row_step := minf(0.135, (panel_height - 0.84) / float(MAX_VISIBLE_ROWS))
	for row_index in range(visible_count):
		var item: Control = _items[start_index + row_index]
		var center := Vector2(0.0, row_start_y - float(row_index) * row_step)
		_add_control_row(item, center, panel_width * 0.82, row_step * 0.82)
	if page_count > 1:
		_add_button("السابق", Vector2(-panel_width * 0.22, -panel_height * 0.5 + 0.12), Vector2(panel_width * 0.30, 0.09), Callable(self, "_change_page").bind(-1), _page > 0)
		_add_button("التالي", Vector2(panel_width * 0.22, -panel_height * 0.5 + 0.12), Vector2(panel_width * 0.30, 0.09), Callable(self, "_change_page").bind(1), _page < page_count - 1)
		_add_text("%d / %d" % [_page + 1, page_count], Vector2(0.0, -panel_height * 0.5 + 0.12), panel_width * 0.16, 12, Color.WHITE)

func _collect_controls(parent: Node, output: Array) -> void:
	for child in parent.get_children():
		if child == title_source or child == credits_source or child == status_source:
			continue
		if child is Control and not (child as Control).visible:
			continue
		if child is CheckBox or child is OptionButton or child is SpinBox or child is HSlider or child is LineEdit or child is Button or child is Label:
			if child is Button and str((child as Button).text) == "إغلاق":
				continue
			output.append(child)
		elif child is Control:
			_collect_controls(child, output)

func _add_control_row(item: Control, center: Vector2, width: float, height: float) -> void:
	if item is CheckBox:
		var check := item as CheckBox
		var check_text := ("✓ " if check.button_pressed else "□ ") + check.text
		_add_button(check_text, center, Vector2(width, height), func(): _toggle_check(check), not check.disabled)
	elif item is OptionButton:
		var option := item as OptionButton
		var selected_text := option.get_item_text(option.selected) if option.item_count > 0 and option.selected >= 0 else "اختر"
		_add_text(option.name + " | " + selected_text, center, width * 0.66, 12, Color.WHITE)
		_add_button("‹", center + Vector2(-width * 0.40, 0.0), Vector2(width * 0.12, height), func(): _step_option(option, -1), option.disabled or option.item_count <= 1)
		_add_button("›", center + Vector2(width * 0.40, 0.0), Vector2(width * 0.12, height), func(): _step_option(option, 1), option.disabled or option.item_count <= 1)
	elif item is SpinBox:
		var spin := item as SpinBox
		_add_text("%s: %s" % [spin.name, str(spin.value)], center, width * 0.66, 13, Color.WHITE)
		_add_button("−", center + Vector2(-width * 0.40, 0.0), Vector2(width * 0.12, height), func(): _step_spin(spin, -1), spin.editable == false or spin.value <= spin.min_value)
		_add_button("+", center + Vector2(width * 0.40, 0.0), Vector2(width * 0.12, height), func(): _step_spin(spin, 1), spin.editable == false or spin.value >= spin.max_value)
	elif item is HSlider:
		var slider := item as HSlider
		_add_text("%s: %.1f" % [slider.name, slider.value], center, width * 0.66, 13, Color.WHITE)
		_add_button("−", center + Vector2(-width * 0.40, 0.0), Vector2(width * 0.12, height), func(): _step_slider(slider, -1), slider.editable == false or slider.value <= slider.min_value)
		_add_button("+", center + Vector2(width * 0.40, 0.0), Vector2(width * 0.12, height), func(): _step_slider(slider, 1), slider.editable == false or slider.value >= slider.max_value)
	elif item is LineEdit:
		var line := item as LineEdit
		_add_button("%s: %s" % [line.placeholder_text if not line.placeholder_text.is_empty() else "إدخال", line.text], center, Vector2(width, height), func(): _open_line_edit(line), line.editable == false)
	elif item is Button:
		var button := item as Button
		_add_button(button.text, center, Vector2(width, height), func(): button.pressed.emit(), not button.disabled)
	elif item is Label:
		var label := item as Label
		if not label.text.is_empty():
			_add_text(label.text, center, width, 13, Color(0.84, 0.91, 1.0))

func _add_panel_backing(width: float, height: float) -> void:
	var backing := MeshInstance3D.new()
	backing.name = "TowerOperationsPanelMesh3D"
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	backing.mesh = quad
	backing.position = Vector3(0.0, 0.0, -CONTROL_DEPTH)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.018, 0.035, 0.075, 0.94)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	backing.material_override = material
	_root.add_child(backing)

func _add_text(value: String, center: Vector2, width: float, font_size: int, tint: Color) -> void:
	if value.is_empty():
		return
	var label := Label3D.new()
	label.text = value
	label.font_size = font_size
	label.pixel_size = 0.0015
	label.modulate = tint
	label.outline_size = 4
	label.outline_modulate = Color(0.01, 0.02, 0.05, 1.0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.no_depth_test = true
	label.position = Vector3(center.x, center.y, -CONTROL_DEPTH + 0.055)
	_root.add_child(label)

func _add_button(value: String, center: Vector2, size: Vector2, action: Callable, enabled: bool = true) -> void:
	var button_root := Node3D.new()
	button_root.name = "SpatialAction_" + str(_hits.size())
	button_root.position = Vector3(center.x, center.y, -CONTROL_DEPTH + 0.035)
	_root.add_child(button_root)
	var plate := MeshInstance3D.new()
	plate.name = "ButtonPlate3D"
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(size.x, size.y, 0.035)
	plate.mesh = box_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.10, 0.27, 0.46, 0.94) if enabled else Color(0.16, 0.18, 0.22, 0.75)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plate.material_override = material
	button_root.add_child(plate)
	var text := Label3D.new()
	text.name = "ButtonText3D"
	text.text = value
	text.font_size = 13 if value.length() < 48 else 10
	text.pixel_size = 0.0015
	text.modulate = Color.WHITE if enabled else Color(0.65, 0.68, 0.72)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.width = size.x * 0.94
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.no_depth_test = true
	text.position.z = 0.025
	button_root.add_child(text)
	var target := Area3D.new()
	target.name = "TouchTarget3D"
	target.input_ray_pickable = false
	var collision := CollisionShape3D.new()
	collision.name = "TouchCollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, 0.10)
	collision.shape = shape
	target.add_child(collision)
	button_root.add_child(target)
	_hits.append({"center": center, "size": size, "action": action if enabled else Callable(), "label": value})

func _screen_to_plane(screen_position: Vector2) -> Vector2:
	var world_point := _camera.project_position(screen_position, CONTROL_DEPTH)
	var local_point := _camera.to_local(world_point)
	return Vector2(local_point.x, local_point.y)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(_root) or not is_instance_valid(_camera):
		return
	var screen_position := Vector2.ZERO
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		screen_position = (event as InputEventScreenTouch).position
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		screen_position = (event as InputEventMouseButton).position
	else:
		return
	var point := _screen_to_plane(screen_position)
	for index in range(_hits.size() - 1, -1, -1):
		var hit: Dictionary = _hits[index]
		var center: Vector2 = hit["center"]
		var size: Vector2 = hit["size"]
		if absf(point.x - center.x) <= size.x * 0.5 and absf(point.y - center.y) <= size.y * 0.5:
			var action: Callable = hit["action"]
			if action.is_valid():
				action.call()
			call_deferred("refresh")
			return

func _change_page(direction: int) -> void:
	_page = maxi(0, _page + direction)
	refresh()

func _step_option(option: OptionButton, direction: int) -> void:
	if not is_instance_valid(option) or option.item_count <= 1:
		return
	var next_index := posmod(option.selected + direction, option.item_count)
	option.select(next_index)
	option.emit_signal("item_selected", next_index)

func _step_spin(spin: SpinBox, direction: int) -> void:
	if not is_instance_valid(spin):
		return
	spin.value = clampf(spin.value + spin.step * float(direction), spin.min_value, spin.max_value)

func _step_slider(slider: HSlider, direction: int) -> void:
	if not is_instance_valid(slider):
		return
	slider.value = clampf(slider.value + slider.step * float(direction), slider.min_value, slider.max_value)

func _toggle_check(check: CheckBox) -> void:
	if not is_instance_valid(check):
		return
	var next_value := not check.button_pressed
	check.set_pressed_no_signal(next_value)
	check.emit_signal("toggled", next_value)

func _open_line_edit(line: LineEdit) -> void:
	if not is_instance_valid(line):
		return
	line.grab_focus()
	DisplayServer.virtual_keyboard_show(line.text)
