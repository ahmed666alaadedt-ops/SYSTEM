extends Node3D
class_name SYSTEMCompanionManager

## Fully 3D, camera-facing guide hub.
## Mayar and Adam are independent guide previews; neither follows the player.
const CHARACTER_MODEL_SCRIPT = preload("res://scripts/npc_character_model.gd")

const PANEL_WIDTH := 2.0
const PANEL_HEIGHT := 1.08
const CAMERA_OFFSET := Vector3(0.72, 0.48, -2.4)

var player: CharacterBody3D
var world_manager: Node
var selected_assistant := "miyar"
var _camera: Camera3D
var _assistant_root: Node3D
var _dialogue_label: Label3D
var _miyar_model: Node3D
var _adam_model: Node3D
var _miyar_button: Area3D
var _adam_button: Area3D
var _primary_button: Area3D
var _secondary_button: Area3D
var _models_initialized := false


func setup(player_node: CharacterBody3D, manager: Node) -> void:
	player = player_node
	world_manager = manager
	call_deferred("_create_assistant_interface")


func _process(_delta: float) -> void:
	if not is_instance_valid(_assistant_root):
		if not is_instance_valid(_camera):
			_camera = get_viewport().get_camera_3d()
		if is_instance_valid(_camera):
			_create_assistant_interface()
		return
	if not is_instance_valid(_camera):
		_camera = get_viewport().get_camera_3d()
	if is_instance_valid(_camera):
		_assistant_root.global_transform = _camera.global_transform * Transform3D(Basis.IDENTITY, CAMERA_OFFSET)


func _create_assistant_interface() -> void:
	if is_instance_valid(_assistant_root):
		return
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		push_warning("SYSTEM 3D guides: waiting for the gameplay camera.")
		return
	# Area3D touch targets rely on viewport physics-object picking.
	get_viewport().physics_object_picking = true

	_assistant_root = Node3D.new()
	_assistant_root.name = "SYSTEM3DGuideHub"
	_assistant_root.top_level = true
	add_child(_assistant_root)
	_assistant_root.global_transform = _camera.global_transform * Transform3D(Basis.IDENTITY, CAMERA_OFFSET)

	_plate(_assistant_root, Vector3(PANEL_WIDTH, PANEL_HEIGHT, 0.035), Color(0.018, 0.032, 0.055, 0.94), Vector3(0, 0, 0.02))

	var heading := Label3D.new()
	heading.name = "SYSTEMGuideHeading3D"
	heading.text = "SYSTEM  •  المرشدون"
	heading.position = Vector3(0, 0.475, -0.025)
	heading.font_size = 15
	heading.pixel_size = 0.0017
	heading.modulate = Color(0.94, 0.77, 0.43)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_assistant_root.add_child(heading)

	_miyar_model = _create_guide_model({
		"name": "ميار",
		"character_id": "mayar",
		"gender": "female",
		"age": 32,
		"age_group": "adult",
		"job": "hunter",
		"world_id": "modern",
		"body_type": "athletic",
		"height_type": "average",
		"hair_style": "long",
		"hair_color": "black",
		"skin_tone": "olive",
		"eye_color": "brown",
		"face_shape": "balanced"
	}, Vector3(-0.53, 0.055, -0.085), "MayarGuide3D", 1)
	_adam_model = _create_guide_model({
		"name": "آدم",
		"character_id": "adam",
		"gender": "male",
		"age": 34,
		"age_group": "adult",
		"job": "power_tower",
		"world_id": "modern",
		"body_type": "muscular",
		"height_type": "tall",
		"hair_style": "short",
		"hair_color": "black",
		"facial_hair": "short_beard",
		"skin_tone": "olive",
		"eye_color": "brown",
		"face_shape": "balanced"
	}, Vector3(0.53, 0.055, -0.085), "AdamGuide3D", 0)

	_miyar_button = _make_button(_assistant_root, "MiyarAssistantButton", "ميار  |  نقابة الصيادين", Vector3(-0.51, -0.145, -0.09), Vector2(0.92, 0.14), func(): _show_welcome("miyar"))
	_adam_button = _make_button(_assistant_root, "AdamAssistantButton", "آدم  |  برج القوة", Vector3(0.51, -0.145, -0.09), Vector2(0.92, 0.14), func(): _show_welcome("adam"))
	_primary_button = _make_button(_assistant_root, "AssistantPrimaryAction", "شرح النظام", Vector3(-0.51, -0.325, -0.09), Vector2(0.92, 0.13), func(): _show_topic("primary"))
	_secondary_button = _make_button(_assistant_root, "AssistantSecondaryAction", "المهام والمكافآت", Vector3(0.51, -0.325, -0.09), Vector2(0.92, 0.13), func(): _show_topic("secondary"))

	_dialogue_label = Label3D.new()
	_dialogue_label.name = "AssistantDialogue3D"
	_dialogue_label.position = Vector3(0, -0.465, -0.10)
	_dialogue_label.font_size = 10
	_dialogue_label.pixel_size = 0.0016
	_dialogue_label.modulate = Color(0.92, 0.94, 0.98)
	_dialogue_label.width = 1.82
	_dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialogue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_assistant_root.add_child(_dialogue_label)

	_models_initialized = is_instance_valid(_miyar_model) and is_instance_valid(_adam_model)
	_show_welcome(selected_assistant)
	print("SYSTEM 3D guides: Mayar and Adam preview nodes created. Both remain UI-only guides.")


func _create_guide_model(profile: Dictionary, at: Vector3, node_name: String, palette_index: int) -> Node3D:
	var character := CHARACTER_MODEL_SCRIPT.new() as Node3D
	if character == null:
		push_error("SYSTEM 3D guides: character model could not be created: " + node_name)
		return null
	character.name = node_name
	character.position = at
	character.scale = Vector3.ONE * 0.22
	_assistant_root.add_child(character)
	character.call("configure", profile, palette_index)
	# configure() assigns a generic NPC node name; restore the stable guide
	# identifiers used by the 3D UI and runtime validator after configuration.
	character.name = node_name
	if character.has_method("set_activity"):
		character.call("set_activity", "present")
	if character.has_method("get_character_status"):
		var status: Dictionary = character.call("get_character_status")
		print("SYSTEM 3D guide status [", node_name, "]: ", status)
		if int(status.get("bone_count", 0)) != 163 or not bool(status.get("rig_validation_passed", false)):
			push_warning("SYSTEM 3D guide is visible only if its imported 163-bone source loads successfully: " + node_name)
	return character


func _plate(parent: Node3D, size: Vector3, color: Color, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.35
	node.material_override = material
	parent.add_child(node)


func _make_button(parent: Node3D, node_name: String, value: String, at: Vector3, size: Vector2, action: Callable) -> Area3D:
	var button := Area3D.new()
	button.name = node_name
	button.position = at
	button.input_ray_pickable = true
	parent.add_child(button)
	var collision := CollisionShape3D.new()
	collision.name = "TouchTarget3D"
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, 0.10)
	collision.shape = shape
	button.add_child(collision)
	_plate(button, Vector3(size.x, size.y, 0.018), Color(0.10, 0.15, 0.22, 0.98), Vector3.ZERO)
	var label := Label3D.new()
	label.text = value
	label.font_size = 11
	label.pixel_size = 0.0017
	label.position = Vector3(0, 0, -0.014)
	label.modulate = Color(0.95, 0.94, 0.88)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(label)
	button.input_event.connect(func(_cam: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _idx: int) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
		elif event is InputEventScreenTouch and event.pressed:
			action.call())
	return button


func _show_welcome(assistant_id: String) -> void:
	selected_assistant = assistant_id
	if not is_instance_valid(_dialogue_label):
		return
	if assistant_id == "miyar":
		_dialogue_label.text = "ميار: أهلاً بك. أنا قائدة نقابة الصيادين؛ أشرح التسجيل والرتب والاختبارات والمهام."
		_set_button_text(_primary_button, "شرح النقابة")
		_set_button_text(_secondary_button, "الاختبار والمهام")
	else:
		_dialogue_label.text = "آدم: أهلاً بك. أنا قائد برج القوة؛ أشرح الطوابق والتحديات والرتب ومكافآت الانتصار."
		_set_button_text(_primary_button, "شرح البرج")
		_set_button_text(_secondary_button, "الرتب والمكافآت")


func _show_topic(topic: String) -> void:
	if not is_instance_valid(_dialogue_label):
		return
	if selected_assistant == "miyar":
		if topic == "primary":
			_dialogue_label.text = "ميار: نقابة الصيادين تستقبل طلبات الانضمام وتعرض الرتب والتوجيهات والمهام. ابدأ من ردهة النقابة."
		else:
			_dialogue_label.text = "ميار: راجع تجهيزاتك وتعليمات المرشد قبل دخول اختبار الصيادين ومراحل نفق المنافسة."
	else:
		if topic == "primary":
			_dialogue_label.text = "آدم: برج القوة منشأة مستقلة من 200 طابق، تضم ساحات تحدٍّ ومرافق للمشاركين."
		else:
			_dialogue_label.text = "آدم: تبدأ الرتب من F وتتدرج حتى SSS. راجع شروط الطابق ومكافآته قبل التحدي."


func _set_button_text(button: Area3D, value: String) -> void:
	if not is_instance_valid(button):
		return
	var label := button.get_node_or_null("Label3D") as Label3D
	if is_instance_valid(label):
		label.text = value
