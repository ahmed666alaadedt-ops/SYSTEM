extends SceneTree

func _initialize() -> void:
	call_deferred("_run_validation")

func _run_validation() -> void:
	var packed := load("res://scenes/NPCCharacterShowcase.tscn") as PackedScene
	if packed == null:
		_fail("NPC showcase scene could not be loaded")
		return
	var scene := packed.instantiate()
	if scene == null:
		_fail("NPC showcase scene could not be instantiated")
		return
	root.add_child(scene)
	for _frame in range(5):
		await process_frame

	var characters: Array = scene.get("characters")
	if characters.size() != 8:
		_fail("Expected 8 NPC showcase models; found " + str(characters.size()))
		return

	var model_paths: Dictionary = {}
	var world_ids: Dictionary = {}
	var gender_counts := {"male":0,"female":0}
	var age_groups: Dictionary = {}
	for character in characters:
		if not is_instance_valid(character):
			_fail("Showcase contains an invalid NPC node")
			return
		var imported := character.get("imported_model") as Node3D
		if not is_instance_valid(imported):
			_fail("NPC did not load its Adam/Mayar GLB base: " + str(character.name))
			return
		var status: Dictionary = character.call("get_character_status")
		if str(status.get("model_source","")) != "glb":
			_fail("NPC fell back from its approved GLB base: " + str(character.name))
			return
		if int(status.get("skeleton_count",0)) != 1:
			_fail("NPC must contain exactly one skeleton: " + str(character.name))
			return
		var skeleton := _find_skeleton(imported)
		if skeleton == null or skeleton.get_bone_count() != 163:
			_fail("NPC rig must contain exactly 163 bones: " + str(character.name))
			return
		var model_path := str(character.get("selected_model_path"))
		model_paths[model_path] = true
		var profile: Dictionary = character.get("appearance_profile")
		var gender := str(profile.get("gender",""))
		if not gender_counts.has(gender):
			_fail("Unexpected NPC gender profile: " + gender)
			return
		gender_counts[gender] += 1
		world_ids[str(profile.get("world_id",""))] = true
		age_groups[str(profile.get("age_group",""))] = true
		character.call("set_activity","walk")
		character.call("set_activity","idle")

	var guides: Array = scene.get("guide_characters")
	if guides.size() != 2:
		_fail("Expected both 3D Mayar and Adam guides beside the NPC lineup")
		return
	for guide in guides:
		var guide_model := guide.get("imported_model") as Node3D
		if not is_instance_valid(guide_model):
			_fail("Mayar/Adam guide failed to load its shared GLB")
			return
		var guide_skeleton := _find_skeleton(guide_model)
		if guide_skeleton == null or guide_skeleton.get_bone_count() != 163:
			_fail("Mayar/Adam guide must retain exactly 163 bones")
			return
		model_paths[str(guide.get("selected_model_path"))] = true

	if model_paths.size() != 2:
		_fail("NPCs and guides must share exactly two approved bases (Adam and Mayar); found " + str(model_paths.keys()))
		return
	if gender_counts["male"] != 4 or gender_counts["female"] != 4:
		_fail("Expected four male and four female NPC profiles")
		return
	if world_ids.size() != 4:
		_fail("Expected NPCs across all four worlds")
		return
	if age_groups.size() != 3:
		_fail("Expected adult, elder and child age profiles")
		return

	print("SYSTEM NPC SHOWCASE PASS: 8 GLB NPCs + Mayar/Adam guides; 2 shared bases; 163 bones each; 4 worlds; adult/elder/child profiles.")
	print("SYSTEM NPC SHOWCASE VALIDATION PASSED")
	quit(0)

func _find_skeleton(root_node: Node) -> Skeleton3D:
	for child in root_node.get_children():
		if child is Skeleton3D:
			return child as Skeleton3D
		var nested := _find_skeleton(child)
		if nested != null:
			return nested
	return null

func _fail(reason: String) -> void:
	push_error("SYSTEM NPC SHOWCASE VALIDATION FAILED: " + reason)
	quit(1)
