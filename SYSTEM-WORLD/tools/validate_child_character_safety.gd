extends SceneTree

const CHARACTER_SCRIPT := preload("res://scripts/npc_character_model.gd")
const SOCIETY_SCRIPT := preload("res://scripts/ai_npc_society_manager.gd")
const DAILY_LIFE_SCRIPT := preload("res://scripts/npc_daily_life_manager.gd")
const POPULATION_SCRIPT := preload("res://scripts/npc_visible_population_manager.gd")
const THREAT_RECEIVER_SCRIPT := preload("res://scripts/npc_threat_receiver.gd")

func _initialize() -> void:
	node_added.connect(_on_test_node_added)
	call_deferred("_run_validation")


func _on_test_node_added(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		var mesh_resource: Mesh = mesh_instance.mesh
		if not is_instance_valid(mesh_resource):
			print("SYSTEM CHILD QA TRANSIENT NULL MESH: ", str(mesh_instance.get_path()))
		else:
			var mesh_rid: RID = mesh_resource.get_rid()
			if not mesh_rid.is_valid():
				print("SYSTEM CHILD QA TRANSIENT INVALID MESH RID: ", str(mesh_instance.get_path()))
	elif node is MultiMeshInstance3D:
		var multi_instance := node as MultiMeshInstance3D
		if not is_instance_valid(multi_instance):
			return
		var multi_resource: MultiMesh = multi_instance.multimesh
		if not is_instance_valid(multi_resource):
			print("SYSTEM CHILD QA TRANSIENT NULL MULTIMESH: ", str(multi_instance.get_path()))
			return
		var multi_mesh: Mesh = multi_resource.mesh
		if not is_instance_valid(multi_mesh):
			print("SYSTEM CHILD QA TRANSIENT NULL MULTIMESH MESH: ", str(multi_instance.get_path()))
			return
		var multi_mesh_rid: RID = multi_mesh.get_rid()
		if not multi_mesh_rid.is_valid():
			print("SYSTEM CHILD QA TRANSIENT INVALID MULTIMESH MESH RID: ", str(multi_instance.get_path()))


func _validate_headless_character_rig(character: Node, label: String) -> bool:
	if DisplayServer.get_name().to_lower() != "headless":
		return true
	var model := character.get("imported_model") as Node3D
	if not is_instance_valid(model):
		return true
	var skeleton_nodes := model.find_children("*", "Skeleton3D", true, false)
	if skeleton_nodes.is_empty():
		push_error("SYSTEM CHILD QA: " + label + " lost its imported skeleton in headless validation")
		return false
	var skeleton := skeleton_nodes[0] as Skeleton3D
	if not is_instance_valid(skeleton) or skeleton.get_bone_count() != 163:
		push_error("SYSTEM CHILD QA: " + label + " did not retain its 163-bone rig")
		return false
	var render_nodes := model.find_children("*", "MeshInstance3D", true, false)
	if not render_nodes.is_empty():
		push_error("SYSTEM CHILD QA: " + label + " retained render-only mesh nodes in headless safety mode")
		return false
	return true

func _run_validation() -> void:
	var child := CHARACTER_SCRIPT.new()
	root.add_child(child)
	child.call("configure", {
		"name": "Child Safety QA",
		"_headless_character_safety_qa": true,
		"gender": "female",
		"age": 10,
		"job": "hunter",
		"world": "fantasy"
	}, 1)
	if not _validate_headless_character_rig(child, "child"):
		quit(1)
		return
	child.call("set_activity", "attack")
	if str(child.get("current_activity")) != "idle":
		push_error("SYSTEM CHILD QA: child entered an offensive combat activity")
		quit(1)
		return
	if not bool(child.call("respond_to_attack")):
		push_error("SYSTEM CHILD QA: child could not trigger a defensive response after being attacked")
		quit(1)
		return
	if str(child.get("current_activity")) != "evade" or not bool(child.get("is_defending")):
		push_error("SYSTEM CHILD QA: child evasive defensive response state was not applied")
		quit(1)
		return
	child.call("set_activity", "attack")
	if str(child.get("current_activity")) != "idle" or bool(child.get("is_defending")):
		push_error("SYSTEM CHILD QA: defensive response allowed a child to initiate an attack")
		quit(1)
		return
	var profile: Dictionary = child.get("appearance_profile")
	if str(profile.get("job", "")) != "civilian" or str(profile.get("occupation", "")) != "civilian":
		push_error("SYSTEM CHILD QA: child profession was not restricted to civilian")
		quit(1)
		return

	var population := POPULATION_SCRIPT.new()
	root.add_child(population)
	var visible_actor := Node3D.new()
	visible_actor.set_script(THREAT_RECEIVER_SCRIPT)
	visible_actor.set("npc_id", "visible_child")
	visible_actor.set("population_manager", population)
	population.add_child(visible_actor)
	var attacker := Node3D.new()
	attacker.position = Vector3(3.0, 0.0, 0.0)
	root.add_child(attacker)
	var visible_child := CHARACTER_SCRIPT.new()
	visible_actor.add_child(visible_child)
	visible_child.call("configure", {"name": "Visible Child QA", "age": 10, "gender": "male", "_headless_character_safety_qa": true}, 0)
	if not _validate_headless_character_rig(visible_child, "visible child"):
		quit(1)
		return
	population.set("pedestrians", {
		"visible_child": {
			"actor": visible_actor,
			"visual": visible_child,
			"destination": Vector3.ZERO,
			"path": [],
			"walking": false,
			"animation_walking": false
		}
	})
	if not bool(visible_actor.call("receive_threat", attacker)):
		push_error("SYSTEM CHILD QA: visible population did not route an attack into a defensive escape")
		quit(1)
		return
	var visible_record: Dictionary = population.get("pedestrians").get("visible_child", {})
	var escape_path: Array = visible_record.get("path", [])
	if escape_path.is_empty() or float(escape_path[escape_path.size() - 1].x) >= float(visible_actor.position.x):
		push_error("SYSTEM CHILD QA: child did not receive an escape path away from the attacker")
		quit(1)
		return

	var society := SOCIETY_SCRIPT.new()
	root.add_child(society)
	var child_npc_id: String = society.call("create_npc", "Child Resident QA", 0, 10.0, "curious", "police")
	var child_npc: Dictionary = society.call("get_npc", child_npc_id)
	if str(child_npc.get("occupation", "")) != "student":
		push_error("SYSTEM CHILD QA: society manager did not normalize a minor to student")
		quit(1)
		return
	if bool(society.call("set_activity", child_npc_id, "work")):
		push_error("SYSTEM CHILD QA: society manager allowed formal work for a minor")
		quit(1)
		return
	if not bool(society.call("set_activity", child_npc_id, "socialize")):
		push_error("SYSTEM CHILD QA: society manager blocked ordinary minor social life")
		quit(1)
		return

	var adult_official_id: String = society.call("create_npc", "Adult Official QA", 0, 30.0, "balanced", "police")
	var adult_official: Dictionary = society.call("get_npc", adult_official_id)
	if str(adult_official.get("occupation", "")) != "civilian":
		push_error("SYSTEM NPC QA: civilian society allowed an NPC to hold a police/official occupation")
		quit(1)
		return

	var daily_life := DAILY_LIFE_SCRIPT.new()
	daily_life.society_manager = society
	society.set("simulation_hours", 9.0)
	var teen_profile := {"age_years": 17.0, "occupation": "police", "parent_ids": []}
	var normal_needs := {"hunger": 100.0, "thirst": 100.0, "hygiene": 100.0, "energy": 100.0, "social": 100.0}
	if str(daily_life.call("_choose_action", teen_profile, normal_needs)) != "school":
		push_error("SYSTEM CHILD QA: minor daily schedule did not choose school instead of employment")
		quit(1)
		return
	society.set("simulation_hours", 17.0)
	if str(daily_life.call("_choose_action", teen_profile, normal_needs)) == "work":
		push_error("SYSTEM CHILD QA: minor daily schedule assigned employment outside school hours")
		quit(1)
		return

	var adult := CHARACTER_SCRIPT.new()
	root.add_child(adult)
	adult.call("configure", {
		"name": "Adult Combat QA",
		"_headless_character_safety_qa": true,
		"gender": "male",
		"age": 28,
		"job": "hunter"
	}, 0)
	if not _validate_headless_character_rig(adult, "adult"):
		quit(1)
		return
	adult.call("set_activity", "attack")
	if str(adult.get("current_activity")) != "idle":
		push_error("SYSTEM NPC QA: adult civilian NPC was allowed to initiate offensive combat")
		quit(1)
		return
	if not bool(adult.call("respond_to_attack")) or str(adult.get("current_activity")) != "defend":
		push_error("SYSTEM NPC QA: adult civilian NPC could not enter defensive stance after being attacked")
		quit(1)
		return

	var visible_adult_actor := Node3D.new()
	visible_adult_actor.set_script(THREAT_RECEIVER_SCRIPT)
	visible_adult_actor.set("npc_id", "visible_adult")
	visible_adult_actor.set("population_manager", population)
	population.add_child(visible_adult_actor)
	var visible_adult := CHARACTER_SCRIPT.new()
	visible_adult_actor.add_child(visible_adult)
	visible_adult.call("configure", {"name": "Visible Adult QA", "age": 30, "gender": "female", "_headless_character_safety_qa": true}, 0)
	if not _validate_headless_character_rig(visible_adult, "visible adult"):
		quit(1)
		return
	var population_records: Dictionary = population.get("pedestrians")
	population_records["visible_adult"] = {
		"actor": visible_adult_actor,
		"visual": visible_adult,
		"destination": Vector3.ZERO,
		"path": [],
		"walking": false,
		"animation_walking": false
	}
	population.set("pedestrians", population_records)
	attacker.position = Vector3(-3.0, 0.0, 0.0)
	if not bool(visible_adult_actor.call("receive_threat", attacker)):
		push_error("SYSTEM NPC QA: visible adult did not receive defensive threat response")
		quit(1)
		return
	if str(visible_adult.get("current_activity")) != "defend":
		push_error("SYSTEM NPC QA: visible adult did not retain defensive stance")
		quit(1)
		return

	print("SYSTEM NPC QA PASS: civilians do not join missions or initiate combat; minors evade and adults defend/retreat when attacked")
	child.queue_free()
	adult.queue_free()
	population.queue_free()
	attacker.queue_free()
	society.queue_free()
	daily_life.queue_free()
	await process_frame
	quit(0)
