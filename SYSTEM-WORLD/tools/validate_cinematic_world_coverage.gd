extends SceneTree

const MAIN_SCENE_PATH := "res://MainScene.tscn"
const EXPECTED_WORLD_NODES := {
	0: "FantasyWorldEnvironment",
	1: "HistoricalCivilizationsEnvironment",
	2: "ModernWorldRegionManager",
	3: "GreedIslandEnvironment"
}
const WORLD_NAMES := {
	0: "Fantasy",
	1: "Historical",
	2: "Modern",
	3: "Greed Island"
}


func _initialize() -> void:
	call_deferred("_run_validation")


func _run_validation() -> void:
	var packed_scene := load(MAIN_SCENE_PATH) as PackedScene
	if packed_scene == null:
		_fail("Canonical main scene could not be loaded.")
		return

	var main_scene := packed_scene.instantiate() as Node3D
	if main_scene == null:
		_fail("Canonical main scene did not instantiate as Node3D.")
		return

	root.add_child(main_scene)
	for frame_index in range(18):
		await process_frame

	var world_manager := main_scene.get("world_manager") as Node
	if world_manager == null:
		_fail("Canonical WorldManager was not initialized by main.gd.")
		return

	var world_mesh_counts: Dictionary = {}
	for world_id in [0, 1, 2, 3]:
		world_manager.call("switch_world", world_id)
		for frame_index in range(3):
			await process_frame

		var world_root := world_manager.call("get_world_root", world_id) as Node3D
		if world_root == null:
			_fail("%s world root is missing." % WORLD_NAMES[world_id])
			return
		if not world_root.visible:
			_fail("%s world did not become visible after switching." % WORLD_NAMES[world_id])
			return
		if int(world_manager.get("active_world")) != world_id:
			_fail("%s world was not registered as the active world." % WORLD_NAMES[world_id])
			return

		var expected_node_name: String = EXPECTED_WORLD_NODES[world_id]
		var expected_node := world_root.get_node_or_null(NodePath(expected_node_name))
		if expected_node == null:
			var direct_children: PackedStringArray = []
			for child in world_root.get_children():
				direct_children.append(child.name)
			_fail("%s world is missing its original geometry manager (%s). Direct children: %s" % [WORLD_NAMES[world_id], expected_node_name, ", ".join(direct_children)])
			return

		var meshes := world_root.find_children("*", "MeshInstance3D", true, false)
		var valid_mesh_count := 0
		for mesh_node in meshes:
			var mesh_instance := mesh_node as MeshInstance3D
			if mesh_instance != null and mesh_instance.mesh != null:
				valid_mesh_count += 1
		if valid_mesh_count == 0:
			_fail("%s world has no assigned 3D mesh resources for cinematic coverage." % WORLD_NAMES[world_id])
			return
		world_mesh_counts[WORLD_NAMES[world_id]] = valid_mesh_count

		if world_id == 3 and bool(world_manager.call("is_combat_allowed")):
			_fail("Greed Island cinematic preview unexpectedly enabled combat.")
			return

	print("SYSTEM CINEMATIC WORLD COVERAGE PASS: ", world_mesh_counts)
	quit(0)


func _fail(message: String) -> void:
	push_error("SYSTEM CINEMATIC WORLD COVERAGE FAIL: " + message)
	quit(1)
