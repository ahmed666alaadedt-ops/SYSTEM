extends SceneTree

const STREAMER_SCRIPT = preload("res://scripts/modern_world_cell_streaming_manager.gd")
const CONTINENT_SCRIPT = preload("res://scripts/modern_continent_manager.gd")
const GEOMETRY_CLIPPER = preload("res://scripts/system_world_cell_geometry_clipper.gd")


func _initialize() -> void:
	call_deferred("_run_tests")


func _height_at(x: float, z: float) -> float:
	return x * 0.01 + z * 0.02


func _run_tests() -> void:
	var source_line := PackedVector2Array([Vector2(-50.0, 50.0), Vector2(150.0, 50.0)])
	var left_pieces: Array[PackedVector2Array] = GEOMETRY_CLIPPER.clip_polyline_to_rect(source_line, Vector2(0.0, 0.0), Vector2(100.0, 100.0))
	var right_pieces: Array[PackedVector2Array] = GEOMETRY_CLIPPER.clip_polyline_to_rect(source_line, Vector2(100.0, 0.0), Vector2(200.0, 100.0))
	assert(left_pieces.size() == 1 and right_pieces.size() == 1)
	assert(left_pieces[0][1].is_equal_approx(right_pieces[0][0]), "Adjacent cell road/river clip endpoints must match.")

	var streamer = STREAMER_SCRIPT.new()
	root.add_child(streamer)
	streamer._last_center_cell = Vector2i.ZERO
	assert(streamer.configure(Callable(self, "_height_at"), 600.0, 600.0, 200.0, 20.0))
	assert(streamer.world_to_cell(-199.0, -199.0) == Vector2i(0, 0))
	assert(streamer.world_to_cell(0.0, 0.0) == Vector2i(1, 1))
	assert(streamer.cell_origin(Vector2i(1, 0)) == Vector2(-100.0, -300.0))

	streamer._refresh_desired_cells(Vector2i(1, 1))
	assert(streamer.desired_cells.size() == 9)
	assert(streamer.pending_loads.size() == 9)
	assert(streamer.pending_loads[0] == Vector2i(1, 1), "Player cell must load first.")
	streamer._process_cell_queue()
	assert(streamer.loaded_cells.has(Vector2i(1, 1)), "Player cell was not loaded first.")

	streamer._load_cell(Vector2i(0, 0))
	streamer._load_cell(Vector2i(1, 0))
	assert(streamer.loaded_cells.size() == 3)

	var left_root: Node3D = streamer.loaded_cells[Vector2i(0, 0)]
	var right_root: Node3D = streamer.loaded_cells[Vector2i(1, 0)]
	var left_mesh: ArrayMesh = left_root.get_node("TerrainVisual").mesh
	var right_mesh: ArrayMesh = right_root.get_node("TerrainVisual").mesh
	var left_vertices: PackedVector3Array = left_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var right_vertices: PackedVector3Array = right_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var row := 5
	var intervals := 10
	var left_edge_height := left_vertices[row * (intervals + 1) + intervals].y
	var right_edge_height := right_vertices[row * (intervals + 1)].y
	assert(is_equal_approx(left_edge_height, right_edge_height), "Adjacent terrain cell edge heights do not match.")

	var terrain_collision := left_root.get_node_or_null("TerrainCollision/TerrainHeightCollision") as CollisionShape3D
	assert(terrain_collision != null)
	streamer._update_loaded_cell_collisions(Vector2i(10, 10))
	assert(terrain_collision.disabled, "Distant cell collision should be disabled.")
	streamer._update_loaded_cell_collisions(Vector2i.ZERO)
	assert(not terrain_collision.disabled, "Nearby cell collision should be enabled again.")
	streamer._unload_cell(Vector2i(0, 0))
	assert(streamer.loaded_cells.size() == 2)
	streamer.queue_free()

	# Rapid movement must discard obsolete load requests and reclaim stale
	# cells before filling the new neighborhood.
	var churn_streamer = STREAMER_SCRIPT.new()
	root.add_child(churn_streamer)
	churn_streamer._last_center_cell = Vector2i.ZERO
	assert(churn_streamer.configure(Callable(self, "_height_at"), 1200.0, 1200.0, 200.0, 20.0, null, 1, 1))
	churn_streamer._refresh_desired_cells(Vector2i(1, 1))
	churn_streamer._load_cell(Vector2i(1, 1))
	churn_streamer._load_cell(Vector2i(0, 1))
	churn_streamer._refresh_desired_cells(Vector2i(4, 1))
	assert(churn_streamer.pending_loads.has(Vector2i(4, 1)), "New player cell must be queued after rapid movement.")
	assert(not churn_streamer.pending_loads.has(Vector2i(0, 1)), "Obsolete peripheral load must be discarded.")
	assert(churn_streamer.pending_unloads.has(Vector2i(0, 1)), "Old loaded cell must be queued for reclamation.")
	var before_churn_count: int = churn_streamer.loaded_cells.size()
	churn_streamer._process_cell_queue()
	assert(churn_streamer.loaded_cells.has(Vector2i(4, 1)), "Current player cell must load before stale-cell cleanup.")
	assert(churn_streamer.loaded_cells.size() <= before_churn_count + 1, "A single queue tick exceeded the one-cell operation budget.")
	churn_streamer._refresh_desired_cells(Vector2i(5, 1))
	assert(not churn_streamer.pending_loads.has(Vector2i(4, 1)), "A superseded center must not remain in the pending load queue.")
	assert(churn_streamer.pending_unloads.has(Vector2i(1, 1)), "Previously loaded cells outside the new radius must be reclaimed.")
	for pending_cell in churn_streamer.pending_loads:
		assert(churn_streamer.desired_cells.has(pending_cell), "Pending load queue contains a cell outside the desired window.")
	churn_streamer.queue_free()

	# Partial edge cells at all four world boundaries must stay within the
	# configured world rectangle and retain valid height-map dimensions.
	var bounds_streamer = STREAMER_SCRIPT.new()
	root.add_child(bounds_streamer)
	bounds_streamer._last_center_cell = Vector2i.ZERO
	assert(bounds_streamer.configure(Callable(self, "_height_at"), 660.0, 460.0, 200.0, 20.0, null, 1, 1))
	for edge_cell in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 2), Vector2i(3, 2)]:
		bounds_streamer._load_cell(edge_cell)
		assert(bounds_streamer.loaded_cells.has(edge_cell), "A valid partial edge cell failed to load: %s" % [edge_cell])
		var edge_node: Node3D = bounds_streamer.loaded_cells[edge_cell]
		var edge_mesh: ArrayMesh = edge_node.get_node("TerrainVisual").mesh
		var edge_positions: PackedVector3Array = edge_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var edge_width := float(edge_node.get_meta("cell_width"))
		var edge_depth := float(edge_node.get_meta("cell_depth"))
		for vertex in edge_positions:
			assert(vertex.x >= 0.0 and vertex.x <= edge_width + 0.001)
			assert(vertex.z >= 0.0 and vertex.z <= edge_depth + 0.001)
	bounds_streamer.queue_free()

	var edge_streamer = STREAMER_SCRIPT.new()
	root.add_child(edge_streamer)
	edge_streamer._last_center_cell = Vector2i(3, 2)
	assert(edge_streamer.configure(Callable(self, "_height_at"), 660.0, 460.0, 200.0, 20.0))
	edge_streamer._load_cell(Vector2i(3, 2))
	var edge_root: Node3D = edge_streamer.loaded_cells[Vector2i(3, 2)]
	var edge_vertices: PackedVector3Array = edge_root.get_node("TerrainVisual").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(edge_vertices[edge_vertices.size() - 1].x == 60.0)
	assert(edge_vertices[edge_vertices.size() - 1].z == 60.0)
	var edge_shape := edge_root.get_node("TerrainCollision/TerrainHeightCollision").shape as HeightMapShape3D
	assert(edge_shape.map_width == 4 and edge_shape.map_depth == 4, "Partial edge collision dimensions are incorrect.")
	edge_streamer.queue_free()

	var continent = CONTINENT_SCRIPT.new()
	root.add_child(continent)
	var integrated_streamer := continent.get_node_or_null("ModernWorldTerrainCellStreamer")
	assert(integrated_streamer != null, "Modern continent did not instantiate the cell streamer.")
	assert(continent.get_node_or_null("ContinentTerrainVisual") == null, "Monolithic terrain visual is still active.")
	assert(continent.get_node_or_null("ContinentTerrainCollision") == null, "Monolithic terrain collision is still active.")
	continent.queue_free()
	print("Terrain cell streaming checks passed: lifecycle, shared edges, collision and canonical continent integration and deterministic road/river clipping.")
	quit(0)
