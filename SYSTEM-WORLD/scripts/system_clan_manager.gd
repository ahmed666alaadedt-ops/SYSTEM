extends Node3D
class_name SYSTEMClanManager

signal clan_created(clan_name: String)
signal member_added(member_name: String)
signal announcement_posted(message: String)

var clan_name := ""
var clan_leader := "أنت"
var members: Array[Dictionary] = []
var announcements: Array[String] = []

var clan_panel: Node3D
var status_label: Label3D
var clan_name_input: LineEdit
var member_input: LineEdit
var announcement_input: LineEdit
var members_list: Node3D
var announcements_list: Label3D

var _camera: Camera3D
var _panel_visible := false
var _members_label: Label3D
var _input_layer: CanvasLayer

func _ready() -> void:
	call_deferred("_build_spatial_interface")

func _build_spatial_interface() -> void:
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		push_warning("SYSTEM: Clan 3D panel is waiting for the gameplay camera.")
		return

	var root := Node3D.new()
	root.name = "SYSTEMClanSpatialInterface"
	root.position = Vector3(0.0, 0.43, -1.55)
	_camera.add_child(root)
	_make_button(root, "الفرق والكلانات", Vector3.ZERO, Vector2(0.78, 0.15), _toggle_panel)

	clan_panel = Node3D.new()
	clan_panel.name = "ClanSpatialPanel"
	clan_panel.position = Vector3(0.0, -0.53, -0.015)
	root.add_child(clan_panel)
	_plate(clan_panel, Vector3(1.30, 1.36, 0.035), Color(0.025, 0.045, 0.075, 0.97))
	_text(clan_panel, "SYSTEM CLANS", Vector3(0, 0.61, -0.025), 22, Color(0.94, 0.78, 0.43))
	status_label = _text(clan_panel, "أنشئ فريقك واجمع أعضاءك", Vector3(0, 0.49, -0.03), 12, Color(0.88, 0.92, 0.98))

	_make_button(clan_panel, "إدخال اسم الفريق", Vector3(-0.30, 0.35, -0.04), Vector2(0.62, 0.10), _focus_clan_name)
	_make_button(clan_panel, "إنشاء فريق", Vector3(0.34, 0.35, -0.04), Vector2(0.48, 0.10), _create_clan)
	_make_button(clan_panel, "إدخال اسم العضو", Vector3(-0.30, 0.21, -0.04), Vector2(0.62, 0.10), _focus_member)
	_make_button(clan_panel, "إضافة عضو", Vector3(0.34, 0.21, -0.04), Vector2(0.48, 0.10), _add_member)

	_text(clan_panel, "أعضاء الفريق", Vector3(0, 0.07, -0.03), 14, Color(0.94, 0.78, 0.43))
	_members_label = _text(clan_panel, "لا يوجد أعضاء بعد", Vector3(0, -0.06, -0.03), 11, Color(0.82, 0.90, 0.98))
	_members_label.width = 1.18
	_members_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_make_button(clan_panel, "كتابة إعلان الفريق", Vector3(-0.28, -0.25, -0.04), Vector2(0.62, 0.10), _focus_announcement)
	_make_button(clan_panel, "نشر الإعلان", Vector3(0.35, -0.25, -0.04), Vector2(0.48, 0.10), _post_announcement)
	announcements_list = _text(clan_panel, "إعلانات الفريق: لا توجد إعلانات", Vector3(0, -0.43, -0.03), 10, Color(0.70, 0.92, 0.78))
	announcements_list.width = 1.18
	announcements_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_make_button(clan_panel, "إغلاق", Vector3(0, -0.60, -0.04), Vector2(0.38, 0.09), _toggle_panel)

	# Invisible text receivers invoke Android's keyboard; visible UI remains 3D.
	_input_layer = CanvasLayer.new()
	_input_layer.name = "SYSTEMClanTextInputReceivers"
	add_child(_input_layer)
	clan_name_input = _make_hidden_input("اسم الفريق...")
	member_input = _make_hidden_input("اسم العضو...")
	announcement_input = _make_hidden_input("إعلان الفريق...")
	clan_name_input.text_submitted.connect(func(_value: String): _create_clan())
	member_input.text_submitted.connect(func(_value: String): _add_member())
	announcement_input.text_submitted.connect(func(_value: String): _post_announcement())

	clan_panel.visible = false
	_refresh_members()
	_refresh_announcements()

func _make_hidden_input(hint: String) -> LineEdit:
	var field := LineEdit.new()
	field.position = Vector2(-2000, -2000)
	field.size = Vector2(1, 1)
	field.modulate.a = 0.0
	field.placeholder_text = hint
	_input_layer.add_child(field)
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
	_text(button, value, Vector3(0, 0, -0.014), 13, Color(0.94, 0.95, 0.98))
	button.input_event.connect(func(_cam: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _idx: int):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
		elif event is InputEventScreenTouch and event.pressed:
			action.call())
	return button

func _toggle_panel() -> void:
	_panel_visible = not _panel_visible
	if is_instance_valid(clan_panel):
		clan_panel.visible = _panel_visible

func _focus_input(field: LineEdit) -> void:
	if not is_instance_valid(field):
		return
	field.grab_focus()
	field.caret_column = field.text.length()
	DisplayServer.virtual_keyboard_show(field.text)

func _focus_clan_name() -> void:
	_focus_input(clan_name_input)

func _focus_member() -> void:
	_focus_input(member_input)

func _focus_announcement() -> void:
	_focus_input(announcement_input)

func _create_clan() -> void:
	var new_name := clan_name_input.text.strip_edges()
	if new_name.is_empty():
		status_label.text = "اكتب اسم الفريق أولاً"
		return
	if not clan_name.is_empty():
		status_label.text = "لديك فريق بالفعل"
		return
	clan_name = new_name
	members.append({"name": clan_leader, "rank": "القائد"})
	clan_created.emit(clan_name)
	clan_name_input.clear()
	clan_name_input.release_focus()
	DisplayServer.virtual_keyboard_hide()
	status_label.text = "تم إنشاء الفريق: " + clan_name
	_refresh_members()

func _add_member() -> void:
	if clan_name.is_empty():
		status_label.text = "أنشئ فريقاً أولاً"
		return
	var new_member := member_input.text.strip_edges()
	if new_member.is_empty():
		status_label.text = "اكتب اسم العضو"
		return
	for member in members:
		if str(member.get("name", "")) == new_member:
			status_label.text = "هذا العضو موجود بالفعل"
			return
	members.append({"name": new_member, "rank": "عضو"})
	member_added.emit(new_member)
	member_input.clear()
	member_input.release_focus()
	DisplayServer.virtual_keyboard_hide()
	status_label.text = "تمت إضافة العضو"
	_refresh_members()

func _refresh_members() -> void:
	if not is_instance_valid(_members_label):
		return
	if members.is_empty():
		_members_label.text = "لا يوجد أعضاء بعد"
		return
	var rows: Array[String] = []
	for member in members:
		rows.append("%s: %s" % [str(member.get("rank", "عضو")), str(member.get("name", ""))])
	_members_label.text = "\n".join(rows)

func _post_announcement() -> void:
	if clan_name.is_empty():
		status_label.text = "أنشئ فريقاً أولاً"
		return
	var message := announcement_input.text.strip_edges()
	if message.is_empty():
		status_label.text = "اكتب الإعلان أولاً"
		return
	announcements.append(message)
	announcement_posted.emit(message)
	announcement_input.clear()
	announcement_input.release_focus()
	DisplayServer.virtual_keyboard_hide()
	status_label.text = "تم نشر الإعلان"
	_refresh_announcements()

func _refresh_announcements() -> void:
	if not is_instance_valid(announcements_list):
		return
	if announcements.is_empty():
		announcements_list.text = "إعلانات الفريق: لا توجد إعلانات"
	else:
		var latest: Array[String] = []
		for index in range(maxi(0, announcements.size() - 3), announcements.size()):
			latest.append("• " + announcements[index])
		announcements_list.text = "إعلانات الفريق:\n" + "\n".join(latest)
