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
	root.add_child(streamer)

	var cases := [
		{"label": "surveyed metres", "tags": {"height": "12.5 m"}, "expected": 12.5},
		{"label": "surveyed feet", "tags": {"height": "10 ft"}, "expected": 3.048},
		{"label": "fractional mapped levels", "tags": {"building:levels": "3.5"}, "expected": 11.2},
		{"label": "short valid height in feet", "tags": {"height": "8 ft"}, "expected": 2.4384},
		{"label": "house fallback for invalid height", "tags": {"height": "999 m", "building": "house"}, "expected": 7.5},
		{"label": "apartment fallback", "tags": {"building": "apartments"}, "expected": 16.0}
	]
	for item in cases:
		var actual := float(streamer.call("_building_height", item["tags"]))
		var expected := float(item["expected"])
		if absf(actual - expected) > 0.02:
			_fail("%s: expected %.3f m, received %.3f m." % [item["label"], expected, actual])
			return

	streamer.queue_free()
	print("Baghdad building height validation passed: OSM metres, feet conversion, fractional levels, and bounded type fallbacks.")
	quit(0)


func _fail(message: String) -> void:
	push_error("Baghdad building height validation failed: " + message)
	quit(1)
