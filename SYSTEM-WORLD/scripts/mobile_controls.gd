extends Node3D
class_name MobileControls

signal movement_changed(direction: Vector2)
signal jump_pressed
signal look_changed(delta: Vector2)
signal camera_toggle_pressed
signal interact_pressed
signal flight_vertical_changed(value: float)
signal attack_pressed
signal skill_one_pressed
signal skill_two_pressed
signal dodge_pressed

const CONTROL_DEPTH := 1.55
const JOYSTICK_RADIUS := 0.245
const BUTTON_RADIUS := 0.105

var _camera: Camera3D
var _spatial_root: Node3D
var _joystick_node: Node3D
var _joystick_knob: Node3D
var _button_nodes: Dictionary = {}
var _button_centers: Dictionary = {}
var _button_layout: Dictionary = {}
var _button_radii: Dictionary = {}
var _joystick_center := Vector2.ZERO
var _joystick_touch := -1
var _look_touch := -1
var _flight_touch := -1
var _flight_value := 0.0
var _ui_scale := 1.0
var _camera_wait_warning_emitted := false

func _ready() -> void:
	call_deferred("_build_spatial_controls")

func _process(_delta: float) -> void:
	# The gameplay camera can become current after this node enters the scene.
	# Keep retrying until it exists instead of permanently losing the touch UI.
	if not is_instance_valid(_spatial_root):
		_build_spatial_controls()

func _exit_tree() -> void:
	if is_instance_valid(_spatial_root):
		_spatial_root.queue_free()

func _build_spatial_controls() -> void:
	if is_instance_valid(_spatial_root):
		return
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		if not _camera_wait_warning_emitted:
			push_warning("SYSTEM: 3D mobile controls are waiting for the gameplay camera.")
			_camera_wait_warning_emitted = true
		return
	_camera_wait_warning_emitted = false

	_spatial_root = Node3D.new()
	_spatial_root.name = "SYSTEMSpatialMobileControls"
	_camera.add_child(_spatial_root)

	_build_joystick()
	_add_action_button("attack", "ATK", Vector2(0.88, 0.80), Color(0.82, 0.20, 0.16))
	_add_action_button("skill_one", "SKILL", Vector2(0.73, 0.66), Color(0.10, 0.48, 0.72))
	_add_action_button("skill_two", "SKILL", Vector2(0.89, 0.59), Color(0.40, 0.25, 0.72))
	_add_action_button("dodge", "DODGE", Vector2(0.72, 0.86), Color(0.12, 0.55, 0.43))
	_add_action_button("jump", "JUMP", Vector2(0.58, 0.83), Color(0.12, 0.42, 0.78))
	_add_action_button("interact", "USE", Vector2(0.58, 0.68), Color(0.72, 0.43, 0.12))
	_add_action_button("camera", "VIEW", Vector2(0.91, 0.14), Color(0.28, 0.38, 0.65))
	_add_action_button("flight_up", "UP", Vector2(0.81, 0.14), Color(0.08, 0.55, 0.72))
	_add_action_button("flight_down", "DOWN", Vector2(0.70, 0.14), Color(0.20, 0.30, 0.60))
	get_viewport().size_changed.connect(_layout_controls)
	_layout_controls()

func _screen_to_camera_plane(screen_point: Vector2) -> Vector2:
	var world_point := _camera.project_position(screen_point, CONTROL_DEPTH)
	var local_point := _camera.to_local(world_point)
	return Vector2(local_point.x, local_point.y)

func _layout_controls() -> void:
	if not is_instance_valid(_camera) or not is_instance_valid(_spatial_root):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	_ui_scale = clampf(minf(viewport_size.x / 1280.0, viewport_size.y / 720.0), 0.72, 1.15)
	_spatial_root.position = Vector3.ZERO
	_joystick_center = _screen_to_camera_plane(Vector2(viewport_size.x * 0.15, viewport_size.y * 0.80))
	_joystick_node.position = Vector3(_joystick_center.x, _joystick_center.y, -CONTROL_DEPTH)
	for key in _button_nodes.keys():
		var normalized: Vector2 = _button_layout[key]
		var center := _screen_to_camera_plane(Vector2(viewport_size.x * normalized.x, viewport_size.y * normalized.y))
		var node: Node3D = _button_nodes[key]
		node.position = Vector3(center.x, center.y, -CONTROL_DEPTH)
		node.scale = Vector3.ONE * _ui_scale
		_button_centers[key] = center
		_button_radii[key] = BUTTON_RADIUS * _ui_scale
	_joystick_node.scale = Vector3.ONE * _ui_scale

func _build_joystick() -> void:
	_joystick_node = Node3D.new()
	_joystick_node.name = "MovementJoystick3D"
	_spatial_root.add_child(_joystick_node)
	_add_disc(_joystick_node, JOYSTICK_RADIUS, Color(0.12, 0.30, 0.52, 0.48), 0.035)
	_add_ring(_joystick_node, JOYSTICK_RADIUS, Color(0.55, 0.78, 1.0, 0.95))
	_joystick_knob = Node3D.new()
	_joystick_knob.name = "JoystickKnob3D"
	_joystick_node.add_child(_joystick_knob)
	_add_disc(_joystick_knob, JOYSTICK_RADIUS * 0.38, Color(0.30, 0.68, 0.98, 0.92), 0.045)
	_add_ring(_joystick_knob, JOYSTICK_RADIUS * 0.38, Color(0.82, 0.94, 1.0, 1.0))
	var target := Area3D.new()
	target.name = "JoystickTouchTarget3D"
	target.input_ray_pickable = false
	var shape_node := CollisionShape3D.new()
	shape_node.name = "JoystickCollisionShape3D"
	var shape := SphereShape3D.new()
	shape.radius = JOYSTICK_RADIUS
	shape_node.shape = shape
	target.add_child(shape_node)
	_joystick_node.add_child(target)

func _add_action_button(key: String, label: String, normalized: Vector2, tint: Color) -> void:
	var node := Node3D.new()
	node.name = key.capitalize() + "Button3D"
	_spatial_root.add_child(node)
	_add_disc(node, BUTTON_RADIUS, Color(tint.r, tint.g, tint.b, 0.78), 0.035)
	_add_ring(node, BUTTON_RADIUS, Color(0.72, 0.88, 1.0, 0.95))
	var text := Label3D.new()
	text.text = label
	text.font_size = 12
	text.pixel_size = 0.0016
	text.modulate = Color.WHITE
	text.position = Vector3(0, 0, 0.035)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_child(text)
	var target := Area3D.new()
	target.name = "TouchTarget3D"
	target.input_ray_pickable = false
	var collision := CollisionShape3D.new()
	collision.name = "TouchCollisionShape3D"
	var box := BoxShape3D.new()
	box.size = Vector3(BUTTON_RADIUS * 2.4, BUTTON_RADIUS * 2.4, 0.10)
	collision.shape = box
	target.add_child(collision)
	node.add_child(target)
	_button_nodes[key] = node
	_button_layout[key] = normalized
	_button_radii[key] = BUTTON_RADIUS

func _add_disc(parent: Node3D, radius: float, tint: Color, thickness: float) -> void:
	var mesh_node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = thickness
	mesh.radial_segments = 40
	mesh_node.mesh = mesh
	mesh_node.rotation.x = PI * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_node.material_override = material
	parent.add_child(mesh_node)

func _add_ring(parent: Node3D, radius: float, tint: Color) -> void:
	var mesh_node := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.88
	mesh.outer_radius = radius
	mesh_node.mesh = mesh
	mesh_node.rotation.x = PI * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_node.material_override = material
	parent.add_child(mesh_node)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(_camera) or not is_instance_valid(_spatial_root):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_handle_touch_pressed(event)
		else:
			_handle_touch_released(event)
	elif event is InputEventScreenDrag:
		if event.index == _joystick_touch:
			_update_joystick(event.position)
		elif event.index == _look_touch:
			look_changed.emit(event.relative)

func _handle_touch_pressed(event: InputEventScreenTouch) -> void:
	var point := _screen_to_camera_plane(event.position)
	if point.distance_to(_joystick_center) <= JOYSTICK_RADIUS * _ui_scale * 1.35 and _joystick_touch == -1:
		_joystick_touch = event.index
		_update_joystick(event.position)
		return
	for key in _button_nodes.keys():
		var center: Vector2 = _button_centers[key]
		var radius := float(_button_radii[key]) * 1.45
		if point.distance_to(center) <= radius:
			_button_action(str(key))
			if key == "flight_up" or key == "flight_down":
				_flight_touch = event.index
				_flight_value = 1.0 if key == "flight_up" else -1.0
				flight_vertical_changed.emit(_flight_value)
			return
	var viewport_width := get_viewport().get_visible_rect().size.x
	if event.position.x > viewport_width * 0.43 and _look_touch == -1:
		_look_touch = event.index

func _handle_touch_released(event: InputEventScreenTouch) -> void:
	if event.index == _joystick_touch:
		_joystick_touch = -1
		_joystick_knob.position = Vector3.ZERO
		movement_changed.emit(Vector2.ZERO)
	if event.index == _look_touch:
		_look_touch = -1
	if event.index == _flight_touch:
		_flight_touch = -1
		_flight_value = 0.0
		flight_vertical_changed.emit(0.0)

func _update_joystick(screen_position: Vector2) -> void:
	var point := _screen_to_camera_plane(screen_position)
	var offset := (point - _joystick_center).limit_length(JOYSTICK_RADIUS * _ui_scale)
	var normalized := offset / maxf(JOYSTICK_RADIUS * _ui_scale, 0.001)
	_joystick_knob.position = Vector3(offset.x / _ui_scale, offset.y / _ui_scale, 0.045)
	movement_changed.emit(normalized)

func _button_action(key: String) -> void:
	match key:
		"attack":
			attack_pressed.emit()
		"skill_one":
			skill_one_pressed.emit()
		"skill_two":
			skill_two_pressed.emit()
		"dodge":
			dodge_pressed.emit()
		"jump":
			jump_pressed.emit()
		"interact":
			interact_pressed.emit()
		"camera":
			camera_toggle_pressed.emit()
