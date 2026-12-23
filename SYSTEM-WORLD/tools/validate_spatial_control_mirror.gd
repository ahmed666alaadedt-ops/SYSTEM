extends SceneTree

const MirrorScript = preload("res://scripts/system_spatial_control_mirror.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene_root := Node3D.new()
	scene_root.name = "SpatialMirrorValidationRoot"
	root.add_child(scene_root)
	var camera := Camera3D.new()
	camera.name = "SpatialMirrorValidationCamera"
	scene_root.add_child(camera)
	camera.make_current()
	await process_frame

	var hidden_layer := CanvasLayer.new()
	hidden_layer.name = "HiddenTowerControlModel"
	hidden_layer.visible = false
	scene_root.add_child(hidden_layer)
	var panel := PanelContainer.new()
	panel.name = "TowerOperationsPanel"
	panel.visible = true
	hidden_layer.add_child(panel)
	var content := VBoxContainer.new()
	panel.add_child(content)
	var title := Label.new()
	title.text = "عنوان الاختبار"
	content.add_child(title)
	var credits := Label.new()
	credits.text = "رصيد الاختبار"
	content.add_child(credits)
	var status := Label.new()
	status.text = "حالة الاختبار"
	content.add_child(status)
	var action_button := Button.new()
	action_button.text = "تنفيذ الإجراء"
	content.add_child(action_button)
	var action_hits: Array[int] = []
	action_button.pressed.connect(func(): action_hits.append(1))

	var mirror := MirrorScript.new() as Node
	mirror.name = "SpatialMirrorUnderTest"
	scene_root.add_child(mirror)
	mirror.call("configure", panel, content, title, credits, status)
	for _attempt in range(8):
		await process_frame
		if mirror.call("get_spatial_root") != null:
			break

	var spatial_root := mirror.call("get_spatial_root") as Node3D
	if spatial_root == null:
		_fail("Spatial 3D operations panel was not created after the camera became current")
		return
	if hidden_layer.visible or not panel.visible:
		_fail("The legacy 2D control model is visible or the tower panel state was lost")
		return
	if spatial_root.get_node_or_null("TowerOperationsPanelMesh3D") == null:
		_fail("The spatial tower panel backing mesh is missing")
		return
	if spatial_root.find_children("*", "Label3D", true, false).is_empty():
		_fail("The spatial tower panel has no Label3D content")
		return
	if spatial_root.find_children("*", "Area3D", true, false).is_empty():
		_fail("The spatial tower panel has no 3D touch buttons")
		return
	if not spatial_root.find_children("*", "Control", true, false).is_empty() or not spatial_root.find_children("*", "CanvasLayer", true, false).is_empty():
		_fail("A 2D Control or CanvasLayer was inserted into the visible spatial panel")
		return

	var hits: Array = mirror.get("_hits")
	if hits.size() < 2:
		_fail("The spatial close/action buttons were not both registered")
		return
	var action_hit: Dictionary = hits[1]
	var center: Vector2 = action_hit["center"]
	var world_point := camera.to_global(Vector3(center.x, center.y, -1.62))
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = camera.unproject_position(world_point)
	touch.pressed = true
	mirror.call("_input", touch)
	if action_hits.size() != 1:
		_fail("A simulated touchscreen tap did not activate the original tower action")
		return

	print("SYSTEM SPATIAL TOWER UI QA PASS: hidden 2D model, visible 3D panel, Label3D, Area3D collision targets and real touch dispatch.")
	quit(0)

func _fail(reason: String) -> void:
	push_error("SYSTEM SPATIAL TOWER UI QA FAIL: " + reason)
	quit(1)
