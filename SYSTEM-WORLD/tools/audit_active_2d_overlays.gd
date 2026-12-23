extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://MainScene.tscn") as PackedScene
	if packed == null:
		_fail("MainScene.tscn could not be loaded for the active 2D overlay audit.")
		return

	var scene := packed.instantiate()
	root.add_child(scene)
	for _frame in range(45):
		await process_frame

	var visible_2d_paths: Array[String] = []
	var viewport_rect := Rect2(Vector2.ZERO, get_root().get_viewport().get_visible_rect().size)
	_audit_node(scene, true, false, 1.0, viewport_rect, visible_2d_paths)
	if not visible_2d_paths.is_empty():
		_fail("Visible on-screen 2D game-facing controls remain outside spatial SubViewport displays: " + "\n".join(visible_2d_paths))
		return

	print("SYSTEM FULL 3D UI AUDIT PASS: no visible on-screen 2D Control overlays outside spatial SubViewport displays.")
	quit(0)


func _audit_node(node: Node, ancestor_visible: bool, inside_subviewport: bool, ancestor_alpha: float, viewport_rect: Rect2, output: Array[String]) -> void:
	var branch_inside_subviewport := inside_subviewport or node is SubViewport
	var branch_visible := ancestor_visible
	var branch_alpha := ancestor_alpha
	if node is CanvasLayer:
		branch_visible = branch_visible and (node as CanvasLayer).visible
	elif node is CanvasItem:
		var canvas_item := node as CanvasItem
		branch_visible = branch_visible and canvas_item.visible
		branch_alpha *= canvas_item.modulate.a

	# Hidden native keyboard receivers are allowed: they are off-screen and/or
	# fully transparent, while all user-facing actions are spatial 3D controls.
	if not branch_inside_subviewport and branch_visible and node is Control:
		var control := node as Control
		var on_screen := control.get_global_rect().intersects(viewport_rect)
		if branch_alpha > 0.01 and on_screen and control.size.x > 1.0 and control.size.y > 1.0:
			output.append("Visible Control (" + control.get_class() + "): " + str(node.get_path()))

	for child in node.get_children():
		_audit_node(child, branch_visible, branch_inside_subviewport, branch_alpha, viewport_rect, output)

func _fail(reason: String) -> void:
	push_error("SYSTEM FULL 3D UI AUDIT FAIL: " + reason)
	quit(1)
