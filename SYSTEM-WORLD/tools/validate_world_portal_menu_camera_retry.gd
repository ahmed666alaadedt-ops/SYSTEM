extends SceneTree

const PortalMenuScript = preload("res://scripts/world_portal_menu.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene_root := Node3D.new()
	scene_root.name = "WorldPortalCameraRetryValidationRoot"
	root.add_child(scene_root)

	var portal_menu := PortalMenuScript.new() as Node3D
	portal_menu.name = "WorldPortalMenuUnderTest"
	scene_root.add_child(portal_menu)
	await process_frame
	if portal_menu.get("_spatial_root") != null:
		_fail("Portal menu unexpectedly created its interface without a gameplay camera.")
		return

	var camera := Camera3D.new()
	camera.name = "DelayedGameplayCamera"
	camera.add_to_group("player_camera")
	scene_root.add_child(camera)
	camera.make_current()
	for _attempt in range(8):
		await process_frame
		if portal_menu.get("_spatial_root") != null:
			break

	var spatial_root := portal_menu.get("_spatial_root") as Node3D
	if spatial_root == null or spatial_root.get_parent() != camera:
		_fail("Portal menu did not retry and attach its 3D interface after the gameplay camera became current.")
		return
	if spatial_root.find_children("*", "Label3D", true, false).is_empty():
		_fail("Portal interface is missing its spatial 3D title or information text.")
		return
	var touch_area := spatial_root.find_child("WorldPortalTouchArea3D", true, false) as Area3D
	var touch_shape := touch_area.find_child("TouchCollisionShape3D", true, false) as CollisionShape3D if touch_area != null else null
	if touch_area == null or touch_shape == null or touch_shape.shape == null:
		_fail("Portal title is missing its physical 3D touch target (area=%s, collision=%s)." % [str(touch_area != null), str(touch_shape != null)])
		return
	var info_panel := spatial_root.get_node_or_null("WorldPortalInfoPanel3D") as Node3D
	if info_panel == null or info_panel.visible:
		_fail("Portal information panel should exist and start hidden.")
		return

	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = camera.unproject_position(camera.to_global(spatial_root.position))
	touch.pressed = true
	portal_menu.call("_input", touch)
	if not info_panel.visible:
		_fail("A 3D portal touch did not reveal the world-travel information panel.")
		return

	portal_menu.queue_free()
	await process_frame
	await process_frame
	if is_instance_valid(spatial_root):
		_fail("Removing the portal menu left an orphaned camera-attached 3D interface.")
		return

	print("SYSTEM WORLD PORTAL 3D QA PASS: delayed camera retry, spatial panel, touch target, information toggle and cleanup.")
	quit(0)


func _fail(reason: String) -> void:
	push_error("SYSTEM WORLD PORTAL 3D QA FAIL: " + reason)
	quit(1)
