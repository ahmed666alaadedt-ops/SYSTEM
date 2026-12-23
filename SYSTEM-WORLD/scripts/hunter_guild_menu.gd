
extends Node3D
class_name HunterGuildMenu

signal mission_accepted(mission_id: String)
signal exam_registration_requested
signal exam_start_requested

## Spatial guild kiosk. Public signals and set_exam_status() are kept compatible
## with main.gd so mission rewards and the hunter exam flow remain connected.

var _camera: Camera3D
var _panel: Node3D
var _status_label: Label3D
var _panel_visible := false
var missions := [
	{"id":"guild_001","title":"مهمة الصياد المبتدئ","description":"استكشف المنطقة المحيطة وسجل أول اكتشاف لك.","rank":"E","reward":100},
	{"id":"guild_002","title":"مطاردة الوحش","description":"تعقب وحشاً مجهولاً واجمع معلومات عنه.","rank":"D","reward":250},
	{"id":"guild_003","title":"بوابة غامضة","description":"تحقق من بوابة ظهرت خارج المدينة.","rank":"C","reward":500}
]

func _ready() -> void:
	call_deferred("_attach_spatial_interface")

func _attach_spatial_interface() -> void:
	get_viewport().physics_object_picking = true
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		for candidate in get_tree().get_nodes_in_group("player_camera"):
			if candidate is Camera3D:
				_camera = candidate
				break
	if not is_instance_valid(_camera):
			push_warning("SYSTEM: Hunter Guild 3D kiosk is waiting for the gameplay camera.")
			return
	var root := Node3D.new()
	root.name = "HunterGuildSpatialInterface"
	root.position = Vector3(-0.58, -0.34, -1.55)
	_camera.add_child(root)
	var launcher := _make_button(root, "نقابة الصيادين", Vector3.ZERO, Vector2(0.62, 0.15), Callable(self, "_toggle_panel"))
	launcher.name = "HunterGuildLauncher3D"
	_panel = Node3D.new()
	_panel.name = "HunterGuildPanel3D"
	_panel.position = Vector3(0.0, -0.47, -0.015)
	root.add_child(_panel)
	_add_plate(_panel, Vector3(1.12, 1.12, 0.035), Color(0.025, 0.045, 0.075, 0.97))
	_add_text(_panel, "نقابة الصيادين العالمية", Vector3(0.0, 0.49, -0.025), 24, Color(0.94, 0.78, 0.43))
	_status_label = _add_text(_panel, "اختر مهمة للبدء بمغامرتك", Vector3(0.0, 0.36, -0.03), 15, Color(0.88, 0.92, 0.98))
	_make_button(_panel, "التسجيل في اختبار الصيادين", Vector3(0.0, 0.23, -0.04), Vector2(0.94, 0.12), Callable(self, "_request_registration"))
	_make_button(_panel, "بدء المسابقة داخل النفق", Vector3(0.0, 0.09, -0.04), Vector2(0.94, 0.12), Callable(self, "_request_exam_start"))
	for i in range(missions.size()):
		var mission: Dictionary = missions[i]
		var y := -0.10 - float(i) * 0.19
		var label := "%s  |  رتبة %s  |  %d XP" % [str(mission.title), str(mission.rank), int(mission.reward)]
		_make_button(_panel, label, Vector3(0.0, y, -0.04), Vector2(1.00, 0.15), Callable(self, "_accept_mission").bind(str(mission.id), str(mission.title)))
	_make_button(_panel, "إغلاق", Vector3(0.0, -0.48, -0.04), Vector2(0.34, 0.10), Callable(self, "_toggle_panel"))
	_panel.visible = false

func _add_plate(parent: Node3D, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	node.material_override = mat
	parent.add_child(node)
	return node

func _add_text(parent: Node3D, value: String, at: Vector3, font_size: int, color: Color) -> Label3D:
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
	var visual := Node3D.new()
	button.add_child(visual)
	_add_plate(visual, Vector3(size.x, size.y, 0.018), Color(0.10, 0.15, 0.22, 0.98))
	_add_text(visual, value, Vector3(0.0, 0.0, -0.014), 15, Color(0.94, 0.95, 0.98))
	button.input_event.connect(func(_cam: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape_idx: int):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
		elif event is InputEventScreenTouch and event.pressed:
			action.call()
	)
	return button

func _toggle_panel() -> void:
	_panel_visible = not _panel_visible
	if is_instance_valid(_panel):
		_panel.visible = _panel_visible

func _request_registration() -> void:
	exam_registration_requested.emit()

func _request_exam_start() -> void:
	exam_start_requested.emit()

func _accept_mission(mission_id: String, mission_title: String) -> void:
	if is_instance_valid(_status_label):
		_status_label.text = "تم اختيار: " + mission_title
	mission_accepted.emit(mission_id)
	print("SYSTEM: Hunter mission selected: ", mission_id)

func set_exam_status(result: Dictionary) -> void:
	if not is_instance_valid(_status_label):
		return
	if not bool(result.get("success", false)):
		var reason := str(result.get("reason", ""))
		match reason:
			"INVITATION_NOT_ACCEPTED":
				_status_label.text = "اقبل دعوة نقابة الصيادين أولاً."
			"REGISTER_AT_HUNTER_ASSOCIATION_TOWER":
				_status_label.text = "أكمل التسجيل الرسمي من ردهة برج جمعية الصيادين."
			"PLAYER_UNAVAILABLE":
				_status_label.text = "تعذر تحديد اللاعب لإكمال التسجيل."
			"NOT_REGISTERED":
				_status_label.text = "يجب التسجيل في برج جمعية الصيادين أولاً."
			"HUNTER_TUNNEL_RIDDLE_NOT_SOLVED":
				_status_label.text = "اكتشف النقوش الثلاثة وافتح الباب السري قبل بدء الاختبار."
			"HUNTER_LICENSE_ALREADY_EARNED":
				_status_label.text = "لقد حصلت على رخصة الصياد بالفعل."
			_:
				_status_label.text = "حالة الاختبار: " + (reason if not reason.is_empty() else "تعذر تنفيذ الطلب")
		return
	if result.has("candidate_number") and result.has("stages"):
		_status_label.text = "رقم المتسابق: %d | نفق الصيادين" % int(result.candidate_number)
	elif result.has("stage"):
		var stage: Dictionary = result.stage
		_status_label.text = "بدأت المسابقة: " + str(stage.get("title", ""))
	else:
		_status_label.text = "تم تحديث حالة اختبار الصيادين"
