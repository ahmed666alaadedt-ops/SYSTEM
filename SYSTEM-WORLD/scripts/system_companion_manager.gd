extends Node3D
class_name SYSTEMCompanionManager

## UI-only assistant interface.
## Miyar and Adam explain SYSTEM from the interface; they never follow or accompany
## the player as world companions. Their in-world appearances are reserved for
## their approved tower-leader roles.

var player: CharacterBody3D
var world_manager: Node
var dialogue_label: Label3D
var selected_assistant := "miyar"
var _camera: Camera3D
var _assistant_root: Node3D

func setup(player_node: CharacterBody3D, manager: Node) -> void:
	player = player_node
	world_manager = manager
	call_deferred("_create_assistant_interface")
	_show_welcome("miyar")

func _process(_delta: float) -> void:
	if is_instance_valid(_assistant_root) and is_instance_valid(_camera):
		_assistant_root.global_transform = _camera.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.34, -1.55))

func _create_assistant_interface() -> void:
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		push_warning("SYSTEM: 3D assistant interface is waiting for the gameplay camera.")
		return
	if is_instance_valid(_assistant_root):
		return
	_assistant_root = Node3D.new()
	_assistant_root.name = "SYSTEMCompanionInterface"
	_assistant_root.top_level = true
	add_child(_assistant_root)
	_assistant_root.global_transform = _camera.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.34, -1.55))
	var root := _assistant_root
	_plate(root, Vector3(1.42, 0.32, 0.035), Color(0.025, 0.045, 0.075, 0.96))
	_make_button(root, "MiyarAssistantButton", "تحدث مع ميار", Vector3(-0.34, 0.09, -0.035), Vector2(0.62, 0.12), func(): _show_welcome("miyar"))
	_make_button(root, "AdamAssistantButton", "تحدث مع آدم", Vector3(0.34, 0.09, -0.035), Vector2(0.62, 0.12), func(): _show_welcome("adam"))
	dialogue_label = Label3D.new()
	dialogue_label.name = "AssistantDialogue3D"
	dialogue_label.position = Vector3(0.0, -0.075, -0.04)
	dialogue_label.font_size = 12
	dialogue_label.pixel_size = 0.0016
	dialogue_label.modulate = Color(0.92, 0.94, 0.98)
	dialogue_label.width = 1.32
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialogue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(dialogue_label)
	_show_welcome(selected_assistant)

func _plate(parent: Node3D, size: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
	_plate(button, Vector3(size.x, size.y, 0.018), Color(0.10, 0.15, 0.22, 0.98))
	var label := Label3D.new()
	label.text = value
	label.font_size = 13
	label.pixel_size = 0.0018
	label.position = Vector3(0, 0, -0.014)
	label.modulate = Color(0.94, 0.95, 0.98)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(label)
	button.input_event.connect(func(_cam: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _idx: int):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
		elif event is InputEventScreenTouch and event.pressed:
			action.call())
	return button

func _show_welcome(assistant_id: String) -> void:
	selected_assistant = assistant_id
	if not is_instance_valid(dialogue_label):
		return
	if assistant_id == "miyar":
		dialogue_label.text = "ميار: أهلاً بك. أشرح لك عوالم SYSTEM وقصصها ومهامها وأنظمتها من هذه الواجهة."
	else:
		dialogue_label.text = "آدم: أهلاً بك. أشرح لك أنظمة التحديات والتقدم والاستكشاف من هذه الواجهة."
