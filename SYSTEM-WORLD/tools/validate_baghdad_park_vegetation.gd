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
	var scale_variants := {}
	for record in records:
		scale_variants[str(snappedf(float(record.get("scale", 1.0)), 0.01))] = true
	if scale_variants.size() < 3:
		_fail("Park tree instances do not provide enough deterministic height/scale variation.")
		return
	if not canopies.multimesh.use_colors:
		_fail("Park canopy MultiMesh has no per-instance colour buffer.")
		return
	var canopy_material := canopies.material_override as StandardMaterial3D
	if canopy_material == null or not canopy_material.vertex_color_use_as_albedo:
		_fail("Park canopy material does not render per-instance vertex colours.")
		return
	# The headless dummy renderer can report default colours through
	# get_instance_color(); inspect the packed MultiMesh data instead.
	var instance_buffer: PackedFloat32Array = canopies.multimesh.get_buffer()
	var canopy_colour_variants := {}
	const MULTIMESH_3D_COLOUR_STRIDE := 16
	for index in range(canopies.multimesh.instance_count):
		var colour_offset := index * MULTIMESH_3D_COLOUR_STRIDE + 12
		if colour_offset + 3 >= instance_buffer.size():
			_fail("Park canopy packed colour buffer is truncated.")
			return
		var instance_colour := Color(
			instance_buffer[colour_offset],
			instance_buffer[colour_offset + 1],
			instance_buffer[colour_offset + 2],
			instance_buffer[colour_offset + 3]
		)
		canopy_colour_variants[instance_colour.to_html(false)] = true
	print("Baghdad park vegetation validation colour buffer: %d unique colours." % canopy_colour_variants.size())
	if canopy_colour_variants.size() < 3:
		_fail("Park canopy packed instance colours do not provide enough visual variation.")
		return
	var repeat_cell := Node3D.new()
	repeat_cell.name = "ParkVegetationDeterminismValidationCell"
	root.add_child(repeat_cell)
	streamer.call("_collect_park_tree_transforms", repeat_cell, park)
	var repeat_records: Array = repeat_cell.get_meta("system_park_tree_transforms", [])
	if repeat_records.size() != records.size():
		_fail("Repeated park sampling changed the vegetation instance count.")
		return
	for index in range(records.size()):
		var first: Dictionary = records[index]
		var repeated: Dictionary = repeat_records[index]
		if first.get("position", Vector3.ZERO) != repeated.get("position", Vector3.ZERO) or not is_equal_approx(float(first.get("scale", 1.0)), float(repeated.get("scale", 1.0))):
			_fail("Park vegetation placement is not deterministic for identical OSM source geometry.")
			return
	print("Baghdad park vegetation variation QA passed: %d scale variants and %d canopy colour variants." % [scale_variants.size(), canopy_colour_variants.size()])
	repeat_cell.queue_free()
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
