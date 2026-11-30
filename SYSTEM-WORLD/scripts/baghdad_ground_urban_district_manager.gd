extends Node3D
class_name BaghdadGroundUrbanDistrictManager

## Procedural ground-level Baghdad infill around the surveyed Republic Bridge.
## These buildings are authored game geometry, not claimed OSM building footprints.
## Shared meshes and MultiMeshes keep the district suitable for Android LOD.

const BRIDGE_REFERENCE_PATH := "res://data/geography/baghdad/republic_bridge_reference.json"
const WORLD_HALF_WIDTH := 4000.0
const WORLD_HALF_DEPTH := 2000.0

var bridge_anchor := Vector2.ZERO
var bridge_axis := Vector2(-0.76, 0.65)
var river_axis := Vector2(0.68, 0.73)
var building_count := 0
var facade_materials: Array[StandardMaterial3D] = []
var window_material: StandardMaterial3D
var balcony_material: StandardMaterial3D
var shop_glass_material: StandardMaterial3D
var sign_material: StandardMaterial3D
var road_material: StandardMaterial3D
var sidewalk_material: StandardMaterial3D
var lamp_material: StandardMaterial3D
var solar_material: StandardMaterial3D

func _ready() -> void:
	name = "BaghdadGroundUrbanDistrict"
	if not _load_reference():
		push_warning("SYSTEM Baghdad buildings: verified bridge reference unavailable; ground district skipped.")
		return
	_create_materials()
	_build_bank_roads()
	_build_building_blocks()
	set_meta("system_building_geometry_source", "procedural SYSTEM ground-level infill; not surveyed OSM footprints")
	set_meta("system_bridge_reference_way_id", 1077808833)
	set_meta("system_tigris_reference_way_id", 24709603)
	set_meta("system_ground_building_count", building_count)
	set_meta("system_building_footprints_verified", false)
	print("SYSTEM Baghdad: generated ", building_count, " detailed ground-level buildings around the Republic Bridge corridor.")

func _load_reference() -> bool:
	if not FileAccess.file_exists(BRIDGE_REFERENCE_PATH):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(BRIDGE_REFERENCE_PATH))
	if not parsed is Dictionary or str(parsed.get("region_id", "")) != "iraq_baghdad_region":
		return false
	var bridge: Dictionary = parsed.get("republic_bridge", {})
	var center: Dictionary = bridge.get("center_local_m", {})
	bridge_anchor = Vector2(float(center.get("east", 0.0)), float(center.get("south", 0.0)))
	var bridge_points: Array = bridge.get("centerline_local_m", [])
	if bridge_points.size() < 2:
		return false
	var first_bridge: Dictionary = bridge_points[0]
	var last_bridge: Dictionary = bridge_points[bridge_points.size() - 1]
	bridge_axis = Vector2(
		float(last_bridge.get("east_m", 0.0)) - float(first_bridge.get("east_m", 0.0)),
		float(last_bridge.get("south_m", 0.0)) - float(first_bridge.get("south_m", 0.0))
	).normalized()
	var river: Dictionary = parsed.get("tigris_river", {})
	var river_points: Array = river.get("centerline_local_m", [])
	if river_points.size() < 2:
		return false
	var river_first: Dictionary = river_points[0]
	var river_last: Dictionary = river_points[river_points.size() - 1]
	river_axis = Vector2(
		float(river_last.get("east_m", 0.0)) - float(river_first.get("east_m", 0.0)),
		float(river_last.get("south_m", 0.0)) - float(river_first.get("south_m", 0.0))
	).normalized()
	if bridge_axis.length_squared() < 0.9 or river_axis.length_squared() < 0.9:
		return false
	return true

func _create_materials() -> void:
	for color in [
		Color(0.70, 0.61, 0.48), Color(0.79, 0.73, 0.62),
		Color(0.61, 0.54, 0.44), Color(0.83, 0.79, 0.70),
		Color(0.66, 0.64, 0.57)
	]:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		facade_materials.append(material)
	window_material = StandardMaterial3D.new()
	window_material.albedo_color = Color(0.045, 0.13, 0.18)
	window_material.metallic = 0.38
	window_material.roughness = 0.24
	balcony_material = StandardMaterial3D.new()
	balcony_material.albedo_color = Color(0.40, 0.43, 0.43)
	balcony_material.metallic = 0.68
	balcony_material.roughness = 0.42
	shop_glass_material = StandardMaterial3D.new()
	shop_glass_material.albedo_color = Color(0.035, 0.19, 0.23)
	shop_glass_material.metallic = 0.32
	shop_glass_material.roughness = 0.18
	sign_material = StandardMaterial3D.new()
	sign_material.albedo_color = Color(0.10, 0.075, 0.045)
	sign_material.metallic = 0.42
	road_material = StandardMaterial3D.new()
	road_material.albedo_color = Color(0.075, 0.085, 0.09)
	road_material.roughness = 0.96
	sidewalk_material = StandardMaterial3D.new()
	sidewalk_material.albedo_color = Color(0.49, 0.47, 0.42)
	sidewalk_material.roughness = 0.94
	lamp_material = StandardMaterial3D.new()
	lamp_material.albedo_color = Color(0.15, 0.17, 0.18)
	lamp_material.metallic = 0.78
	lamp_material.roughness = 0.3
	solar_material = StandardMaterial3D.new()
	solar_material.albedo_color = Color(0.035, 0.10, 0.17)
	solar_material.metallic = 0.58
	solar_material.roughness = 0.28

func _build_bank_roads() -> void:
	for bank_sign in [-1.0, 1.0]:
		for road_offset in [245.0, 405.0]:
			var center: Vector2 = bridge_anchor + river_axis * float(bank_sign) * float(road_offset)
			var road_ground_y: float = _sample_ground(center)
			if road_ground_y <= 0.5:
				continue
			var road_root := Node3D.new()
			road_root.name = "BaghdadBankRoad_%s_%03d" % ["East" if bank_sign > 0.0 else "West", int(road_offset)]
			road_root.position = Vector3(center.x, road_ground_y, center.y)
			road_root.rotation.y = atan2(bridge_axis.x, bridge_axis.y)
			add_child(road_root)
			_add_box(road_root, "RoadSurface", Vector3(0.0, 0.18, 0.0), Vector3(18.0, 0.28, 720.0), road_material)
			for side in [-1.0, 1.0]:
				_add_box(road_root, "RaisedSidewalk", Vector3(side * 11.3, 0.30, 0.0), Vector3(4.2, 0.42, 720.0), sidewalk_material)
				for lamp_index in range(7):
					var z := -300.0 + float(lamp_index) * 100.0
					_add_street_lamp(road_root, Vector3(side * 13.5, 0.0, z))
			for dash_index in range(24):
				var dash_z := -345.0 + float(dash_index) * 30.0
				_add_box(road_root, "LaneDash_%02d" % dash_index, Vector3(0.0, 0.34, dash_z), Vector3(0.16, 0.035, 12.0), facade_materials[1])

func _build_building_blocks() -> void:
	var column_offsets: Array[float] = [-250.0, -125.0, 0.0, 125.0, 250.0]
	var row_offsets: Array[float] = [325.0, 485.0]
	for bank_index in range(2):
		var bank_sign := -1.0 if bank_index == 0 else 1.0
		for row_index in range(row_offsets.size()):
			for column_index in range(column_offsets.size()):
				var point := bridge_anchor + river_axis * bank_sign * row_offsets[row_index] + bridge_axis * column_offsets[column_index]
				if absf(point.x) > WORLD_HALF_WIDTH - 70.0 or absf(point.y) > WORLD_HALF_DEPTH - 70.0:
					continue
				var terrain_height := _sample_ground(point)
				if terrain_height <= 0.5:
					continue
				var seed_value := absf(sin(float((bank_index + 1) * 113 + row_index * 31 + column_index * 17)))
				var width := 28.0 + seed_value * 13.0
				var depth := 23.0 + absf(cos(seed_value * 7.0)) * 10.0
				var floors := 4 + int(floor(seed_value * 5.0))
				var height := float(floors) * 3.45 + 1.6
				_create_building(
					"BaghdadBuilding_%02d_%02d_%02d" % [bank_index, row_index, column_index],
					point, terrain_height, width, depth, height, floors,
					(bank_index * 10 + row_index * 5 + column_index) % facade_materials.size(),
					seed_value
				)

func _sample_ground(point: Vector2) -> float:
	var parent := get_parent()
	if parent != null and parent.has_method("get_terrain_height"):
		return float(parent.call("get_terrain_height", point.x, point.y))
	return -1.0

func _create_building(node_name: String, point: Vector2, ground_y: float, width: float, depth: float, height: float, floors: int, palette_index: int, seed_value: float) -> void:
	var building := Node3D.new()
	building.name = node_name
	building.position = Vector3(point.x, ground_y, point.y)
	building.rotation.y = atan2(bridge_axis.x, bridge_axis.y)
	building.set_meta("system_building_style", "Baghdad contemporary mid-rise infill")
	building.set_meta("system_building_footprint_source", "procedural game geometry; not surveyed OSM footprint")
	building.set_meta("system_floor_count_visual", floors)
	add_child(building)

	var shell := MeshInstance3D.new()
	shell.name = "BuildingShell"
	var shell_mesh := BoxMesh.new()
	shell_mesh.size = Vector3(width, height, depth)
	shell.mesh = shell_mesh
	shell.position.y = height * 0.5
	shell.material_override = facade_materials[palette_index]
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	building.add_child(shell)

	var collision_body := StaticBody3D.new()
	collision_body.name = "BuildingCollision"
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var collision_shape := BoxShape3D.new()
	collision_shape.size = Vector3(width, height, depth)
	collision.shape = collision_shape
	collision.position.y = height * 0.5
	collision_body.add_child(collision)
	building.add_child(collision_body)

	var roof_cap := MeshInstance3D.new()
	roof_cap.name = "RoofParapetCap"
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(width + 0.8, 0.55, depth + 0.8)
	roof_cap.mesh = roof_mesh
	roof_cap.position.y = height + 0.18
	roof_cap.material_override = balcony_material
	building.add_child(roof_cap)

	_add_facade_windows(building, width, depth, height, floors)
	_add_balconies(building, width, depth, height, floors)
	_add_shopfront(building, width, depth, height, seed_value)
	_add_rooftop_equipment(building, width, depth, height, floors, seed_value)
	building_count += 1

func _add_facade_windows(building: Node3D, width: float, depth: float, height: float, floors: int) -> void:
	var window_mesh := BoxMesh.new()
	window_mesh.size = Vector3(2.1, 1.55, 0.14)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = window_mesh
	var transforms: Array[Transform3D] = []
	var floor_step := height / float(floors)
	for floor_index in range(1, floors):
		var y := floor_step * float(floor_index) + 0.15
		for side in range(4):
			var angle := float(side) * PI * 0.5
			var side_basis := Basis(Vector3.UP, angle)
			var face_offset: float = depth * 0.5 if side % 2 == 0 else width * 0.5
			for column in range(3):
				var horizontal := (float(column) - 1.0) * minf(width * 0.28, 8.2)
				var local_position := side_basis * Vector3(horizontal, y, face_offset + 0.085)
				transforms.append(Transform3D(side_basis, local_position))
	if transforms.is_empty():
		return
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
	var windows := MultiMeshInstance3D.new()
	windows.name = "FacadeWindows"
	windows.multimesh = multi
	windows.material_override = window_material
	windows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	windows.visibility_range_end = 420.0
	building.add_child(windows)

func _add_balconies(building: Node3D, width: float, depth: float, height: float, floors: int) -> void:
	var balcony_mesh := BoxMesh.new()
	balcony_mesh.size = Vector3(3.7, 0.22, 1.25)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = balcony_mesh
	var transforms: Array[Transform3D] = []
	var rail_transforms: Array[Transform3D] = []
	var floor_step := height / float(floors)
	for floor_index in range(1, floors):
		for column in [-1.0, 1.0]:
			var balcony_x: float = float(column) * minf(width * 0.25, 7.0)
			var balcony_y: float = floor_step * float(floor_index) + 0.15
			var balcony_z: float = depth * 0.5 + 0.65
			var position := Vector3(balcony_x, balcony_y, balcony_z)
			transforms.append(Transform3D(Basis.IDENTITY, position))
			rail_transforms.append(Transform3D(Basis.IDENTITY, Vector3(balcony_x, balcony_y + 0.48, balcony_z + 0.62)))
	if transforms.is_empty():
		return
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
	var balconies := MultiMeshInstance3D.new()
	balconies.name = "FacadeBalconies"
	balconies.multimesh = multi
	balconies.material_override = balcony_material
	balconies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	building.add_child(balconies)

	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(3.55, 0.72, 0.12)
	var rail_multi := MultiMesh.new()
	rail_multi.transform_format = MultiMesh.TRANSFORM_3D
	rail_multi.mesh = rail_mesh
	rail_multi.instance_count = rail_transforms.size()
	for index in range(rail_transforms.size()):
		rail_multi.set_instance_transform(index, rail_transforms[index])
	var rails := MultiMeshInstance3D.new()
	rails.name = "FacadeBalconyRails"
	rails.multimesh = rail_multi
	rails.material_override = balcony_material
	rails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	building.add_child(rails)

func _add_shopfront(building: Node3D, width: float, depth: float, height: float, seed_value: float) -> void:
	var shop := MeshInstance3D.new()
	shop.name = "GroundFloorShopfront"
	var glass := BoxMesh.new()
	glass.size = Vector3(width * 0.78, 2.45, 0.16)
	shop.mesh = glass
	shop.position = Vector3(0.0, 1.75, depth * 0.5 + 0.14)
	shop.material_override = shop_glass_material
	building.add_child(shop)
	var entry_door := MeshInstance3D.new()
	entry_door.name = "GroundFloorEntryDoor"
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(1.35, 2.55, 0.18)
	entry_door.mesh = door_mesh
	entry_door.position = Vector3(width * 0.30, 1.65, depth * 0.5 + 0.18)
	entry_door.material_override = window_material
	building.add_child(entry_door)
	var canopy := MeshInstance3D.new()
	canopy.name = "ShopAwning"
	var awning := BoxMesh.new()
	awning.size = Vector3(width * 0.88, 0.22, 1.35)
	canopy.mesh = awning
	canopy.position = Vector3(0.0, 3.15, depth * 0.5 + 0.78)
	canopy.material_override = facade_materials[int(seed_value * float(facade_materials.size())) % facade_materials.size()]
	building.add_child(canopy)
	var sign := Label3D.new()
	sign.name = "ShopIdentitySign"
	sign.text = "محلات بغداد  |  BAGHDAD SHOPS" if seed_value > 0.56 else "مساكن بغداد  |  BAGHDAD RESIDENCES"
	sign.font_size = 22
	sign.pixel_size = 0.012
	sign.position = Vector3(0.0, 3.65, depth * 0.5 + 0.32)
	sign.modulate = Color(0.98, 0.88, 0.65)
	building.add_child(sign)

func _add_rooftop_equipment(building: Node3D, width: float, depth: float, height: float, floors: int, seed_value: float) -> void:
	var tank := MeshInstance3D.new()
	tank.name = "RooftopWaterTank"
	var tank_mesh := CylinderMesh.new()
	tank_mesh.top_radius = 1.0 + seed_value * 0.45
	tank_mesh.bottom_radius = 1.0 + seed_value * 0.45
	tank_mesh.height = 2.8
	tank.mesh = tank_mesh
	tank.position = Vector3(width * 0.24, height + 1.85, -depth * 0.2)
	tank.material_override = shop_glass_material
	building.add_child(tank)
	var dish := MeshInstance3D.new()
	dish.name = "RooftopSatelliteDish"
	var dish_mesh := SphereMesh.new()
	dish_mesh.radius = 0.9
	dish_mesh.height = 0.28
	dish.mesh = dish_mesh
	dish.position = Vector3(-width * 0.24, height + 1.2, depth * 0.18)
	dish.material_override = balcony_material
	building.add_child(dish)

	var solar_mesh := BoxMesh.new()
	solar_mesh.size = Vector3(2.8, 0.12, 1.7)
	var solar_multi := MultiMesh.new()
	solar_multi.transform_format = MultiMesh.TRANSFORM_3D
	solar_multi.mesh = solar_mesh
	var solar_transforms: Array[Transform3D] = []
	for solar_x in [-3.2, 0.0, 3.2]:
		for solar_z in [-2.0, 2.0]:
			solar_transforms.append(Transform3D(Basis.IDENTITY, Vector3(float(solar_x), height + 0.82, float(solar_z))))
	solar_multi.instance_count = solar_transforms.size()
	for index in range(solar_transforms.size()):
		solar_multi.set_instance_transform(index, solar_transforms[index])
	var solar_array := MultiMeshInstance3D.new()
	solar_array.name = "RooftopSolarPanels"
	solar_array.multimesh = solar_multi
	solar_array.material_override = solar_material
	solar_array.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	building.add_child(solar_array)

	var ac_mesh := BoxMesh.new()
	ac_mesh.size = Vector3(1.15, 0.78, 0.58)
	var ac_multi := MultiMesh.new()
	ac_multi.transform_format = MultiMesh.TRANSFORM_3D
	ac_multi.mesh = ac_mesh
	var ac_transforms: Array[Transform3D] = []
	for floor_index in range(1, floors):
		var ac_y := (height / float(floors)) * float(floor_index) + 0.55
		for ac_column in [-1.0, 1.0]:
			var ac_position := Vector3(float(ac_column) * minf(width * 0.30, 8.0), ac_y, -depth * 0.5 - 0.34)
			ac_transforms.append(Transform3D(Basis.IDENTITY, ac_position))
	ac_multi.instance_count = ac_transforms.size()
	for index in range(ac_transforms.size()):
		ac_multi.set_instance_transform(index, ac_transforms[index])
	var ac_units := MultiMeshInstance3D.new()
	ac_units.name = "FacadeAirConditioners"
	ac_units.multimesh = ac_multi
	ac_units.material_override = balcony_material
	ac_units.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	building.add_child(ac_units)

func _add_street_lamp(parent: Node3D, position: Vector3) -> void:
	var pole := MeshInstance3D.new()
	pole.name = "StreetLampPole"
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.07
	pole_mesh.bottom_radius = 0.11
	pole_mesh.height = 5.6
	pole.mesh = pole_mesh
	pole.position = position + Vector3(0.0, 2.8, 0.0)
	pole.material_override = lamp_material
	parent.add_child(pole)
	var head := MeshInstance3D.new()
	head.name = "StreetLampHead"
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.7, 0.22, 1.2)
	head.mesh = head_mesh
	head.position = position + Vector3(0.0, 5.65, 0.0)
	head.material_override = window_material
	parent.add_child(head)

func _add_box(parent: Node3D, node_name: String, position: Vector3, size: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
