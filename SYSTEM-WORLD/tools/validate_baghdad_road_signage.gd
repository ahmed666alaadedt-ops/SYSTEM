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
	var water_material := streamer.get("water_material") as StandardMaterial3D
	var bridge_material := streamer.get("bridge_material") as StandardMaterial3D
	var facade_window_material := streamer.get("facade_window_material") as StandardMaterial3D
	if water_material == null or water_material.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA or water_material.clearcoat < 0.7:
		_fail("Baghdad river material must retain reflective alpha-water PBR settings.")
		return
	if bridge_material == null or bridge_material.metallic < 0.2 or not bridge_material.clearcoat_enabled:
		_fail("Baghdad bridge material must retain its metallic architectural finish.")
		return
	if facade_window_material == null or facade_window_material.roughness > 0.2 or not facade_window_material.clearcoat_enabled:
		_fail("Baghdad facade glazing must retain its cinematic reflective finish.")
		return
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

	streamer.call("_flush_road_collision", road_parent)
	var road_collision := road_parent.get_node_or_null("BaghdadCellRoadCollision") as StaticBody3D
	var road_collision_shape := road_parent.get_node_or_null("BaghdadCellRoadCollision/BaghdadCellRoadCollisionShape") as CollisionShape3D
	if road_collision == null or road_collision_shape == null or not (road_collision_shape.shape is ConcavePolygonShape3D):
		_fail("Detailed OSM road surfaces must produce one cell-batched static collision body.")
		return
	var road_collision_faces := (road_collision_shape.shape as ConcavePolygonShape3D).get_faces()
	if road_collision_faces.size() < 18 or int(road_collision.get_meta("system_road_collision_face_count", 0)) != road_collision_faces.size():
		_fail("Cell-batched OSM road collision does not cover the generated road triangles.")
		return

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


	var traffic_road := {
		"id": "road_control_validation_road_001",
		"geometry": {"type": "LineString", "coordinates": [[0.0, 0.0], [60.0, 0.0]]},
		"tags": {"highway": "primary", "lanes": "2"}
	}
	var traffic_signal := {
		"id": "road_control_validation_signal_001",
		"geometry": {"type": "Point", "coordinates": [20.0, 0.0]},
		"tags": {"highway": "traffic_signals"}
	}
	var pedestrian_crossing := {
		"id": "road_control_validation_crossing_001",
		"geometry": {"type": "Point", "coordinates": [40.0, 0.0]},
		"tags": {"highway": "crossing", "crossing": "marked"}
	}
	var road_controls := Node3D.new()
	road_controls.name = "RoadControlValidationCell"
	root.add_child(road_controls)
	if int(streamer.call("_build_amenity_feature", road_controls, traffic_signal, [traffic_road])) != 1:
		_fail("Mapped OSM traffic signal was not accepted near its source road.")
		return
	if int(streamer.call("_build_amenity_feature", road_controls, pedestrian_crossing, [traffic_road])) != 1:
		_fail("Mapped OSM pedestrian crossing was not accepted near its source road.")
		return
	var signal_records: Array = road_controls.get_meta("system_traffic_signal_records", [])
	var crossing_transforms: Array = road_controls.get_meta("system_crosswalk_transforms", [])
	if signal_records.size() != 1 or str(signal_records[0].get("feature_id", "")) != "road_control_validation_signal_001":
		_fail("Traffic signal lost its OSM source ID or was not recorded.")
		return
	if crossing_transforms.size() < 4 or crossing_transforms.size() > 14:
		_fail("Pedestrian crossing did not generate a bounded set of mapped crosswalk stripes.")
		return
	streamer.call("_flush_traffic_signal_multimeshes", road_controls)
	streamer.call("_flush_crosswalk_multimesh", road_controls)
	var signal_poles := road_controls.get_node_or_null("BaghdadCellTrafficSignalPoles") as MultiMeshInstance3D
	var signal_heads := road_controls.get_node_or_null("BaghdadCellTrafficSignalHeads") as MultiMeshInstance3D
	var signal_lenses := road_controls.get_node_or_null("BaghdadCellTrafficSignalLenses") as MultiMeshInstance3D
	var crosswalk := road_controls.get_node_or_null("BaghdadCellPedestrianCrosswalkStripes") as MultiMeshInstance3D
	if signal_poles == null or signal_heads == null or signal_lenses == null or crosswalk == null:
		_fail("Traffic signal or pedestrian crossing MultiMesh resources are missing.")
		return
	if signal_poles.multimesh.instance_count != 1 or signal_heads.multimesh.instance_count != 1 or signal_lenses.multimesh.instance_count != 3:
		_fail("Traffic signal pole/head/lens instance counts are inconsistent.")
		return
	if crosswalk.multimesh.instance_count != crossing_transforms.size():
		_fail("Crosswalk stripe MultiMesh count does not match source transforms.")
		return
	if str(crosswalk.get_meta("system_road_detail_type", "")) != "osm_mapped_pedestrian_crossing":
		_fail("Crosswalk detail is missing its OSM source classification.")
		return

	print("Baghdad road signage validation passed: explicit maxspeed/oneway signs, OSM traffic signals, mapped pedestrian crossings, bounded MultiMeshes, and no invented road-control points.")
	road_parent.queue_free()
	streamer.queue_free()
	quit(0)


func _fail(message: String) -> void:
	push_error("Baghdad road signage validation failed: " + message)
	quit(1)
