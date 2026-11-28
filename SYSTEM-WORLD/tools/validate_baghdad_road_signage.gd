extends SceneTree

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var streamer_script := load("res://scripts/baghdad_osm_cell_streamer.gd") as Script
	if streamer_script == null:
		_fail("Baghdad OSM streamer could not load.")
		return
	var streamer := streamer_script.new() as Node3D
	if streamer == null:
		_fail("Baghdad OSM streamer could not instantiate.")
		return
	streamer.name = "BaghdadRoadSignValidationStreamer"
	root.add_child(streamer)
	streamer.call("_create_materials")
	var road_parent := Node3D.new()
	road_parent.name = "RoadSignValidationCell"
	root.add_child(road_parent)

	var speed_road := {
		"id": "road_sign_speed_001",
		"geometry": {"type": "LineString", "coordinates": [[0.0, 0.0], [50.0, 0.0]]},
		"tags": {"highway": "primary", "maxspeed": "60"}
	}
	var oneway_road := {
		"id": "road_sign_oneway_001",
		"geometry": {"type": "LineString", "coordinates": [[0.0, 12.0], [50.0, 12.0]]},
		"tags": {"highway": "tertiary", "oneway": "yes"}
	}
	var untagged_road := {
		"id": "road_sign_untagged_001",
		"geometry": {"type": "LineString", "coordinates": [[0.0, 24.0], [50.0, 24.0]]},
		"tags": {"highway": "residential"}
	}
	for feature in [speed_road, oneway_road, untagged_road]:
		var tags: Dictionary = feature.get("tags", {})
		streamer.call("_build_line_feature", road_parent, feature, streamer.call("_road_width", tags), streamer.get("road_material"), 0.16, "OSMRoad")

	var records: Array = road_parent.get_meta("system_road_sign_records", [])
	if records.size() != 2:
		_fail("Only explicit maxspeed/oneway OSM tags should create signs; expected 2, found %d." % records.size())
		return
	if str(records[0].get("kind", "")) != "osm_explicit_maxspeed" or str(records[0].get("text", "")) != "60":
		_fail("Mapped speed-limit sign did not preserve the explicit OSM maxspeed value.")
		return
	if str(records[1].get("kind", "")) != "osm_explicit_oneway" or str(records[1].get("text", "")) != "→":
		_fail("Mapped one-way sign did not preserve its directional OSM tag.")
		return

	streamer.call("_flush_road_sign_multimeshes", road_parent)
	var poles := road_parent.get_node_or_null("BaghdadCellMappedRoadSignPoles") as MultiMeshInstance3D
	var boards := road_parent.get_node_or_null("BaghdadCellMappedRoadSignBoards") as MultiMeshInstance3D
	var labels := road_parent.find_children("RoadSignText_*", "Label3D", false, false)
	if poles == null or boards == null or poles.multimesh == null or boards.multimesh == null:
		_fail("Road sign pole/board MultiMeshes were not generated.")
		return
	if poles.multimesh.instance_count != 2 or boards.multimesh.instance_count != 2 or labels.size() != 2:
		_fail("Road sign geometry and readable label counts do not match the two explicit source tags.")
		return
	if str(poles.get_meta("system_road_detail_type", "")) != "osm_tag_driven_road_signage":
		_fail("Road sign geometry is missing its source classification.")
		return
	if str(labels[0].get_meta("system_road_sign_source", "")).is_empty():
		_fail("Road sign label is missing source/provenance metadata.")
		return

	print("Baghdad road signage validation passed: explicit maxspeed/oneway tags, readable labels, two batched MultiMeshes, and no invented signs.")
	road_parent.queue_free()
	streamer.queue_free()
	quit(0)


func _fail(message: String) -> void:
	push_error("Baghdad road signage validation failed: " + message)
	quit(1)
