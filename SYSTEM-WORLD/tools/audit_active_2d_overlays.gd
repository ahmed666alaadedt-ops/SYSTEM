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
	_audit_node(scene, true, false, visible_2d_paths)
	if not visible_2d_paths.is_empty():
		_fail("Visible 2D game-facing UI remains outside spatial SubViewport displays: " + "\n".join(visible_2d_paths))
		return

	print("SYSTEM FULL 3D UI AUDIT PASS: no visible CanvasLayer or Control overlays outside spatial SubViewport displays.")
	quit(0)


func _audit_node(node: Node, ancestor_visible: bool, inside_subviewport: bool, output: Array[String]) -> void:
	var branch_inside_subviewport := inside_subviewport or node is SubViewport
	var branch_visible := ancestor_visible
	if node is CanvasLayer:
		branch_visible = branch_visible and (node as CanvasLayer).visible
	elif node is CanvasItem:
		branch_visible = branch_visible and (node as CanvasItem).visible

	if not branch_inside_subviewport and branch_visible:
		if node is CanvasLayer:
			output.append("CanvasLayer: " + str(node.get_path()))
		elif node is Control:
			output.append("Control (" + node.get_class() + "): " + str(node.get_path()))

	for child in node.get_children():
		_audit_node(child, branch_visible, branch_inside_subviewport, output)


func _fail(reason: String) -> void:
	push_error("SYSTEM FULL 3D UI AUDIT FAIL: " + reason)
	quit(1)
