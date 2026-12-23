extends Node

## أيقونة العودة إلى جزيرة الطمع — المدير فقط.
## الصلاحية الحالية محلية للاختبار وليست حماية خادم.

const GREED_ISLAND_ID := 3

var world_manager: Node
var island_manager: Node3D
var return_button: Area3D
var _admin_return_material: StandardMaterial3D
var _return_button_disabled := false
var old_return_gates_removed := false


func _process(_delta: float) -> void:
	_find_managers()

	if world_manager == null or island_manager == null:
		return

	if not old_return_gates_removed:
		_remove_old_physical_return_gates()
		old_return_gates_removed = true

	if not _is_admin_test_enabled():
		if return_button != null:
			return_button.visible = false
		return

	if return_button == null:
		_create_admin_return_icon()

	_update_icon_visibility()


func _find_managers() -> void:
	if world_manager == null or not is_instance_valid(world_manager):
		world_manager = get_tree().root.find_child(
			"WorldManager", true, false
		)

	if island_manager == null or not is_instance_valid(island_manager):
		island_manager = get_tree().root.find_child(
			"GreedIslandManager", true, false
		) as Node3D


func _is_admin_test_enabled() -> bool:
	return (
		island_manager != null
		and island_manager.has_method("is_admin_test_environment")
		and bool(
			island_manager.call("is_admin_test_environment")
		)
	)


func _get_active_world_id() -> int:
	if world_manager == null:
		return -1

	return int(world_manager.get("active_world"))


func _get_world_roots() -> Dictionary:
	if world_manager == null:
		return {}

	var value: Variant = world_manager.get("world_roots")

	if value is Dictionary:
		return value

	return {}


func _remove_old_physical_return_gates() -> void:
	var roots := _get_world_roots()

	for world_id in roots.keys():
		var world_root := world_manager.call(
			"get_world_root", int(world_id)
		) as Node3D

		if world_root == null:
			continue

		var areas := world_root.find_children(
			"*", "Area3D", true, false
		)

		for area in areas:
			if area.has_meta("system_return_gate"):
				area.queue_free()


func _create_admin_return_icon() -> void:
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		return
	var root := Node3D.new()
	root.name = "AdminIslandReturnSpatialInterface"
	camera.add_child(root)
	var viewport_size := get_viewport().get_visible_rect().size
	var screen_point := Vector2(viewport_size.x * 0.93, viewport_size.y * 0.14)
	var world_point := camera.project_position(screen_point, 1.55)
	var local_point := camera.to_local(world_point)
	return_button = Area3D.new()
	return_button.name = "AdminReturnToGreedIsland3D"
	return_button.position = Vector3(local_point.x, local_point.y, -1.55)
	return_button.input_ray_pickable = true
	root.add_child(return_button)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.24, 0.24, 0.10)
	collision.shape = shape
	return_button.add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.12
	mesh.bottom_radius = 0.12
	mesh.height = 0.035
	mesh.radial_segments = 40
	visual.mesh = mesh
	visual.rotation.x = PI * 0.5
	return_button.add_child(visual)
	var label := Label3D.new()
	label.name = "ReturnArrow3D"
	label.text = "↩"
	label.font_size = 32
	label.pixel_size = 0.0018
	label.position = Vector3(0, 0, -0.02)
	label.modulate = Color(0.75, 0.97, 1.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return_button.add_child(label)
	return_button.input_event.connect(func(_cam: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _idx: int):
		if event is InputEventScreenTouch and event.pressed:
			_on_admin_return_pressed()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_on_admin_return_pressed())
	_apply_button_style()


func _apply_button_style() -> void:
	_admin_return_material = StandardMaterial3D.new()
	_admin_return_material.albedo_color = Color(0.035, 0.12, 0.19, 0.94)
	_admin_return_material.emission_enabled = true
	_admin_return_material.emission = Color(0.05, 0.42, 0.60)
	_admin_return_material.emission_energy_multiplier = 0.7
	_admin_return_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if is_instance_valid(return_button):
		var visual := return_button.get_child(1) as MeshInstance3D
		if is_instance_valid(visual):
			visual.material_override = _admin_return_material


func _update_icon_visibility() -> void:
	if return_button == null:
		return

	if not _is_admin_test_enabled():
		return_button.visible = false
		return

	return_button.visible = (
		_get_active_world_id() != GREED_ISLAND_ID
	)


func _on_admin_return_pressed() -> void:
	if _return_button_disabled:
		return
	if world_manager == null:
		return

	if not _is_admin_test_enabled():
		return

	if _get_active_world_id() == GREED_ISLAND_ID:
		return

	_return_button_disabled = true
	if is_instance_valid(_admin_return_material):
		_admin_return_material.albedo_color = Color(0.12, 0.12, 0.12, 0.65)

	world_manager.call(
		"switch_world", GREED_ISLAND_ID
	)

	await get_tree().create_timer(1.0).timeout

	if is_instance_valid(return_button):
		_return_button_disabled = false
		if is_instance_valid(_admin_return_material):
			_admin_return_material.albedo_color = Color(0.035, 0.12, 0.19, 0.94)
