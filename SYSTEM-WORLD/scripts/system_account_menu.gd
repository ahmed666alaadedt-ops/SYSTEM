extends Node3D
class_name SYSTEMAccountMenu

signal profile_updated(player_name: String)

var player_name := "SYSTEM Hunter"
var player_level := 1
var player_xp := 0
var current_world := "العالم الحديث"
var progression: Node
var _camera: Camera3D
var _root: Node3D
var _panel: Node3D
var _name_label: Label3D
var _level_label: Label3D
var _xp_label: Label3D
var _world_label: Label3D
var _status_label: Label3D
var _name_input: LineEdit
var _panel_visible := false

func _ready() -> void:
	_connect_progression()
	call_deferred("_build_spatial_interface")

func _connect_progression() -> void:
	progression = get_parent().get_node_or_null("PlayerProgression")
	if progression == null:
		push_warning("SYSTEM: PlayerProgression was not found.")
		return
	if progression.has_signal("progress_changed"):
		progression.progress_changed.connect(_on_progress_changed)
	if progression.has_method("get_progress_data"):
		var data: Dictionary = progression.get_progress_data()
		set_player_progress(int(data.get("level", 1)), int(data.get("total_xp", 0)))

func _on_progress_changed(level: int, total_xp: int, _xp_in_level: int, _xp_to_next: int) -> void:
	set_player_progress(level, total_xp)

func _build_spatial_interface() -> void:
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		push_warning("SYSTEM: Account 3D panel is waiting for the gameplay camera.")
		return
	_root = Node3D.new()
	_root.name = "SYSTEMAccountSpatialInterface"
	_root.position = Vector3(0.58, -0.34, -1.55)
	_camera.add_child(_root)
	_make_button(_root, "حساب اللاعب", Vector3.ZERO, Vector2(0.62, 0.15), _toggle_panel)
	_panel = Node3D.new()
	_panel.position = Vector3(0.0, -0.47, -0.015)
	_root.add_child(_panel)
	_plate(_panel, Vector3(1.12, 0.94, 0.035), Color(0.025, 0.045, 0.075, 0.97))
	_text(_panel, "SYSTEM ACCOUNT", Vector3(0, 0.40, -0.025), 23, Color(0.94, 0.78, 0.43))
	_name_label = _text(_panel, "", Vector3(0, 0.27, -0.03), 16, Color.WHITE)
	_level_label = _text(_panel, "", Vector3(0, 0.16, -0.03), 15, Color.WHITE)
	_xp_label = _text(_panel, "", Vector3(0, 0.06, -0.03), 15, Color.WHITE)
	_world_label = _text(_panel, "", Vector3(0, -0.04, -0.03), 14, Color.WHITE)
	_status_label = _text(_panel, "تعديل اسم اللاعب", Vector3(0, -0.17, -0.03), 13, Color(0.85, 0.88, 0.94))
	_make_button(_panel, "إدخال / تعديل الاسم", Vector3(0, -0.29, -0.04), Vector2(0.92, 0.12), _edit_name)
	_make_button(_panel, "حفظ الاسم", Vector3(0, -0.42, -0.04), Vector2(0.55, 0.10), _save_profile)
	_make_button(_panel, "إغلاق", Vector3(0, -0.53, -0.04), Vector2(0.34, 0.09), _toggle_panel)
	# Invisible text receiver only; all visible controls remain spatial 3D.
	var input_layer := CanvasLayer.new()
	input_layer.name = "SYSTEMAccountTextInputReceiver"
	add_child(input_layer)
	_name_input = LineEdit.new()
	_name_input.position = Vector2(-2000, -2000)
	_name_input.size = Vector2(1, 1)
	_name_input.modulate.a = 0.0
	input_layer.add_child(_name_input)
	_name_input.text_submitted.connect(func(_value: String): _save_profile())
	_panel.visible = false
	_refresh_profile()

func _plate(parent: Node3D, size: Vector3, color: Color) -> void:
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_node.material_override = material
	parent.add_child(mesh_node)

func _text(parent: Node3D, value: String, at: Vector3, font_size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = value
	label.position = at
	label.font_size = font_size
	label.pixel_size = 0.0018
	label.modulate = color
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

func _make_button(parent: Node3D, value: String, at: Vector3, size: Vector2, action: Callable) -> Area3D:
	var button := Area3D.new()
	button.position = at
	button.input_ray_pickable = true
	parent.add_child(button)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, 0.10)
	collision.shape = shape
	button.add_child(collision)
	_plate(button, Vector3(size.x, size.y, 0.018), Color(0.10, 0.15, 0.22, 0.98))
	_text(button, value, Vector3(0, 0, -0.014), 15, Color(0.94, 0.95, 0.98))
	button.input_event.connect(func(_cam: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _idx: int):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
		elif event is InputEventScreenTouch and event.pressed:
			action.call())
	return button

func _toggle_panel() -> void:
	_panel_visible = not _panel_visible
	if is_instance_valid(_panel):
		_panel.visible = _panel_visible
	_refresh_profile()

func _edit_name() -> void:
	if not is_instance_valid(_name_input):
		return
	_name_input.text = player_name
	_name_input.grab_focus()
	_name_input.caret_column = _name_input.text.length()
	DisplayServer.virtual_keyboard_show(_name_input.text)

func _save_profile() -> void:
	if not is_instance_valid(_name_input):
		return
	var new_name := _name_input.text.strip_edges()
	if new_name.is_empty():
		if is_instance_valid(_status_label):
			_status_label.text = "اكتب اسماً أولاً"
		return
	player_name = new_name
	_name_input.release_focus()
	DisplayServer.virtual_keyboard_hide()
	profile_updated.emit(player_name)
	if is_instance_valid(_status_label):
		_status_label.text = "تم تحديث الاسم"
	_refresh_profile()

func _refresh_profile() -> void:
	if not is_instance_valid(_name_label):
		return
	_name_label.text = "اللاعب: " + player_name
	_level_label.text = "المستوى: " + str(player_level)
	_xp_label.text = "الخبرة الكلية: " + str(player_xp) + " XP"
	_world_label.text = "العالم الحالي: " + current_world

func set_player_progress(level: int, xp: int) -> void:
	player_level = maxi(1, level)
	player_xp = maxi(0, xp)
	_refresh_profile()

func set_current_world(world: String) -> void:
	current_world = world
	_refresh_profile()
