extends Node3D
class_name WorldPortalMenu

## Spatial 3D information panel. Travel remains restricted to physical star gates.

var _camera: Camera3D
var _spatial_root: Node3D
var _info_panel: Node3D
var _info_visible := false
var _camera_wait_warning_emitted := false


func _ready() -> void:
	set_process(true)
	call_deferred("_attach_spatial_interface")


func _process(_delta: float) -> void:
	# The player camera is created after the main scene's UI nodes. Retry until
	# it becomes current so the portal interface cannot disappear permanently.
	if not is_instance_valid(_spatial_root):
		_attach_spatial_interface()


func _exit_tree() -> void:
	if is_instance_valid(_spatial_root):
		_spatial_root.queue_free()


func _attach_spatial_interface() -> void:
	if is_instance_valid(_spatial_root):
		return
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		var cameras := get_tree().get_nodes_in_group("player_camera")
		for candidate in cameras:
			if candidate is Camera3D:
				_camera = candidate
				break
	if not is_instance_valid(_camera):
		if not _camera_wait_warning_emitted:
			push_warning("SYSTEM: 3D world portal panel is waiting for the gameplay camera.")
			_camera_wait_warning_emitted = true
		return
	_camera_wait_warning_emitted = false

	_spatial_root = Node3D.new()
	_spatial_root.name = "WorldPortalSpatialInterface"
	_spatial_root.position = Vector3(0.0, -0.42, -1.65)
	_camera.add_child(_spatial_root)

	var plate := _make_panel_mesh(Vector3(0.78, 0.19, 0.025), Color(0.035, 0.055, 0.09, 0.94))
	plate.position = Vector3(0.0, 0.0, 0.0)
	_spatial_root.add_child(plate)

	var title := Label3D.new()
	title.name = "WorldPortalTitle3D"
	title.text = "بوابات العوالم"
	title.font_size = 30
	title.pixel_size = 0.0018
	title.modulate = Color(0.92, 0.78, 0.42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector3(0.0, 0.0, -0.018)
	_spatial_root.add_child(title)

	var hit := Area3D.new()
	hit.name = "WorldPortalTouchArea3D"
	hit.input_ray_pickable = true
	var shape_node := CollisionShape3D.new()
	shape_node.name = "TouchCollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.82, 0.23, 0.12)
	shape_node.shape = shape
	hit.add_child(shape_node)
	_spatial_root.add_child(hit)

	_info_panel = Node3D.new()
	_info_panel.name = "WorldPortalInfoPanel3D"
	_info_panel.position = Vector3(0.0, -0.34, -0.015)
	_spatial_root.add_child(_info_panel)
	var info_plate := _make_panel_mesh(Vector3(1.32, 0.52, 0.025), Color(0.025, 0.035, 0.06, 0.97))
	_info_panel.add_child(info_plate)

	var info := Label3D.new()
	info.name = "WorldPortalInfoText3D"
	info.text = "مركز العبور بين العوالم — بغداد\nالعالم الحديث: مركز البوابات.\nعالم الخيال: بوابة الخيال.\nالعالم التاريخي والحضارات: البوابة التاريخية.\nجزيرة الطمع: بوابة موسمية بعد فتح الموسم وإكمال المفاتيح.\nالعبور يتم عبر البوابات النجمية الفعلية في بغداد فقط.\nالعودة من جزيرة الطمع عبر منارة استخراج منفصلة، وليست بوابة نجمية."
	info.font_size = 18
	info.pixel_size = 0.0018
	info.modulate = Color(0.91, 0.93, 0.98)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.position = Vector3(0.0, 0.0, -0.02)
	_info_panel.add_child(info)
	_info_panel.visible = false


func _make_panel_mesh(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_instance.material_override = material
	return mesh_instance


func _input(event: InputEvent) -> void:
	var pressed := false
	var screen_position := Vector2.ZERO
	if event is InputEventScreenTouch:
		pressed = event.pressed
		screen_position = event.position
	elif event is InputEventMouseButton:
		pressed = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		screen_position = event.position
	if not pressed or not is_instance_valid(_camera) or not is_instance_valid(_spatial_root):
		return

	# Route taps directly in screen space. This avoids depending on the
	# viewport-wide physics_object_picking setting on Android.
	var half_width := 0.41
	var half_height := 0.115
	var min_point := Vector2(INF, INF)
	var max_point := Vector2(-INF, -INF)
	var corners: Array[Vector3] = [
		Vector3(-half_width, -half_height, 0.0),
		Vector3(half_width, -half_height, 0.0),
		Vector3(-half_width, half_height, 0.0),
		Vector3(half_width, half_height, 0.0)
	]
	for corner in corners:
		var world_point := _camera.to_global(_spatial_root.position + corner)
		var projected := _camera.unproject_position(world_point)
		min_point.x = minf(min_point.x, projected.x)
		min_point.y = minf(min_point.y, projected.y)
		max_point.x = maxf(max_point.x, projected.x)
		max_point.y = maxf(max_point.y, projected.y)
	var touch_rect := Rect2(min_point - Vector2(14.0, 14.0), max_point - min_point + Vector2(28.0, 28.0))
	if touch_rect.has_point(screen_position):
		_toggle_info()


func _toggle_info() -> void:
	_info_visible = not _info_visible
	if is_instance_valid(_info_panel):
		_info_panel.visible = _info_visible
