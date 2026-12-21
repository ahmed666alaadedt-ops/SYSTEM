extends SceneTree

const OperationsScript = preload("res://scripts/system_baghdad_tower_operations_manager.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene_root := Node3D.new()
	scene_root.name = "TowerOperationsIntegrationRoot"
	root.add_child(scene_root)
	var camera := Camera3D.new()
	camera.name = "TowerOperationsIntegrationCamera"
	scene_root.add_child(camera)
	camera.make_current()
	await process_frame

	var manager := OperationsScript.new() as Node
	manager.name = "TowerOperationsManagerUnderTest"
	scene_root.add_child(manager)
	manager.call("_build_ui")
	var tower_stub := Node3D.new()
	tower_stub.name = "HunterAssociationTowerStub"
	scene_root.add_child(tower_stub)
	manager.set("tower_nodes", {"hunter_association_tower_baghdad": tower_stub})
	manager.call("open_tower", "hunter_association_tower_baghdad")
	for _attempt in range(8):
		await process_frame
		var mirror := manager.get("spatial_ui_mirror") as Node
		if mirror != null and mirror.call("get_spatial_root") != null:
			break

	var legacy_layer := manager.get("ui_layer") as CanvasLayer
	var panel := manager.get("panel") as Control
	var mirror := manager.get("spatial_ui_mirror") as Node
	var spatial_root := mirror.call("get_spatial_root") as Node3D if mirror != null else null
	if legacy_layer == null or legacy_layer.visible:
		_fail("Integrated tower operations manager still renders its legacy 2D layer")
		return
	if panel == null or not panel.visible:
		_fail("The hidden tower action model did not retain its open state")
		return
	if spatial_root == null or spatial_root.get_node_or_null("TowerOperationsPanelMesh3D") == null:
		_fail("Opening a tower did not create the integrated spatial 3D panel")
		return
	if spatial_root.find_children("*", "Area3D", true, false).is_empty() or spatial_root.find_children("*", "Label3D", true, false).is_empty():
		_fail("Integrated tower panel is missing its 3D touch targets or 3D text")
		return

	var hits: Array = mirror.get("_hits")
	var close_hit: Dictionary = {}
	for hit_value in hits:
		var hit: Dictionary = hit_value
		if str(hit.get("label", "")) == "إغلاق":
			close_hit = hit
			break
	if close_hit.is_empty():
		_fail("Integrated tower spatial close action was not registered")
		return
	var center: Vector2 = close_hit["center"]
	var world_point := camera.to_global(Vector3(center.x, center.y, -1.62))
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = camera.unproject_position(world_point)
	touch.pressed = true
	mirror.call("_input", touch)
	await process_frame
	if panel.visible:
		_fail("A spatial 3D close tap did not invoke the existing tower panel action")
		return

	print("SYSTEM BAGHDAD TOWER OPERATIONS SPATIAL INTEGRATION PASS: real manager, hidden 2D state layer, camera-attached 3D panel and touchscreen close action.")
	quit(0)

func _fail(reason: String) -> void:
	push_error("SYSTEM BAGHDAD TOWER OPERATIONS SPATIAL INTEGRATION FAIL: " + reason)
	quit(1)
