extends SceneTree

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var script := load("res://scripts/baghdad_osm_cell_streamer.gd") as Script
	if script == null:
		_fail("Baghdad OSM cell streamer could not load.")
		return
	var streamer := script.new() as Node3D
	if streamer == null:
		_fail("Baghdad OSM cell streamer could not instantiate.")
		return
	root.add_child(streamer)
	streamer.call("_create_materials")
	streamer.set("overview_mode", false)
	var cell := Node3D.new()
	cell.name = "ParkVegetationValidationCell"
	root.add_child(cell)
	var polygon := [[0.0, 0.0], [120.0, 0.0], [120.0, 120.0], [0.0, 120.0], [0.0, 0.0]]
	var park := {
		"id": "baghdad_park_validation_01",
		"geometry": {"type": "Polygon", "coordinates": [polygon]},
		"tags": {"leisure": "park", "name:ar": "حديقة اختبار بغداد"}
	}
	streamer.call("_collect_park_tree_transforms", cell, park)
	var records: Array = cell.get_meta("system_park_tree_transforms", [])
	if records.size() < 20:
		_fail("Mapped park polygon generated too few tree instances: %d." % records.size())
		return
	var ring := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(120.0, 0.0),
		Vector2(120.0, 120.0), Vector2(0.0, 120.0)
	])
	for record in records:
		var position: Vector3 = record.get("position", Vector3.ZERO)
		if not Geometry2D.is_point_in_polygon(Vector2(position.x, position.z), ring):
			_fail("A generated tree escaped its source park polygon.")
			return
		if str(record.get("source_feature_id", "")) != "baghdad_park_validation_01":
			_fail("Tree instance lost its OSM source feature identifier.")
			return
	streamer.call("_flush_park_vegetation_multimeshes", cell)
	var trunks := cell.get_node_or_null("BaghdadCellParkTreeTrunks") as MultiMeshInstance3D
	var canopies := cell.get_node_or_null("BaghdadCellParkTreeCanopies") as MultiMeshInstance3D
	if trunks == null or canopies == null or trunks.multimesh == null or canopies.multimesh == null:
		_fail("Park tree trunk/canopy MultiMeshes were not generated.")
		return
	if trunks.multimesh.instance_count != records.size() or canopies.multimesh.instance_count != records.size():
		_fail("Tree trunk and canopy instance counts do not match the mapped park samples.")
		return
	if str(canopies.get_meta("system_vegetation_source", "")) != "OSM mapped leisure/landuse/natural/landcover polygon":
		_fail("Vegetation nodes are missing their source attribution.")
		return
	var residential := {
		"id": "baghdad_residential_negative_test",
		"geometry": {"type": "Polygon", "coordinates": [polygon]},
		"tags": {"landuse": "residential"}
	}
	streamer.call("_collect_park_tree_transforms", cell, residential)
	if not (cell.get_meta("system_park_tree_transforms", []) as Array).is_empty():
		_fail("Residential landuse incorrectly generated park vegetation.")
		return
	print("Baghdad park vegetation validation passed: OSM polygon sampling, in-bound placement, source attribution, batched trunks/canopies, and residential exclusion.")
	cell.queue_free()
	streamer.queue_free()
	quit(0)


func _fail(message: String) -> void:
	push_error("Baghdad park vegetation validation failed: " + message)
	quit(1)
