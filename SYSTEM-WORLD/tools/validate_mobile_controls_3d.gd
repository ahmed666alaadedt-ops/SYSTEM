extends SceneTree

const MobileControlsScript = preload("res://scripts/mobile_controls.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene_root := Node3D.new()
	scene_root.name = "MobileControlsValidationRoot"
	root.add_child(scene_root)
	var camera := Camera3D.new()
	camera.name = "MobileControlsValidationCamera"
	camera.position = Vector3.ZERO
	scene_root.add_child(camera)
	camera.make_current()
	await process_frame

	var controls := MobileControlsScript.new() as Node3D
	controls.name = "MobileControlsUnderTest"
	scene_root.add_child(controls)
	var attack_hits: Array[int] = []
	var movement_values: Array[Vector2] = []
	controls.attack_pressed.connect(func(): attack_hits.append(1))
	controls.movement_changed.connect(func(value: Vector2): movement_values.append(value))
	for _attempt in range(8):
		await process_frame
		if camera.get_node_or_null("SYSTEMSpatialMobileControls") != null:
			break

	var spatial_root := camera.get_node_or_null("SYSTEMSpatialMobileControls") as Node3D
	if spatial_root == null:
		_fail("The spatial mobile-control root was not created")
		return
	if controls.find_children("*", "CanvasLayer", true, false).size() > 0 or controls.find_children("*", "Control", true, false).size() > 0:
		_fail("Mobile controls still contain a 2D CanvasLayer or Control")
		return
	var buttons: Dictionary = controls.get("_button_nodes")
	if buttons.size() < 9:
		_fail("The complete 3D mobile action-button set is missing")
		return
	var joystick := spatial_root.get_node_or_null("MovementJoystick3D") as Node3D
	if joystick == null or joystick.get_node_or_null("JoystickTouchTarget3D") == null or joystick.get_node_or_null("JoystickTouchTarget3D").get_node_or_null("JoystickCollisionShape3D") == null:
		_fail("The 3D movement joystick or its touch target is missing")
		return
	for key in buttons.keys():
		var button: Node3D = buttons[key]
		var target := button.find_child("TouchTarget3D", true, false) as Area3D
		var collision := target.find_child("TouchCollisionShape3D", true, false) as CollisionShape3D if target != null else null
		if target == null or collision == null or collision.shape == null:
			_fail("A 3D mobile action button has no valid collision touch target: " + str(key) + " (target=" + str(target != null) + ", collision=" + str(collision != null) + ")")
			return
		if button.find_children("*", "Label3D", true, false).is_empty():
			_fail("A mobile action button is missing its 3D label: " + str(key))
			return

	var camera_ref := controls.get("_camera") as Camera3D
	var centers: Dictionary = controls.get("_button_centers")
	if camera_ref == null or not centers.has("attack"):
		_fail("Mobile touch layout did not bind to the gameplay camera")
		return
	var attack_center: Vector2 = centers["attack"]
	var attack_world := camera_ref.to_global(Vector3(attack_center.x, attack_center.y, -1.55))
	var attack_screen := camera_ref.unproject_position(attack_world)
	var attack_event := InputEventScreenTouch.new()
	attack_event.index = 0
	attack_event.position = attack_screen
	attack_event.pressed = true
	controls.call("_handle_touch_pressed", attack_event)
	if attack_hits.size() != 1:
		_fail("A simulated screen tap did not trigger the 3D attack button")
		return

	var joystick_center: Vector2 = controls.get("_joystick_center")
	var joystick_world := camera_ref.to_global(Vector3(joystick_center.x, joystick_center.y, -1.55))
	var joystick_screen := camera_ref.unproject_position(joystick_world)
	var joystick_press := InputEventScreenTouch.new()
	joystick_press.index = 1
	joystick_press.position = joystick_screen
	joystick_press.pressed = true
	controls.call("_handle_touch_pressed", joystick_press)
	var moved_world := camera_ref.to_global(Vector3(joystick_center.x + 0.10, joystick_center.y, -1.55))
	controls.call("_update_joystick", camera_ref.unproject_position(moved_world))
	if movement_values.is_empty() or movement_values.back().length() < 0.05:
		_fail("A simulated joystick drag did not produce movement input")
		return
	var joystick_release := InputEventScreenTouch.new()
	joystick_release.index = 1
	joystick_release.position = joystick_screen
	joystick_release.pressed = false
	controls.call("_handle_touch_released", joystick_release)

	print("SYSTEM MOBILE CONTROLS 3D QA PASS: 3D joystick, nine 3D action controls, collision targets, screen tap and joystick drag.")
	quit(0)

func _fail(reason: String) -> void:
	push_error("SYSTEM MOBILE CONTROLS 3D QA FAILED: " + reason)
	quit(1)
