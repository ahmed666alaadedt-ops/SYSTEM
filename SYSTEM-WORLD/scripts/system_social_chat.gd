extends Node3D
class_name SYSTEMSocialChat

signal friend_added(username: String)
signal message_sent(message: String)

var friends: Array[String] = []
var current_channel := "global"
var _camera: Camera3D
var _panel: Node3D
var _history_label: Label3D
var _status_label: Label3D
var _friend_list_label: Label3D
var _message_input: LineEdit
var _friend_input: LineEdit
var _panel_visible := false
var _history := "SYSTEM: تم تشغيل التواصل."
var _friends_text := ""

func _ready() -> void:
	call_deferred("_build_spatial_interface")

func _build_spatial_interface() -> void:
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		push_warning("SYSTEM: Social 3D panel is waiting for the gameplay camera.")
		return
	var root := Node3D.new()
	root.name = "SYSTEMSocialSpatialInterface"
	root.position = Vector3(-0.58, -0.34, -1.55)
	_camera.add_child(root)
	_make_button(root, "الأصدقاء والدردشة", Vector3.ZERO, Vector2(0.72, 0.15), _toggle_panel)
	_panel = Node3D.new()
	_panel.position = Vector3(0.0, -0.48, -0.015)
	root.add_child(_panel)
	_plate(_panel, Vector3(1.24, 1.20, 0.035), Color(0.025, 0.045, 0.075, 0.97))
	_text(_panel, "SYSTEM SOCIAL", Vector3(0, 0.53, -0.025), 23, Color(0.94, 0.78, 0.43))
	_status_label = _text(_panel, "مجتمع SYSTEM", Vector3(0, 0.42, -0.03), 14, Color(0.88, 0.92, 0.98))
	_make_button(_panel, "الدردشة العالمية", Vector3(-0.29, 0.30, -0.04), Vector2(0.55, 0.10), _show_global_chat)
	_make_button(_panel, "الأصدقاء", Vector3(0.29, 0.30, -0.04), Vector2(0.45, 0.10), _show_friends)
	_history_label = _text(_panel, _history, Vector3(0, 0.02, -0.03), 12, Color(0.90, 0.94, 0.98))
	_history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_history_label.width = 1.12
	_friend_list_label = _text(_panel, "", Vector3(0, -0.16, -0.03), 11, Color(0.70, 0.92, 0.78))
	_make_button(_panel, "اكتب رسالة", Vector3(-0.29, -0.31, -0.04), Vector2(0.55, 0.11), _focus_message)
	_make_button(_panel, "إرسال", Vector3(0.34, -0.31, -0.04), Vector2(0.38, 0.11), _send_current_message)
	_make_button(_panel, "إضافة صديق", Vector3(0, -0.44, -0.04), Vector2(0.78, 0.10), _add_friend)
	_make_button(_panel, "إغلاق", Vector3(0, -0.56, -0.04), Vector2(0.34, 0.09), _toggle_panel)
	var input_layer := CanvasLayer.new()
	input_layer.name = "SYSTEMSocialTextInputReceiver"
	add_child(input_layer)
	_message_input = _make_hidden_input(input_layer, "رسالتك...")
	_friend_input = _make_hidden_input(input_layer, "اسم اللاعب...")
	_panel.visible = false
	_refresh_labels()

func _make_hidden_input(parent: CanvasLayer, hint: String) -> LineEdit:
	var field := LineEdit.new()
	field.position = Vector2(-2000, -2000)
	field.size = Vector2(1, 1)
	field.modulate.a = 0.0
	field.placeholder_text = hint
	parent.add_child(field)
	return field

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
	_text(button, value, Vector3(0, 0, -0.014), 14, Color(0.94, 0.95, 0.98))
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

func _show_global_chat() -> void:
	current_channel = "global"
	_history = "أهلاً بك في الدردشة العالمية."
	_friends_text = ""
	_status_label.text = "الدردشة العالمية"
	_refresh_labels()

func _show_friends() -> void:
	current_channel = "friends"
	_status_label.text = "قائمة الأصدقاء"
	_friends_text = "الأصدقاء: " + (", ".join(friends) if not friends.is_empty() else "لا يوجد أصدقاء بعد")
	_history = "عدد الأصدقاء: %d" % friends.size()
	_refresh_labels()

func _focus_message() -> void:
	if not is_instance_valid(_message_input):
		return
	_message_input.grab_focus()
	DisplayServer.virtual_keyboard_show(_message_input.text)

func _send_current_message() -> void:
	if not is_instance_valid(_message_input):
		return
	var clean_message := _message_input.text.strip_edges()
	if clean_message.is_empty():
		return
	_history += "\nأنت: " + clean_message
	message_sent.emit(clean_message)
	_message_input.clear()
	_message_input.release_focus()
	DisplayServer.virtual_keyboard_hide()
	_refresh_labels()

func _add_friend() -> void:
	if not is_instance_valid(_friend_input):
		return
	var username := _friend_input.text.strip_edges()
	if username.is_empty():
		_status_label.text = "اكتب اسم اللاعب أولاً"
		return
	if friends.has(username):
		_status_label.text = "هذا اللاعب موجود في قائمتك"
		return
	friends.append(username)
	friend_added.emit(username)
	_friend_input.clear()
	_friend_input.release_focus()
	DisplayServer.virtual_keyboard_hide()
	_status_label.text = "تمت إضافة اللاعب إلى القائمة"
	_show_friends()

func _refresh_labels() -> void:
	if is_instance_valid(_history_label):
		_history_label.text = _history
	if is_instance_valid(_friend_list_label):
		_friend_list_label.text = _friends_text
