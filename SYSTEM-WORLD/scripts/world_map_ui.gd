
extends Node3D

const WORLD_NAMES := {
	0: "العالم الخيالي",
	1: "العالم التاريخي",
	2: "العالم الحديث",
	3: "جزيرة الطمع"
}

const LOCATION_TYPES := {
	0: "مدينة",
	1: "قرية",
	2: "مستشفى",
	3: "عيادة",
	4: "متجر",
	5: "مَعْلَم",
	6: "نقطة سفر",
	7: "موقع آخر"
}


class MapDrawing extends Control:

	var discovered_locations: Array = []
	var personal_markers: Array = []
	var world_overview: Dictionary = {}
	var player_position := Vector3.ZERO
	var player_visible := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if size.x < 50.0 or size.y < 50.0:
			return

		var background := Color(0.025, 0.045, 0.075)
		draw_rect(Rect2(Vector2.ZERO, size), background, true)

		var map_rect := Rect2(
			Vector2(25, 25),
			size - Vector2(50, 50)
		)

		_draw_grid(map_rect)

		var all_positions: Array[Vector3] = []
		for city in world_overview.get("cities", []):
			if typeof(city) == TYPE_DICTIONARY and city.get("position") is Vector3:
				all_positions.append(city["position"])
		for village in world_overview.get("villages", []):
			if typeof(village) == TYPE_DICTIONARY and village.get("position") is Vector3:
				all_positions.append(village["position"])

		for item in discovered_locations:
			if typeof(item) != TYPE_DICTIONARY:
				continue

			var position: Variant = item.get("position", Vector3.ZERO)
			if position is Vector3:
				all_positions.append(position)

		for marker in personal_markers:
			if typeof(marker) != TYPE_DICTIONARY:
				continue

			var position: Variant = marker.get("position", Vector3.ZERO)
			if position is Vector3:
				all_positions.append(position)

		if player_visible:
			all_positions.append(player_position)

		if all_positions.is_empty():
			draw_string(
				ThemeDB.fallback_font,
				map_rect.get_center() + Vector2(-130, 0),
				"استكشف العالم لاكتشاف المواقع",
				HORIZONTAL_ALIGNMENT_LEFT,
				260,
				18,
				Color(0.55, 0.72, 0.88)
			)
			return

		var min_x := all_positions[0].x
		var max_x := all_positions[0].x
		var min_z := all_positions[0].z
		var max_z := all_positions[0].z

		for position in all_positions:
			min_x = minf(min_x, position.x)
			max_x = maxf(max_x, position.x)
			min_z = minf(min_z, position.z)
			max_z = maxf(max_z, position.z)

		if max_x - min_x < 20.0:
			min_x -= 10.0
			max_x += 10.0

		if max_z - min_z < 20.0:
			min_z -= 10.0
			max_z += 10.0

		_draw_world_overview(map_rect, min_x, max_x, min_z, max_z)

		for item in discovered_locations:
			if typeof(item) != TYPE_DICTIONARY:
				continue

			var position: Variant = item.get("position", Vector3.ZERO)
			if not position is Vector3:
				continue

			var point := _project_position(
				position,
				map_rect,
				min_x,
				max_x,
				min_z,
				max_z
			)

			var activated := bool(
				item.get("is_fast_travel_activated", false)
			)

			var point_color := (
				Color(0.25, 0.95, 0.85)
				if activated
				else Color(0.15, 0.65, 1.0)
			)

			draw_circle(point, 8.0, point_color)
			draw_arc(
				point,
				13.0,
				0.0,
				TAU,
				32,
				Color(point_color.r, point_color.g, point_color.b, 0.7),
				2.0
			)

			var location_name := str(item.get("name", "موقع"))
			draw_string(
				ThemeDB.fallback_font,
				point + Vector2(12, -10),
				location_name,
				HORIZONTAL_ALIGNMENT_LEFT,
				180,
				13,
				Color(0.88, 0.94, 1.0)
			)

		for marker in personal_markers:
			if typeof(marker) != TYPE_DICTIONARY:
				continue

			var position: Variant = marker.get("position", Vector3.ZERO)
			if not position is Vector3:
				continue

			var point := _project_position(
				position,
				map_rect,
				min_x,
				max_x,
				min_z,
				max_z
			)

			var diamond := PackedVector2Array([
				point + Vector2(0, -10),
				point + Vector2(10, 0),
				point + Vector2(0, 10),
				point + Vector2(-10, 0)
			])

			draw_colored_polygon(
				diamond,
				Color(1.0, 0.72, 0.20)
			)

			draw_string(
				ThemeDB.fallback_font,
				point + Vector2(13, 18),
				str(marker.get("label", "علامة")),
				HORIZONTAL_ALIGNMENT_LEFT,
				150,
				12,
				Color(1.0, 0.82, 0.48)
			)

		if player_visible:
			var player_point := _project_position(
				player_position,
				map_rect,
				min_x,
				max_x,
				min_z,
				max_z
			)

			draw_circle(
				player_point,
				10.0,
				Color(0.25, 0.95, 0.45)
			)

			draw_arc(
				player_point,
				17.0,
				0.0,
				TAU,
				40,
				Color(0.25, 0.95, 0.45),
				2.5
			)

			draw_string(
				ThemeDB.fallback_font,
				player_point + Vector2(14, -14),
				"أنت هنا",
				HORIZONTAL_ALIGNMENT_LEFT,
				100,
				14,
				Color(0.45, 1.0, 0.58)
			)

	func _draw_grid(rect: Rect2) -> void:
		var grid_color := Color(0.10, 0.22, 0.32, 0.55)

		for i in range(1, 8):
			var x := rect.position.x + rect.size.x * float(i) / 8.0
			draw_line(
				Vector2(x, rect.position.y),
				Vector2(x, rect.end.y),
				grid_color,
				1.0
			)

		for i in range(1, 6):
			var y := rect.position.y + rect.size.y * float(i) / 6.0
			draw_line(
				Vector2(rect.position.x, y),
				Vector2(rect.end.x, y),
				grid_color,
				1.0
			)

		draw_rect(
			rect,
			Color(0.12, 0.48, 0.72, 0.8),
			false,
			2.0
		)

	func _project_position(
		position: Vector3,
		rect: Rect2,
		min_x: float,
		max_x: float,
		min_z: float,
		max_z: float
	) -> Vector2:
		var x_ratio := clampf(
			(position.x - min_x) / maxf(max_x - min_x, 0.1),
			0.0,
			1.0
		)

		var z_ratio := clampf(
			(position.z - min_z) / maxf(max_z - min_z, 0.1),
			0.0,
			1.0
		)

		return Vector2(
			rect.position.x + x_ratio * rect.size.x,
			rect.position.y + z_ratio * rect.size.y
		)



	func _draw_world_overview(rect: Rect2, min_x: float, max_x: float, min_z: float, max_z: float) -> void:
		var land := PackedVector2Array()
		var coast := PackedVector2Array()
		var center := rect.get_center()
		var radius_x := rect.size.x * 0.455
		var radius_y := rect.size.y * 0.435
		for index in range(80):
			var angle := TAU * float(index) / 80.0
			var wobble := 1.0 + 0.035 * sin(angle * 5.0) + 0.018 * cos(angle * 9.0)
			var point := center + Vector2(cos(angle) * radius_x * wobble, sin(angle) * radius_y * wobble)
			land.append(point)
			coast.append(point)
		draw_colored_polygon(land, Color(0.13, 0.20, 0.17, 0.96))
		draw_polyline(coast, Color(0.48, 0.62, 0.48, 0.95), 2.2, true)

		var cities: Array = world_overview.get("cities", [])
		var city_points: Array[Vector2] = []
		var city_point_names: Array[String] = []
		for city in cities:
			if typeof(city) != TYPE_DICTIONARY or not (city.get("position") is Vector3):
				continue
			city_points.append(_project_position(city["position"], rect, min_x, max_x, min_z, max_z))
			city_point_names.append(str(city.get("name", "City")))

		if city_points.size() > 1:
			var connected: Array[int] = [0]
			while connected.size() < city_points.size():
				var best_distance := INF
				var best_from := -1
				var best_to := -1
				for from_index in connected:
					for to_index in range(city_points.size()):
						if connected.has(to_index):
							continue
						var distance := city_points[from_index].distance_to(city_points[to_index])
						if distance < best_distance:
							best_distance = distance
							best_from = from_index
							best_to = to_index
				if best_from < 0 or best_to < 0:
					break
				draw_line(city_points[best_from], city_points[best_to], Color(0.72, 0.66, 0.48, 0.8), 3.0, true)
				draw_line(city_points[best_from], city_points[best_to], Color(0.20, 0.24, 0.22, 0.95), 1.0, true)
				connected.append(best_to)

		for village in world_overview.get("villages", []):
			if typeof(village) != TYPE_DICTIONARY or not (village.get("position") is Vector3):
				continue
			var village_point := _project_position(village["position"], rect, min_x, max_x, min_z, max_z)
			draw_circle(village_point, 3.0, Color(0.78, 0.72, 0.52, 0.9))

		for city_index in range(city_points.size()):
			var point := city_points[city_index]
			draw_circle(point, 5.0, Color(0.92, 0.78, 0.42))
			draw_arc(point, 8.0, 0.0, TAU, 24, Color(0.95, 0.86, 0.62, 0.8), 1.2)
			draw_string(ThemeDB.fallback_font, point + Vector2(8, -7), city_point_names[city_index], HORIZONTAL_ALIGNMENT_LEFT, 110, 10, Color(0.92, 0.94, 0.86))

		for incident in world_overview.get("incidents", []):
			if typeof(incident) != TYPE_DICTIONARY or not (incident.get("position") is Vector3):
				continue
			var incident_point := _project_position(incident["position"], rect, min_x, max_x, min_z, max_z)
			draw_circle(incident_point, 5.5, Color(1.0, 0.22, 0.12))
			draw_arc(incident_point, 9.0, 0.0, TAU, 20, Color(1.0, 0.42, 0.18), 1.5)


var mvar map_manager: Node
var world_manager: Node
var player: CharacterBody3D

var selected_world_id := 2
var open_button: Area3D
var map_panel: Node3D
var map_canvas: MapDrawing
var location_list: Node3D
var statistics_label: Label3D
var marker_button: Area3D
var tab_buttons: Dictionary = {}
var _camera: Camera3D
var _spatial_root: Node3D
var _map_viewport: SubViewport
var _map_button_materials: Dictionary = {}
var _marker_button_enabled := false
var _interface_built := false

func setup(
	p_map_manager: Node,
	p_world_manager: Node,
	p_player: CharacterBody3D
) -> void:
	map_manager = p_map_manager
	world_manager = p_world_manager
	player = p_player
	call_deferred("_build_interface")
	if map_manager != null and map_manager.has_signal("map_updated"):
		map_manager.connect("map_updated", _on_map_updated)
	if world_manager != null and world_manager.has_signal("world_changed"):
		world_manager.connect("world_changed", _on_world_changed)
	_sync_current_world()

func _process(_delta: float) -> void:
	if not _interface_built:
		_build_interface()

func _build_interface() -> void:
	if _interface_built:
		return
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		return
	_spatial_root = Node3D.new()
	_spatial_root.name = "SYSTEMWorldMapSpatialInterface"
	_camera.add_child(_spatial_root)
	open_button = _make_map_button(_spatial_root, "الخريطة", Vector3(-0.70, 0.48, -1.55), Vector2(0.42, 0.13), _open_map)
	map_panel = Node3D.new()
	map_panel.name = "WorldMapSpatialPanel"
	map_panel.position = Vector3(0.0, 0.0, -1.55)
	_spatial_root.add_child(map_panel)
	_map_plate(map_panel, Vector3(1.78, 1.42, 0.035), Color(0.025, 0.045, 0.075, 0.98))
	_build_header(map_panel)
	_build_world_tabs(map_panel)
	_build_map_body(map_panel)
	map_panel.visible = false
	_interface_built = true
	_refresh_map()

func _map_plate(parent: Node3D, size: Vector3, color: Color) -> MeshInstance3D:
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
	return node

func _map_text(parent: Node3D, value: String, at: Vector3, font_size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = value
	label.position = at
	label.font_size = font_size
	label.pixel_size = 0.0016
	label.modulate = color
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

func _make_map_button(parent: Node3D, value: String, at: Vector3, size: Vector2, action: Callable) -> Area3D:
	var button := Area3D.new()
	button.position = at
	button.input_ray_pickable = true
	parent.add_child(button)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, 0.10)
	collision.shape = shape
	button.add_child(collision)
	_map_plate(button, Vector3(size.x, size.y, 0.018), Color(0.10, 0.15, 0.22, 0.98))
	var label := _map_text(button, value, Vector3(0, 0, -0.014), 11, Color(0.94, 0.95, 0.98))
	button.input_event.connect(func(_cam: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _idx: int):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call()
		elif event is InputEventScreenTouch and event.pressed:
			action.call())
	return button

func _build_header(parent: Node3D) -> void:
	_map_text(parent, "SYSTEM  |  خريطة العالم", Vector3(0, 0.61, -0.025), 19, Color(0.45, 0.82, 1.0))
	_make_map_button(parent, "إغلاق", Vector3(0.70, 0.61, -0.04), Vector2(0.28, 0.09), _close_map)

func _build_world_tabs(parent: Node3D) -> void:
	var tab_ids := [2, 1, 0, 3]
	var tab_x := [-0.60, -0.20, 0.20, 0.60]
	for index in range(tab_ids.size()):
		var world_id: int = tab_ids[index]
		var button := _make_map_button(parent, str(WORLD_NAMES[world_id]), Vector3(tab_x[index], 0.45, -0.04), Vector2(0.36, 0.10), func(): _on_world_tab_pressed(world_id))
		tab_buttons[world_id] = button

func _build_map_body(parent: Node3D) -> void:
	_map_viewport = SubViewport.new()
	_map_viewport.name = "WorldMapRenderViewport"
	_map_viewport.size = Vector2i(1024, 640)
	_map_viewport.transparent_bg = false
	_map_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_map_viewport)
	map_canvas = MapDrawing.new()
	map_canvas.name = "WorldMapDrawing"
	map_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_canvas.size = Vector2(1024, 640)
	_map_viewport.add_child(map_canvas)

	var map_surface := MeshInstance3D.new()
	map_surface.name = "WorldMap3DScreen"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.98, 0.78)
	map_surface.mesh = quad
	map_surface.position = Vector3(-0.34, -0.06, -0.05)
	var map_material := StandardMaterial3D.new()
	map_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	map_material.albedo_texture = _map_viewport.get_texture()
	map_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	map_surface.material_override = map_material
	parent.add_child(map_surface)

	statistics_label = _map_text(parent, "", Vector3(0.57, 0.26, -0.04), 10, Color(0.72, 0.82, 0.92))
	statistics_label.width = 0.48
	statistics_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_text(parent, "المواقع المكتشفة", Vector3(0.57, 0.43, -0.04), 12, Color(0.55, 0.85, 1.0))
	marker_button = _make_map_button(parent, "＋ أضف علامة", Vector3(0.57, -0.42, -0.04), Vector2(0.50, 0.10), _add_player_marker)
	location_list = Node3D.new()
	location_list.name = "DiscoveredLocations3D"
	location_list.position = Vector3(0.57, 0.10, -0.04)
	parent.add_child(location_list)

func _open_map() -> void:
	_sync_current_world()
	if is_instance_valid(map_panel):
		map_panel.visible = true
	if is_instance_valid(open_button):
		open_button.visible = false
	_refresh_map()

func _close_map() -> void:
	if is_instance_valid(map_panel):
		map_panel.visible = false
	if is_instance_valid(open_button):
		open_button.visible = true

func _sync_current_world() -> void:
	if world_manager == null:
		return
	var active_id: Variant = world_manager.get("active_world")
	if active_id != null:
		selected_world_id = int(active_id)

func _on_world_tab_pressed(world_id: int) -> void:
	selected_world_id = world_id
	_refresh_map()

func _on_world_changed(world_id: int) -> void:
	selected_world_id = world_id
	_refresh_map()

func _on_map_updated(world_id: String) -> void:
	if world_id == str(selected_world_id):
		_refresh_map()

func _refresh_map() -> void:
	if map_manager == null or not is_instance_valid(map_canvas) or not is_instance_valid(statistics_label):
		return
	var snapshot: Dictionary = map_manager.call("get_map_snapshot", str(selected_world_id))
	map_canvas.world_overview = {}
	if selected_world_id == 2 and world_manager != null and world_manager.has_method("get_world_root"):
		var modern_root := world_manager.call("get_world_root", 2) as Node3D
		if modern_root != null:
			var region := modern_root.get_node_or_null("ModernWorldRegionManager")
			if region != null and region.has_method("get_map_overview"):
				map_canvas.world_overview = region.call("get_map_overview")
	map_canvas.discovered_locations = snapshot.get("discovered_locations", [])
	map_canvas.personal_markers = snapshot.get("personal_markers", [])
	map_canvas.player_visible = false
	if world_manager != null and player != null:
		var active_id: Variant = world_manager.get("active_world")
		if active_id != null and int(active_id) == selected_world_id:
			map_canvas.player_position = player.global_position
			map_canvas.player_visible = true
	map_canvas.queue_redraw()
	var regions: Array = snapshot.get("discovered_regions", [])
	var locations: Array = snapshot.get("discovered_locations", [])
	var markers: Array = snapshot.get("personal_markers", [])
	statistics_label.text = "المناطق المكتشفة: %d\nالمواقع المكتشفة: %d\nعلاماتك الشخصية: %d" % [regions.size(), locations.size(), markers.size()]
	for child in location_list.get_children():
		location_list.remove_child(child)
		child.queue_free()
	var row_index := 0
	if locations.is_empty():
		_add_list_label("لم تكتشف مواقع في هذا العالم بعد.", row_index)
		row_index += 1
	else:
		for item in locations:
			if typeof(item) == TYPE_DICTIONARY:
				_add_location_entry(item, row_index)
				row_index += 1
	if not markers.is_empty():
		_add_list_label("علاماتك الشخصية", row_index)
		row_index += 1
		for marker in markers:
			if typeof(marker) == TYPE_DICTIONARY:
				_add_list_label("◆ " + str(marker.get("label", "علامة شخصية")), row_index)
				row_index += 1
	_marker_button_enabled = player != null and world_manager != null and int(world_manager.get("active_world")) == selected_world_id
	if is_instance_valid(marker_button):
		marker_button.input_ray_pickable = _marker_button_enabled

func _add_location_entry(item: Dictionary, row_index: int) -> void:
	var location_name := str(item.get("name", "موقع"))
	var location_type := int(item.get("type", 7))
	var type_name := str(LOCATION_TYPES.get(location_type, "موقع"))
	var status := " ✓" if bool(item.get("is_fast_travel_activated", false)) else ""
	_add_list_label("● %s — %s%s" % [location_name, type_name, status], row_index)

func _add_list_label(value: String, row_index: int) -> void:
	var label := _map_text(location_list, value, Vector3(0, -float(row_index) * 0.11, 0), 9, Color(0.78, 0.88, 1.0))
	label.width = 0.48
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _add_player_marker() -> void:
	if not _marker_button_enabled or map_manager == null or player == null or world_manager == null:
		return
	var active_id: Variant = world_manager.get("active_world")
	if active_id == null or int(active_id) != selected_world_id:
		return
	var marker_id := "personal_%s" % str(Time.get_ticks_msec())
	var added: bool = map_manager.call("add_personal_marker", str(selected_world_id), marker_id, "علامة شخصية", player.global_position, "علامة أضفتها من الخريطة")
	if added:
		_refresh_map()
