extends SceneTree

## End-to-end smoke test for the civilian society and visible NPC layer.
## Runs against the canonical main scene so it verifies real manager wiring.

func _initialize() -> void:
	call_deferred("_run_validation")


func _run_validation() -> void:
	var packed := load("res://MainScene.tscn") as PackedScene
	if packed == null:
		_fail("MainScene.tscn could not be loaded")
		return

	var scene := packed.instantiate()
	if scene == null:
		_fail("MainScene.tscn could not be instantiated")
		return
	root.add_child(scene)

	for _frame in range(4):
		await process_frame

	var society := scene.get_node_or_null("AINPCSocietyManager")
	var daily_life := scene.get_node_or_null("NPCDailyLifeManager")
	var population := scene.find_child("NPCVisiblePopulationManager", true, false)
	var social := scene.find_child("NPCSocialInteractionManager", true, false)
	var navigation := scene.find_child("NPCCityNavigationManager", true, false)

	if society == null or daily_life == null:
		_fail("Society or daily-life manager was not mounted")
		return
	if population == null:
		_fail("Visible population manager was not mounted")
		return
	if social == null or navigation == null:
		_fail("Social or city navigation manager was not mounted")
		return

	var residents: Array = society.call("get_living_npcs", 2)
	if residents.size() < 18:
		_fail("Expected seeded Baghdad residents; found " + str(residents.size()))
		return
	var resident_elders := 0
	for resident in residents:
		if float(resident.get("age_years", 0.0)) >= 65.0:
			resident_elders += 1
	if resident_elders < 2:
		_fail("Seeded Baghdad society does not include enough elderly residents")
		return

	var pedestrians: Dictionary = population.get("pedestrians")
	if pedestrians.size() < mini(18, residents.size()):
		_fail("Visible civilian actors were not created; found " + str(pedestrians.size()))
		return
	var population_status: Dictionary = population.call("get_visible_population_status")
	if int(population_status.get("visible_children", 0)) < 2 or int(population_status.get("visible_elders", 0)) < 2:
		_fail("Visible NPC population is missing child or elderly demographic coverage")
		return
	if int(population_status.get("walking_civilians", 0)) < 1:
		_fail("Seeded NPC daily routines did not assign any immediate pedestrian destinations")
		return

	var loaded_models := 0
	var child_models := 0
	var elder_models := 0
	var child_walk_model: Node
	var elder_walk_model: Node
	var adult_walk_model: Node
	for npc_id in pedestrians.keys():
		var record: Dictionary = pedestrians[npc_id]
		var visual := record.get("visual") as Node
		if not is_instance_valid(visual):
			_fail("Visible NPC has no character visual: " + str(npc_id))
			return
		var imported := visual.get("imported_model") as Node3D
		if is_instance_valid(imported):
			loaded_models += 1
			var status: Dictionary = visual.call("get_character_status")
			if not bool(status.get("idle_blink_enabled", false)):
				_fail("Visible civilian NPC idle blinking is disabled: " + str(npc_id))
				return
			if int(status.get("hairstyle_mesh_count", 0)) < 1 or int(status.get("face_detail_mesh_count", 0)) < 1:
				_fail("Visible civilian NPC is missing runtime hair or face details: " + str(npc_id))
				return
			if str(status.get("hair_style", "")).is_empty() or str(status.get("outfit_id", "")).is_empty():
				_fail("Visible civilian NPC appearance profile is incomplete: " + str(npc_id))
				return
			if not bool(status.get("facial_animation_ready", false)) or not bool(status.get("speech_animation_ready", false)):
				_fail("Visible civilian NPC is missing facial expression or speech animation controls: " + str(npc_id))
				return
			visual.call("set_facial_expression", "happy")
			visual.call("set_viseme_weights", {"aa": 0.45})
			if bool(status.get("has_speech_blend_shapes", false)):
				if absf(_find_blend_shape_weight(imported, "viseme_aa") - 0.45) > 0.03:
					_fail("Visible civilian NPC speech blend shape did not respond: " + str(npc_id))
					return
			else:
				if not bool(status.get("jaw_speech_fallback_ready", false)):
					_fail("Visible civilian NPC has neither speech morphs nor jaw-bone speech fallback: " + str(npc_id))
					return
				var jaw_pose_found := false
				for skeleton_node in imported.find_children("*", "Skeleton3D", true, false):
					var rig := skeleton_node as Skeleton3D
					var jaw_index := rig.find_bone("jaw")
					if jaw_index >= 0:
						jaw_pose_found = true
						if rig.get_bone_pose_rotation(jaw_index).is_equal_approx(Quaternion.IDENTITY):
							_fail("Visible civilian NPC jaw-bone speech fallback did not animate: " + str(npc_id))
							return
						break
				if not jaw_pose_found:
					_fail("Visible civilian NPC speech fallback reports ready without a jaw bone: " + str(npc_id))
					return
			visual.call("clear_visemes")
			var age_group := str(visual.get("age_group"))
			var model_path := str(visual.get("selected_model_path"))
			if age_group == "child":
				child_models += 1
				if child_walk_model == null:
					child_walk_model = visual
				if not model_path.contains("SYSTEM_Humanoid_Child_"):
					_fail("Child resident loaded an incorrect GLB model: " + model_path)
					return
			elif age_group == "elder":
				elder_models += 1
				if elder_walk_model == null:
					elder_walk_model = visual
				if not model_path.contains("SYSTEM_Humanoid_Elder_"):
					_fail("Elder resident loaded an incorrect GLB model: " + model_path)
					return
			elif adult_walk_model == null:
				adult_walk_model = visual

	if loaded_models < 18:
		_fail("Visible NPCs are falling back instead of loading their GLB models; loaded=" + str(loaded_models))
		return
	if child_models < 2:
		_fail("Child resident GLB models were not represented in the visible population")
		return
	if elder_models < 2:
		_fail("Elder resident GLB models were not represented in the visible population")
		return
	if child_walk_model == null or elder_walk_model == null:
		_fail("Child or elder GLB visual was unavailable for locomotion acceptance")
		return
	var child_status: Dictionary = child_walk_model.call("get_character_status")
	if str(child_status.get("age_group", "")) != "child" or float(child_status.get("age", 99.0)) >= 18.0:
		_fail("Child NPC GLB did not preserve its age-specific visual profile")
		return
	if str(child_status.get("gender", "")) not in ["male", "female"] or str(child_status.get("face_shape", "")).is_empty() or str(child_status.get("hair_color", "")).is_empty():
		_fail("Child NPC GLB is missing gender, face or hair appearance data")
		return
	var child_walk_clip := false
	for clip_name in child_status.get("animation_clips", []):
		if "walk" in str(clip_name).to_lower():
			child_walk_clip = true
			break
	if not child_walk_clip:
		_fail("Child NPC GLB has no walk clip for safe evasion fallback")
		return
	child_walk_model.call("set_activity", "attack")
	var child_attack_status: Dictionary = child_walk_model.call("get_character_status")
	if str(child_attack_status.get("activity", "")) != "idle":
		_fail("Child civilian NPC was allowed to initiate an offensive attack")
		return
	child_walk_model.call("respond_to_attack")
	# Allow the AnimationPlayer to enter its playback frame before reading runtime state.
	await process_frame
	var child_evasion_status: Dictionary = child_walk_model.call("get_character_status")
	print("SYSTEM NPC CHILD EVASION DIAGNOSTIC: " + JSON.stringify({
		"activity": child_evasion_status.get("activity", ""),
		"animation_playing": child_evasion_status.get("animation_playing", false),
		"current_animation": child_evasion_status.get("current_animation", ""),
		"has_animation_player": child_evasion_status.get("has_animation_player", false),
		"animation_clips": child_evasion_status.get("animation_clips", [])
	}))
	var child_evasion_clip := str(child_evasion_status.get("current_animation", "")).to_lower()
	var child_has_visible_locomotion := child_evasion_clip.contains("walk") or child_evasion_clip.contains("run")
	if str(child_evasion_status.get("activity", "")) != "evade" or not bool(child_evasion_status.get("animation_playing", false)) or not child_has_visible_locomotion:
		_fail("Child NPC did not switch into visible walk-cycle evasion when attacked")
		return
	var elder_status: Dictionary = elder_walk_model.call("get_character_status")
	if str(elder_status.get("age_group", "")) != "elder" or float(elder_status.get("age", 0.0)) < 65.0:
		_fail("Elder NPC GLB did not preserve its age-specific visual profile")
		return
	if str(elder_status.get("gender", "")) not in ["male", "female"] or str(elder_status.get("face_shape", "")).is_empty() or str(elder_status.get("hair_color", "")).is_empty():
		_fail("Elder NPC GLB is missing gender, face or hair appearance data")
		return
	var elder_walk_clip := false
	for clip_name in elder_status.get("animation_clips", []):
		if "walk" in str(clip_name).to_lower():
			elder_walk_clip = true
			break
	if not elder_walk_clip:
		_fail("Elder NPC GLB has no walk animation clip")
		return
	elder_walk_model.call("set_activity", "walk")
	var elder_walking_status: Dictionary = elder_walk_model.call("get_character_status")
	if not bool(elder_walking_status.get("animation_playing", false)) or not str(elder_walking_status.get("current_animation", "")).to_lower().contains("walk"):
		_fail("Elder NPC did not start its imported walk cycle")
		return
	if adult_walk_model == null:
		_fail("No adult GLB model was available for walk animation acceptance")
		return
	var adult_status: Dictionary = adult_walk_model.call("get_character_status")
	var walk_clip_found := false
	for clip_name in adult_status.get("animation_clips", []):
		if "walk" in str(clip_name).to_lower():
			walk_clip_found = true
			break
	if not walk_clip_found:
		_fail("Adult NPC GLB has no imported walk animation clip")
		return
	var walk_candidates: Array[String] = ["walk"]
	var prefixed_walk_clip := str(adult_walk_model.call("_find_activity_animation_clip",
		walk_candidates, PackedStringArray(["Armature|Walk_Cycle"])))
	if prefixed_walk_clip != "Armature|Walk_Cycle":
		_fail("NPC animation matcher did not recognize exporter-prefixed walk clips")
		return
	var run_candidates: Array[String] = ["Run_Cycle", "Walk_Cycle"]
	var preferred_run_clip := str(adult_walk_model.call("_find_activity_animation_clip",
		run_candidates, PackedStringArray(["Armature|Walk_Cycle", "Rig|Run_Cycle"])))
	if preferred_run_clip != "Rig|Run_Cycle":
		_fail("NPC animation matcher did not prioritize a run clip over its walk fallback")
		return
	adult_walk_model.call("set_activity", "walk")
	var walking_status: Dictionary = adult_walk_model.call("get_character_status")
	if not bool(walking_status.get("animation_playing", false)) or not str(walking_status.get("current_animation", "")).to_lower().contains("walk"):
		_fail("Adult NPC walk activity did not start its imported walk animation")
		return
	adult_walk_model.call("set_activity", "idle")
	adult_walk_model.call("respond_to_attack")
	var adult_defense_status: Dictionary = adult_walk_model.call("get_character_status")
	if str(adult_defense_status.get("activity", "")) != "defend":
		_fail("Adult civilian NPC did not enter a defensive response when attacked")
		return
	adult_walk_model.call("set_activity", "attack")
	var adult_attack_status: Dictionary = adult_walk_model.call("get_character_status")
	if str(adult_attack_status.get("activity", "")) != "idle":
		_fail("Adult civilian NPC was allowed to initiate an offensive attack")
		return
	adult_walk_model.call("set_activity", "idle")
	adult_walk_model.call("set_eye_direction", Vector2(1.0, 0.5))
	var initial_gaze: Vector2 = adult_walk_model.get("_eye_direction")
	var target_gaze: Vector2 = adult_walk_model.get("_eye_direction_target")
	if not initial_gaze.is_equal_approx(Vector2.ZERO) or not target_gaze.is_equal_approx(Vector2(1.0, 0.5)):
		_fail("NPC gaze target was not separated from its current eye direction.")
		return
	adult_walk_model.call("_process", 0.05)
	var smoothed_gaze: Vector2 = adult_walk_model.get("_eye_direction")
	if smoothed_gaze.x <= 0.0 or smoothed_gaze.x >= target_gaze.x or smoothed_gaze.y <= 0.0 or smoothed_gaze.y >= target_gaze.y:
		_fail("NPC eye gaze did not smoothly interpolate toward its target.")
		return
	adult_walk_model.call("set_eye_direction", Vector2.ZERO)
	adult_walk_model.call("_process", 0.05)
	var returning_gaze: Vector2 = adult_walk_model.get("_eye_direction")
	if returning_gaze.x >= smoothed_gaze.x or returning_gaze.y >= smoothed_gaze.y:
		_fail("NPC eye gaze did not smoothly return toward its neutral direction.")
		return
	adult_walk_model.call("set_eye_direction", Vector2(1.0, 0.5))
	adult_walk_model.call("_process", 0.05)
	var imported_head_gaze: Quaternion = adult_walk_model.get("_head_gaze_applied_offset")
	if imported_head_gaze.is_equal_approx(Quaternion.IDENTITY):
		_fail("Imported NPC head did not subtly follow its smoothed eye gaze")
		return
	adult_walk_model.call("set_eye_direction", Vector2.ZERO)
	adult_walk_model.call("_process", 0.05)
	var imported_head_return: Quaternion = adult_walk_model.get("_head_gaze_applied_offset")
	if imported_head_return.is_equal_approx(imported_head_gaze):
		_fail("Imported NPC head gaze did not begin returning smoothly to neutral")
		return
	adult_walk_model.call("set_facial_expression", "happy")
	var expression_status: Dictionary = adult_walk_model.call("get_character_status")
	if str(expression_status.get("current_expression", "")) != "happy":
		_fail("Adult NPC facial expression controller did not accept a happy expression")
		return
	adult_walk_model.call("set_eye_direction", Vector2(0.4, -0.2))

	var procedural_visual_script := load("res://scripts/npc_humanoid_visual.gd") as Script
	if procedural_visual_script == null:
		_fail("Procedural NPC visual script could not be loaded for eye-gaze validation")
		return
	var procedural_visual := procedural_visual_script.new() as Node
	if procedural_visual == null:
		_fail("Procedural NPC visual could not be instantiated")
		return
	scene.add_child(procedural_visual)
	procedural_visual.call("configure", {"name": "Gaze Validation", "age": 30, "gender": "female"})
	var procedural_eyes: Dictionary = procedural_visual.get("eye_meshes")
	if procedural_eyes.size() < 4:
		_fail("Procedural NPC visual did not create the expected iris and pupil meshes")
		return
	procedural_visual.call("set_eye_direction", Vector2(1.0, 0.5))
	var procedural_initial: Vector2 = procedural_visual.get("eye_direction")
	var procedural_target: Vector2 = procedural_visual.get("eye_direction_target")
	if not procedural_initial.is_equal_approx(Vector2.ZERO) or not procedural_target.is_equal_approx(Vector2(1.0, 0.5)):
		_fail("Procedural NPC eye-gaze target was not kept separate from current gaze")
		return
	procedural_visual.call("_process", 0.05)
	var procedural_smoothed: Vector2 = procedural_visual.get("eye_direction")
	if procedural_smoothed.x <= 0.0 or procedural_smoothed.x >= 1.0 or procedural_smoothed.y <= 0.0 or procedural_smoothed.y >= 0.5:
		_fail("Procedural NPC eyes did not smoothly follow the gaze target")
		return
	var head_index := int(procedural_visual.get("bone_ids").get("head", -1))
	if head_index < 0:
		_fail("Procedural NPC head bone was not available for gaze-follow validation")
		return
	var head_gaze_pose: Quaternion = procedural_visual.get("head_look_rotation")
	if head_gaze_pose.is_equal_approx(Quaternion.IDENTITY):
		_fail("Procedural NPC head did not subtly follow the smoothed eye gaze")
		return
	procedural_visual.call("set_eye_direction", Vector2.ZERO)
	procedural_visual.call("_process", 0.05)
	var procedural_returning: Vector2 = procedural_visual.get("eye_direction")
	if procedural_returning.x >= procedural_smoothed.x or procedural_returning.y >= procedural_smoothed.y:
		_fail("Procedural NPC eyes did not smoothly return to neutral gaze")
		return
	procedural_visual.call("set_eye_direction", Vector2(2.0, -2.0))
	var procedural_clamped: Vector2 = procedural_visual.get("eye_direction_target")
	if not procedural_clamped.is_equal_approx(Vector2(1.0, -1.0)):
		_fail("Procedural NPC eye-gaze input was not safely clamped")
		return
	procedural_visual.queue_free()

	var saved_navigation: Variant = population.get("navigation_manager")
	population.set("navigation_manager", null)
	var fallback_route: Array = population.call("_find_pedestrian_route", "Baghdad", Vector3.ZERO, Vector3(8.0, 0.0, 6.0))
	population.set("navigation_manager", saved_navigation)
	if fallback_route.size() != 2 or (fallback_route.back() as Vector3).distance_to(Vector3(8.0, 0.0, 6.0)) > 0.01:
		_fail("Pedestrian manager did not build a safe block-route fallback when navigation returned no route")
		return

	var moving_adult_id := ""
	for resident in residents:
		var resident_age := float(resident.get("age_years", 0.0))
		if resident_age >= 18.0 and resident_age < 65.0:
			moving_adult_id = str(resident.get("id", ""))
			break
	if moving_adult_id.is_empty():
		_fail("No working-age Baghdad resident was available for pedestrian movement acceptance")
		return
	var moving_adult: Dictionary = society.call("get_npc", moving_adult_id)
	moving_adult["current_action"] = "work"
	society.npcs[moving_adult_id] = moving_adult
	population.call("_set_pedestrian_destination", moving_adult_id, moving_adult)
	var movement_record: Dictionary = population.get("pedestrians").get(moving_adult_id, {})
	var movement_path: Array = movement_record.get("path", [])
	if movement_path.is_empty():
		_fail("Working-age civilian NPC did not receive a pedestrian route to work")
		return
	var moving_actor := movement_record.get("actor") as Node3D
	if not is_instance_valid(moving_actor):
		_fail("Working-age civilian NPC route has no visible actor")
		return
	# Clear nearby actors only inside this isolated acceptance scene so the
	# movement assertion measures the route follower rather than crowd blocking.
	var crowd_index := 0
	for other_id in population.get("pedestrians").keys():
		if str(other_id) == moving_adult_id:
			continue
		var other_record: Dictionary = population.get("pedestrians").get(other_id, {})
		var other_actor := other_record.get("actor") as Node3D
		if is_instance_valid(other_actor):
			other_actor.position = moving_actor.position + Vector3(500.0 + float(crowd_index) * 5.0, 0.0, 500.0)
			crowd_index += 1
	var start_position := moving_actor.position
	var start_rotation := moving_actor.rotation.y
	population.call("_update_pedestrians", 0.25)
	if moving_actor.position.distance_to(start_position) <= 0.001:
		_fail("Visible civilian NPC did not advance along its pedestrian route")
		return
	var smoothed_record: Dictionary = population.get("pedestrians").get(moving_adult_id, {})
	var smoothed_speed := float(smoothed_record.get("current_speed", 0.0))
	if smoothed_speed <= 0.0 or smoothed_speed >= 1.45:
		_fail("NPC locomotion did not accelerate smoothly from rest toward its walking speed")
		return
	var smoothed_path: Array = smoothed_record.get("path", [])
	if smoothed_path.is_empty():
		_fail("NPC locomotion route ended unexpectedly during acceleration acceptance")
		return
	var next_waypoint: Vector3 = smoothed_path[0]
	var facing_direction := next_waypoint - moving_actor.position
	facing_direction.y = 0.0
	var target_heading := atan2(facing_direction.x, facing_direction.z)
	if is_equal_approx(moving_actor.rotation.y, start_rotation) or absf(wrapf(target_heading - moving_actor.rotation.y, -PI, PI)) < 0.01:
		_fail("NPC turning did not ease toward its travel direction")
		return
	var updated_population_status: Dictionary = population.call("get_visible_population_status")
	if int(updated_population_status.get("walking_civilians", 0)) < 1:
		_fail("Visible NPC status did not report an active walking civilian")

	var child_id := ""
	for npc in residents:
		if float(npc.get("age_years", 99.0)) < 18.0:
			child_id = str(npc.get("id", ""))
			break
	if child_id.is_empty():
		_fail("Seeded society has no child residents")
		return
	if bool(society.call("set_activity", child_id, "work")):
		_fail("A minor was incorrectly allowed to enter the work activity")

	var linked_child_id := ""
	for resident in residents:
		if float(resident.get("age_years", 99.0)) < 18.0 and resident.get("parent_ids", []).size() >= 2:
			linked_child_id = str(resident.get("id", ""))
			break
	if linked_child_id.is_empty():
		_fail("Seeded Baghdad children were not linked to their married NPC parents")
		return
	var family_tree: Dictionary = society.call("get_family_tree", linked_child_id)
	if family_tree.get("parents", []).size() < 2:
		_fail("NPC family-tree lookup did not return both parents for a seeded child")
		return

	var social_status: Dictionary = social.call("get_social_status")
	if not bool(social_status.get("active", false)):
		_fail("NPC social interaction manager is not processing")

	var navigation_status: Dictionary = navigation.call("get_navigation_status")
	if not bool(navigation_status.get("active", false)):
		_fail("NPC city navigation manager is not connected to the city region")

	print("SYSTEM NPC SOCIETY OK: residents=", residents.size(),
		" visible=", pedestrians.size(),
		" GLB_models=", loaded_models,
		" child_GLB_models=", child_models,
		" elder_GLB_models=", elder_models)
	print("SYSTEM NPC SOCIAL STATUS: ", social_status)
	print("SYSTEM NPC NAVIGATION STATUS: ", navigation_status)
	print("SYSTEM NPC SOCIETY RUNTIME VALIDATION PASSED")
	quit(0)


func _find_blend_shape_weight(root: Node, shape_name: String) -> float:
	if root is MeshInstance3D:
		var mesh_node := root as MeshInstance3D
		if mesh_node.mesh != null:
			for shape_index in range(mesh_node.mesh.get_blend_shape_count()):
				if str(mesh_node.mesh.get_blend_shape_name(shape_index)) == shape_name:
					return mesh_node.get_blend_shape_value(shape_index)
	for child in root.get_children():
		var result := _find_blend_shape_weight(child, shape_name)
		if result >= 0.0:
			return result
	return -1.0


func _fail(reason: String) -> void:
	push_error("SYSTEM NPC SOCIETY RUNTIME VALIDATION FAILED: " + reason)
	quit(1)
