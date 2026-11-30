extends SceneTree

const BAGHDAD_STREAMER = preload("res://scripts/baghdad_osm_cell_streamer.gd")
const TERRAIN_MANAGER = preload("res://scripts/modern_continent_manager.gd")


func _initialize() -> void:
	call_deferred("_run_validation")


func _run_validation() -> void:
	var terrain = TERRAIN_MANAGER.new()
	terrain.name = "ModernContinent"
	root.add_child(terrain)
	var streamer = BAGHDAD_STREAMER.new()
	root.add_child(streamer)
	print("Baghdad OSM validation: streamer added; checking manifest and origin.")
	if not streamer.enabled:
		_fail("Baghdad OSM cell pack did not enable.")
		return
	if not streamer.get_streaming_status().get("canonical_origin_frame_valid", false):
		_fail("OSM cell coordinates do not match the canonical WGS84 origin.")
		return
	var empty_surface := SurfaceTool.new()
	empty_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var empty_mesh: ArrayMesh = streamer._commit_surface_tool_if_valid(empty_surface)
	if empty_mesh != null:
		_fail("Empty OSM geometry must be rejected before creating a renderer mesh.")
		return
	if streamer.get_node_or_null("BaghdadOSMAttribution/OpenStreetMapCredit") == null:
		_fail("Required OSM attribution overlay is missing.")
		return

	print("Baghdad OSM validation: manifest/origin accepted; loading center cell.")
	streamer._load_cell(Vector2i(0, 0))
	if not streamer.loaded_cells.has(Vector2i(0, 0)):
		_fail("Baghdad center cell did not load.")
		return
	var cell_root: Node3D = streamer.loaded_cells[Vector2i(0, 0)]
	print("Baghdad OSM validation: center cell loaded; checking generated scene nodes.")
	var roads := cell_root.find_children("OSMRoad_*", "MeshInstance3D", true, false)
	var buildings := cell_root.find_children("OSMBuilding_*", "MeshInstance3D", true, false)
	var landuse := cell_root.find_children("OSMLanduse_*", "MeshInstance3D", true, false)
	if roads.is_empty():
		_fail("Baghdad OSM center cell has no generated road meshes.")
		return
	if buildings.is_empty():
		_fail("Baghdad OSM center cell has no generated building meshes.")
		return
	if landuse.is_empty():
		_fail("Baghdad OSM center cell has no generated land-use meshes.")
		return
	var building_collisions := cell_root.find_children("OSMBuildingCollision_*", "StaticBody3D", true, false)
	if building_collisions.is_empty():
		_fail("Baghdad OSM building collision bodies were not created.")
		return
	var test_ring := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(24.0, 0.0),
		Vector2(24.0, 18.0), Vector2(0.0, 18.0)
	])
	var test_windows: Array[Transform3D] = []
	var test_balconies: Array[Transform3D] = []
	var test_balcony_rails: Array[Transform3D] = []
	var test_roof_tanks: Array[Transform3D] = []
	streamer._collect_osm_building_facade_details(
		test_ring, 14.0, 4, "apartment_block", Vector2(12.0, 9.0),
		test_windows, test_balconies, test_balcony_rails, test_roof_tanks
	)
	if test_windows.is_empty() or test_balconies.is_empty() or test_balcony_rails.is_empty() or test_roof_tanks.is_empty():
		_fail("OSM apartment facade detail collector did not generate windows, balconies and rooftop tanks.")
		return
	var facade_test_root := Node3D.new()
	facade_test_root.name = "OSMFacadeDetailRegression"
	cell_root.add_child(facade_test_root)
	streamer._add_cell_building_facade_multimeshes(
		facade_test_root, test_windows, test_balconies, test_balcony_rails, test_roof_tanks
	)
	if facade_test_root.get_node_or_null("OSMBuildingFacadeWindows_LightLOD") == null:
		_fail("Cell-batched OSM facade windows MultiMesh is missing.")
		return
	if facade_test_root.get_node_or_null("OSMBuildingBalconies_LightLOD") == null:
		_fail("Cell-batched OSM apartment balconies MultiMesh is missing.")
		return
	if facade_test_root.get_node_or_null("OSMBuildingBalconyRails_LightLOD") == null:
		_fail("Cell-batched OSM apartment balcony rail MultiMesh is missing.")
		return
	if facade_test_root.get_node_or_null("OSMBuildingRoofWaterTanks_LightLOD") == null:
		_fail("Cell-batched OSM rooftop water tank MultiMesh is missing.")
		return
	print("Baghdad OSM facade detail regression passed: windows=", test_windows.size(), " balconies=", test_balconies.size(), " balcony_rails=", test_balcony_rails.size(), " roof_tanks=", test_roof_tanks.size())
	print("Baghdad OSM runtime cell passed: roads=", roads.size(), " buildings=", buildings.size(), " landuse=", landuse.size(), " building_collisions=", building_collisions.size())
	print("Baghdad OSM validation: checking automatic player-driven streaming at Republic Bridge cell 17:-6.")
	var bridge_player := Node3D.new()
	bridge_player.name = "BridgeStreamingTestPlayer"
	bridge_player.add_to_group("system_player")
	bridge_player.position = Vector3(3563.921, 18.0, -1050.256)
	root.add_child(bridge_player)
	streamer._process(0.0)
	if not streamer.desired_cells.has(Vector2i(17, -6)):
		_fail("Player-driven OSM streaming did not select Republic Bridge cell 17:-6 at the surveyed bridge coordinates.")
		return
	if not streamer.loaded_cells.has(Vector2i(17, -6)):
		_fail("Republic Bridge OSM cell 17:-6 was queued but not loaded as the player's active center cell.")
		return
	var bridge_cell_root: Node3D = streamer.loaded_cells[Vector2i(17, -6)]
	var primary_bridge := bridge_cell_root.find_children("OSMBridge_4080878_*", "MeshInstance3D", true, false)
	var secondary_bridge := bridge_cell_root.find_children("OSMBridge_754157537_*", "MeshInstance3D", true, false)
	var tigris_river := bridge_cell_root.find_children("OSMWaterway_24709603_*", "MeshInstance3D", true, false)
	if primary_bridge.is_empty() or secondary_bridge.is_empty():
		_fail("Republic Bridge primary/secondary OSM roadway centerlines were not rendered in cell 17:-6.")
		return
	for bridge_mesh in primary_bridge + secondary_bridge:
		if absf(float(bridge_mesh.get_meta("system_bridge_deck_height_override_m", 0.0)) - 18.08) > 0.1:
			_fail("Republic Bridge roadway centerline is not rendered on the physical deck elevation.")
			return
	if tigris_river.is_empty():
		_fail("Tigris River OSM geometry was not rendered in cell 17:-6.")
		return
	print("Baghdad Republic Bridge OSM cell passed: primary bridge=", primary_bridge.size(), " secondary bridge=", secondary_bridge.size(), " Tigris=", tigris_river.size())
	streamer.queue_free()
	terrain.queue_free()
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
