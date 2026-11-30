extends SceneTree

const Profiles = preload("res://scripts/system_leader_character_profiles.gd")
const Wardrobe = preload("res://scripts/system_character_wardrobe.gd")
const BinderScript = preload("res://scripts/system_leader_visual_binder.gd")

const LEADERS := [
	{
		"scene": "res://scenes/miyar_character.tscn",
		"id": "system_miyar",
		"name": "ميار",
		"approved_path": "res://assets/leaders/miyar/miyar_approved.tscn"
	},
	{
		"scene": "res://scenes/adam_character.tscn",
		"id": "system_adam",
		"name": "آدم",
		"approved_path": "res://assets/leaders/adam/adam_approved.tscn"
	}
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if Wardrobe.WORLD_IDS.size() != 4:
		_fail("Wardrobe catalogue must retain all four worlds")
		return
	for profile in [Profiles.get_miyar_profile(), Profiles.get_adam_profile()]:
		if str(profile.get("skin_tone", "")) != "very_fair_ivory":
			_fail("Both leaders must retain the approved very fair ivory complexion")
			return
		for world_id in Wardrobe.WORLD_IDS:
			if Wardrobe.get_miyar_outfit(str(world_id)).is_empty() or Wardrobe.get_adam_outfit(str(world_id)).is_empty():
				_fail("A leader wardrobe profile is missing for world " + str(world_id))
				return
	for outfit in Wardrobe.OUTFIT_CATALOG:
		var description := (str(outfit.get("title", "")) + " " + str(outfit.get("description", ""))).to_lower()
		for forbidden in ["عقال", "شماغ", "دشداشة"]:
			if description.contains(forbidden):
				_fail("A forbidden traditional clothing item entered the wardrobe catalogue")
				return

	for spec in LEADERS:
		var packed := load(str(spec.scene)) as PackedScene
		if packed == null:
			_fail("Leader scene failed to load: " + str(spec.scene))
			return
		var leader := packed.instantiate()
		get_root().add_child(leader)
		await process_frame

		var binder := leader.get_node_or_null("CharacterModelRoot/ModelAttachmentPoint/ApprovedVisualBinder")
		if binder == null:
			_fail(str(spec.name) + " is missing its dedicated visual binder")
			return
		if str(binder.get("leader_id")) != str(spec.id):
			_fail(str(spec.name) + " binder has the wrong identity")
			return
		if str(binder.get("approved_model_path")) != str(spec.approved_path):
			_fail(str(spec.name) + " scene is not connected to its identity-specific model wrapper")
			return
		if str(binder.call("get_visual_status")) != "approved_model_attached":
			_fail(str(spec.name) + " approved GLB did not mount: " + str(binder.call("get_visual_status")))
			return
		if not bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " binder reports no mounted approved model")
			return

		var model := binder.get("attached_model") as Node3D
		if model == null:
			_fail(str(spec.name) + " attached model root is invalid")
			return
		if str(model.get_meta("system_complexion_visual_status", "")) != "visual_complexion_applied":
			_fail(str(spec.name) + " fair ivory skin was not applied to actual skin meshes")
			return
		if int(model.get_meta("system_skin_surface_count", 0)) < 2:
			_fail(str(spec.name) + " does not expose separate body/face/hand skin surfaces")
			return
		if not _find_skin_mesh(model, Profiles.get_profile(str(spec.id)).get("skin_material", {}).get("base_color", Color.BLACK)):
			_fail(str(spec.name) + " skin mesh is missing the approved ivory material override")
			return
		if not _has_face_shapes(model):
			_fail(str(spec.name) + " is missing real facial expression morph targets")
			return
		for animation_alias in ["idle", "walk", "run"]:
			if not bool(binder.call("has_leader_animation", animation_alias)):
				_fail(str(spec.name) + " is missing required animation: " + animation_alias)
				return
		if not model.has_method("apply_system_expression"):
			_fail(str(spec.name) + " is missing the facial expression adapter")
			return
		for expression_name in ["neutral", "happy", "laughing", "shy", "excited", "concerned", "serious", "surprised", "thinking", "presenting"]:
			if not bool(model.call("apply_system_expression", expression_name)):
				_fail(str(spec.name) + " cannot drive facial expression: " + expression_name)
				return
		if not model.has_method("apply_system_outfit"):
			_fail(str(spec.name) + " is missing the world outfit visual adapter")
			return
		for world_id in ["modern", "history", "fantasy", "greed"]:
			if not bool(model.call("apply_system_outfit", {}, world_id, "identity_signature")):
				_fail(str(spec.name) + " cannot activate outfit geometry for world " + world_id)
				return
			var active_group: String = "system_outfit_" + str(world_id)
			if _count_visible_group_meshes(model, active_group) < 1:
				_fail(str(spec.name) + " has no visible garment meshes for world " + world_id)
				return
			for other_world in ["modern", "history", "fantasy", "greed"]:
				if other_world != world_id and _count_visible_group_meshes(model, "system_outfit_" + other_world) > 0:
					_fail(str(spec.name) + " left another world's outfit visible while switching to " + world_id)
					return
		print("LEADER_RUNTIME_PASS identity=", spec.id, " skin=ivory face_shapes=true animations=true outfits=4_worlds")
		leader.queue_free()
		await process_frame

		var probe := BinderScript.new() as Node3D
		probe.set("leader_id", str(spec.id))
		get_root().add_child(probe)
		var generic_path := "res://assets/characters/SYSTEM_Humanoid_Female.glb" if str(spec.id) == "system_miyar" else "res://assets/characters/SYSTEM_Humanoid_Male.glb"
		if bool(probe.call("attach_approved_model", generic_path)):
			_fail(str(spec.name) + " accepted a generic NPC humanoid as its identity")
			return
		if str(probe.call("get_visual_status")) != "generic_substitute_rejected":
			_fail(str(spec.name) + " did not reject a generic NPC substitute")
			return
		probe.queue_free()
		await process_frame

	print("LEADER_VISUAL_BINDING_VALIDATION_PASSED: both original identity assets mounted and passed runtime checks")
	quit(0)


func _find_skin_mesh(root: Node, expected_color: Color) -> bool:
	var nodes: Array[Node] = [root]
	while not nodes.is_empty():
		var current: Node = nodes.pop_back()
		if current is MeshInstance3D and (current.name.to_lower().contains("_body") or current.name.to_lower().contains("_faceskin")):
			var mesh_instance := current as MeshInstance3D
			if mesh_instance.mesh != null and mesh_instance.mesh.get_surface_count() > 0:
				var material := mesh_instance.get_surface_override_material(0) as StandardMaterial3D
				if material != null and material.albedo_color.is_equal_approx(expected_color):
					return true
		for child in current.get_children():
			nodes.append(child)
	return false


func _count_visible_group_meshes(root: Node, group_name: String) -> int:
	var count := 0
	var nodes: Array[Node] = [root]
	while not nodes.is_empty():
		var current: Node = nodes.pop_back()
		if current is GeometryInstance3D and current.is_in_group(group_name) and current.visible:
			count += 1
		for child in current.get_children():
			nodes.append(child)
	return count


func _has_face_shapes(root: Node) -> bool:
	var required := ["smile", "confident", "concerned", "thinking", "presenting", "blink"]
	var found: Array[String] = []
	var nodes: Array[Node] = [root]
	while not nodes.is_empty():
		var current: Node = nodes.pop_back()
		if current is MeshInstance3D:
			var mesh_instance := current as MeshInstance3D
			if mesh_instance.mesh != null:
				for index in range(mesh_instance.mesh.get_blend_shape_count()):
					var shape_name := str(mesh_instance.mesh.get_blend_shape_name(index)).to_lower()
					if required.has(shape_name) and not found.has(shape_name):
						found.append(shape_name)
		for child in current.get_children():
			nodes.append(child)
	return found.size() == required.size()


func _fail(reason: String) -> void:
	push_error("LEADER VISUAL BINDING VALIDATION FAILED: " + reason)
	quit(1)
