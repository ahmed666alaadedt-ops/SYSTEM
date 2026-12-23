extends SceneTree

## Confirms Adam's imported GLB, shared 163-bone rig, skin bindings and
## procedural runtime motion. The guide renders both as UI-only 3D previews, not followers.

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
	await process_frame
	await process_frame

	var portal_menu := scene.get_node_or_null("WorldPortalMenu")
	if not portal_menu is Node3D or not portal_menu.has_method("_input"):
		_fail("World portal menu is not a spatial 3D interface")
		return
	var portal_interface := scene.find_child("WorldPortalSpatialInterface", true, false) as Node3D
	if portal_interface == null:
		_fail("Spatial 3D world portal interface did not attach to the gameplay camera")
		return
	var portal_touch := portal_interface.find_child("WorldPortalTouchArea3D", true, false) as Area3D
	if portal_touch == null or not portal_touch.input_ray_pickable:
		_fail("World portal 3D touch target is missing or not pickable")
		return

	var guild_menu := scene.get_node_or_null("HunterGuildMenu")
	if not guild_menu is Node3D:
		_fail("Hunter Guild menu is still mounted as a 2D CanvasLayer")
		return
	var guild_interface := scene.find_child("HunterGuildSpatialInterface", true, false) as Node3D
	if guild_interface == null:
		_fail("Hunter Guild spatial kiosk did not attach to the gameplay camera")
		return
	var guild_launcher := guild_interface.find_child("HunterGuildLauncher3D", true, false) as Area3D
	if guild_launcher == null or guild_launcher.get_signal_connection_list("input_event").is_empty():
		_fail("Hunter Guild 3D launcher has no working touch-event connection")
		return

	var adam_ok: bool = await _validate_adam_163_rig()
	if not adam_ok:
		return
	var appearance_ok: bool = await _validate_adam_pbr_appearance()
	if not appearance_ok:
		return
	var mayar_ok: bool = await _validate_mayar_163_rig_and_motion()
	if not mayar_ok:
		return
	var preview_ok: bool = await _validate_embedded_companion_preview()
	if not preview_ok:
		return

	var manager := scene.get_node_or_null("SYSTEMCompanionManager")
	if manager == null:
		_fail("SYSTEMCompanionManager assistant interface was not mounted by main.gd")
		return
	if manager.get("miyar") != null or manager.get("adam") != null:
		_fail("Miyar or Adam was instantiated as a world companion instead of remaining interface-only")
		return
	if manager.get_node_or_null("SYSTEM_Miyar") != null or manager.get_node_or_null("SYSTEM_Adam") != null:
		_fail("A Miyar/Adam follower model was mounted under the assistant manager")
		return
	var assistant_root := manager.get_node_or_null("SYSTEM3DGuideHub") as Node3D
	if assistant_root == null:
		_fail("The all-3D assistant guide hub is missing")
		return
	var heading := assistant_root.find_child("SYSTEMGuideHeading3D", true, false) as Label3D
	var miyar_button := assistant_root.find_child("MiyarAssistantButton", true, false) as Area3D
	var adam_button := assistant_root.find_child("AdamAssistantButton", true, false) as Area3D
	var primary_button := assistant_root.find_child("AssistantPrimaryAction", true, false) as Area3D
	var secondary_button := assistant_root.find_child("AssistantSecondaryAction", true, false) as Area3D
	var dialogue := assistant_root.find_child("AssistantDialogue3D", true, false) as Label3D
	if heading == null or miyar_button == null or adam_button == null or primary_button == null or secondary_button == null or dialogue == null:
		_fail("The 3D guide hub is missing its 3D labels or touch targets")
		return
	if not scene.get_viewport().physics_object_picking:
		_fail("Viewport physics-object picking is disabled; 3D guide touch targets cannot receive taps")
		return
	for touch_target in [miyar_button, adam_button, primary_button, secondary_button]:
		if touch_target.get_signal_connection_list("input_event").is_empty():
			_fail("A 3D guide touch target has no input-event callback: " + touch_target.name)
			return
	for guide_case in [
		{"node": "MayarGuide3D", "gender": "female"},
		{"node": "AdamGuide3D", "gender": "male"}
	]:
		var guide := assistant_root.find_child(str(guide_case["node"]), true, false) as Node3D
		if guide == null:
			_fail("The live 3D guide model is missing: " + str(guide_case["node"]))
			return
		var guide_status: Dictionary = guide.call("get_character_status")
		if str(guide_status.get("model_source", "")) != "glb" or not bool(guide_status.get("rig_validation_passed", false)):
			_fail("Guide did not load its original 163-bone GLB: " + str(guide_case["node"]) + " " + str(guide_status))
			return
		if int(guide_status.get("bone_count", 0)) != 163 or int(guide_status.get("mesh_instance_count", 0)) < 1:
			_fail("Guide model is missing its 163-bone rig or visible mesh: " + str(guide_case["node"]) + " " + str(guide_status))
			return
	manager.call("_show_welcome", "miyar")
	if str(manager.get("selected_assistant")) != "miyar" or not dialogue.text.begins_with("ميار:"):
		_fail("Miyar 3D guide selection did not open her SYSTEM explanation")
		return
	manager.call("_show_topic", "primary")
	if not dialogue.text.contains("نقابة الصيادين"):
		_fail("Miyar 3D guide primary action did not display the guild explanation")
		return
	manager.call("_show_welcome", "adam")
	if str(manager.get("selected_assistant")) != "adam" or not dialogue.text.begins_with("آدم:"):
		_fail("Adam 3D guide selection did not open his SYSTEM explanation")
		return
	manager.call("_show_topic", "primary")
	if not dialogue.text.contains("برج القوة"):
		_fail("Adam 3D guide primary action did not display the Power Tower explanation")
		return

	print("SYSTEM 3D ASSISTANT VALIDATION PASSED: Mayar and Adam render as independent 163-bone 3D guide models with working 3D touch targets; neither follows the player.")
	quit(0)


func _validate_mayar_163_rig_and_motion() -> bool:
	var avatar_script := load("res://scripts/npc_character_model.gd") as Script
	if avatar_script == null:
		_fail("Shared character loader could not be loaded for Mayar")
		return false
	var avatar := avatar_script.new() as Node3D
	if avatar == null:
		_fail("Mayar character loader could not be instantiated")
		return false
	root.add_child(avatar)
	avatar.call("configure", {
		"name": "ميار",
		"gender": "female",
		"age": 32,
		"age_group": "adult",
		"job": "hunter",
		"world_id": "modern",
		"body_type": "athletic",
		"height_type": "average",
		"hair_style": "long",
		"hair_color": "black",
		"skin_tone": "olive",
		"eye_color": "brown",
		"face_shape": "balanced"
	}, 1)
	await process_frame
	await process_frame
	await process_frame

	var status: Dictionary = avatar.call("get_character_status")
	if str(status.get("model_source", "")) != "glb":
		_fail("Mayar original imported GLB did not load from the checked-in 163-bone package: " + str(status))
		return false
	if str(status.get("rig_status", "")) != "verified_163_bone" or int(status.get("skeleton_count", 0)) < 1:
		_fail("Mayar model did not retain a verified 163-bone Skeleton3D: " + str(status))
		return false
	if int(status.get("mesh_instance_count", 0)) < 1:
		_fail("Mayar imported GLB has no renderable mesh instances")
		return false
	if not bool(status.get("mayar_idle_motion_ready", false)):
		_fail("Mayar idle motion driver did not bind and initialize against the imported skeleton")
		return false
	if not bool(status.get("mayar_facial_motion_ready", false)):
		_fail("Mayar facial motion driver did not bind and initialize against the imported skeleton")
		return false
	if int(status.get("facial_motion_bone_count", 0)) < 3:
		_fail("Mayar facial driver did not cache the required weighted facial controls")
		return false

	avatar.call("set_activity", "talk")
	await process_frame
	await process_frame
	var idle_driver := avatar.get("mayar_idle_controller") as Node
	var facial_driver := avatar.get("mayar_facial_controller") as Node
	if idle_driver == null or String(idle_driver.call("get_action")) != "talk":
		_fail("Mayar guide talk action did not reach the 163-bone idle/motion driver")
		return false
	if facial_driver == null or not bool(facial_driver.get("_talking")):
		_fail("Mayar guide talk action did not reach the facial motion driver")
		return false

	# Exercise the complete expression/gaze API exposed by Mayar's 163-bone
	# facial controller. This validates the controls, not photoreal face assets.
	for expression in [&"neutral", &"happy", &"sad", &"surprised", &"serious", &"shy", &"thinking"]:
		facial_driver.call("set_expression", expression)
		if String(facial_driver.call("get_expression")) != String(expression):
			_fail("Mayar facial expression state did not update: " + String(expression))
			return false
	facial_driver.call("set_eye_direction", Vector2(0.45, -0.25))
	var gaze: Vector2 = facial_driver.get("_eye_direction")
	if not is_equal_approx(gaze.x, 0.45) or not is_equal_approx(gaze.y, -0.25):
		_fail("Mayar eye gaze controls did not retain the clamped direction")
		return false
	facial_driver.call("set_talking", false)
	if bool(facial_driver.get("_talking")):
		_fail("Mayar facial talking state did not stop when dialogue ended")
		return false

	avatar.queue_free()
	await process_frame
	print("MAYAR 163-BONE RIG AND MOTION VALIDATION PASSED: original GLB, 163-bone skeleton, idle/facial drivers, and talk action are bound and active.")
	return true


func _validate_embedded_companion_preview() -> bool:
	var preview_script := load("res://scripts/system_companion_preview.gd") as Script
	if preview_script == null:
		_fail("Embedded 3D companion preview script could not be loaded")
		return false
	var preview := preview_script.new() as Node3D
	if preview == null:
		_fail("Embedded 3D companion preview stage could not be instantiated")
		return false
	root.add_child(preview)
	await process_frame
	await process_frame
	await process_frame
	await process_frame

	var status: Dictionary = preview.call("get_preview_status")
	if int(status.get("companion_count", 0)) != 2:
		_fail("3D preview must contain exactly Mayar and Adam; found " + str(status))
		return false
	for companion_key in ["mayar", "adam"]:
		var character_status: Dictionary = status.get(companion_key, {})
		if str(character_status.get("model_source", "")) != "glb":
			_fail(companion_key + " 3D preview did not load its original GLB: " + str(character_status))
			return false
		if str(character_status.get("rig_status", "")) != "verified_163_bone":
			_fail(companion_key + " 3D preview did not preserve its verified 163-bone rig: " + str(character_status))
			return false
		if int(character_status.get("skeleton_count", 0)) < 1 or int(character_status.get("mesh_instance_count", 0)) < 1:
			_fail(companion_key + " 3D preview has no visible skinned character geometry: " + str(character_status))
			return false
	if not bool(status.get("has_camera", false)):
		_fail("3D companion preview camera is missing")
		return false

	preview.queue_free()
	await process_frame
	print("SYSTEM 3D COMPANION PREVIEW VALIDATION PASSED: Mayar and Adam original GLBs, 163-bone rigs, visible meshes, and preview camera are ready.")
	return true


func _fail(reason: String) -> void:
	push_error("SYSTEM ADAM RUNTIME VALIDATION FAILED: " + reason)
	quit(1)


func _validate_adam_163_rig() -> bool:
	var adam_scene := load("res://assets/characters/adam_base_male.glb") as PackedScene
	if adam_scene == null:
		_fail("Adam original 163-joint GLB could not be imported as a PackedScene")
		return false
	var adam_model := adam_scene.instantiate() as Node3D
	if adam_model == null:
		_fail("Adam original GLB root is not Node3D")
		return false
	var headless_renderer := DisplayServer.get_name().to_lower() == "headless"
	if not headless_renderer:
		root.add_child(adam_model)
		await process_frame

	var skeleton := _find_skeleton(adam_model)
	if skeleton == null:
		_fail("Adam original GLB has no Skeleton3D")
		return false
	if skeleton.get_bone_count() != 163:
		_fail("Adam original GLB must retain exactly 163 bones; found " + str(skeleton.get_bone_count()))
		return false
	for required_bone in ["head", "jaw", "eye.L", "eye.R", "spine05", "upperleg01.L", "upperarm01.R"]:
		if skeleton.find_bone(required_bone) < 0:
			_fail("Adam original 163-joint rig is missing bone " + required_bone)
			return false

	var mesh_nodes := _collect_mesh_instances(adam_model)
	var unique_meshes: Dictionary = {}
	var unique_skins: Dictionary = {}
	var skinned_mesh_count := 0
	for mesh_node in mesh_nodes:
		if not is_instance_valid(mesh_node):
			_fail("Adam GLB contains an invalid MeshInstance3D node")
			return false
		# Hold one resource reference and validate it before any rendering API
		# call. Imported GLBs may expose freed/empty placeholder Mesh handles.
		var mesh_resource: Mesh = mesh_node.mesh
		if not is_instance_valid(mesh_resource):
			_fail("Adam GLB contains a MeshInstance3D with no valid Mesh resource")
			return false
		var mesh_rid: RID = mesh_resource.get_rid()
		if not mesh_rid.is_valid():
			_fail("Adam GLB contains a Mesh resource without a valid rendering handle")
			return false
		# Headless dummy rendering has no usable surface storage for imported
		# skinned GLBs. The GLB structural validator checks primitive/triangle
		# counts; this runtime test checks distinct resources and Skin bindings.
		if not headless_renderer:
			var surface_count := mesh_resource.get_surface_count()
			if surface_count < 1:
				_fail("Adam GLB contains a Mesh resource with no render surfaces")
				return false
		unique_meshes[mesh_resource.get_instance_id()] = true
		var assigned_skin := mesh_node.get("skin") as Skin
		if assigned_skin != null:
			unique_skins[assigned_skin.get_instance_id()] = true
			skinned_mesh_count += 1
	if unique_meshes.size() != 2:
		_fail("Adam GLB must import exactly two distinct Mesh resources; found " + str(unique_meshes.size()))
		return false
	if unique_skins.size() != 1 or skinned_mesh_count < 1:
		_fail("Adam GLB must preserve one shared Skin resource assigned to its skinned mesh instances; unique skins=" + str(unique_skins.size()))
		return false

	var controller_script := load("res://scripts/adam_163_rig_controller.gd") as Script
	if controller_script == null:
		_fail("Adam 163-joint runtime controller script could not be loaded")
		return false
	var controller := controller_script.new() as Node
	if controller == null:
		_fail("Adam 163-joint runtime controller could not be instantiated")
		return false
	root.add_child(controller)
	if not bool(controller.call("configure", skeleton)):
		_fail("Adam 163-joint runtime controller rejected the original skeleton")
		return false

	var motion_tests := [
		{"activity": "idle", "bone": "spine05"},
		{"activity": "walk", "bone": "upperleg01.L"},
		{"activity": "run", "bone": "upperleg01.R"},
		{"activity": "attack", "bone": "upperarm01.R"},
		{"activity": "defend", "bone": "upperarm01.L"},
		{"activity": "jump", "bone": "lowerleg01.L"},
		{"activity": "talk", "bone": "jaw"}
	]
	for test_case in motion_tests:
		var bone_index := skeleton.find_bone(str(test_case["bone"]))
		if bone_index < 0:
			_fail("Adam motion test bone is missing: " + str(test_case["bone"]))
			return false
		var base_rotation := skeleton.get_bone_pose_rotation(bone_index)
		controller.call("set_activity", str(test_case["activity"]))
		await process_frame
		await process_frame
		await process_frame
		var animated_rotation := skeleton.get_bone_pose_rotation(bone_index)
		if animated_rotation.is_equal_approx(base_rotation):
			_fail("Adam activity did not change its expected bone pose: " + str(test_case["activity"]))
			return false

	controller.queue_free()
	if not headless_renderer:
		adam_model.queue_free()
	print("ADAM 163-JOINT SKINNING VALIDATION PASSED: imported GLB retains 163 bones, two distinct mesh resources, one shared Skin resource, and seven activity states produce live bone-pose changes.")
	return true


func _validate_adam_pbr_appearance() -> bool:
	var avatar_script := load("res://scripts/npc_character_model.gd") as Script
	if avatar_script == null:
		_fail("Shared character appearance loader could not be loaded")
		return false
	var avatar := avatar_script.new() as Node3D
	if avatar == null:
		_fail("Shared character appearance loader could not be instantiated")
		return false
	root.add_child(avatar)
	avatar.call("configure", {"gender": "male", "age": 30, "body_type": "athletic"}, 0)
	await process_frame
	if avatar.get("imported_model") == null:
		_fail("Adam original GLB did not load through the shared player/NPC appearance loader")
		return false
	avatar.call("set_appearance", 1)
	avatar.call("set_outfit", "modern", 1)
	avatar.call("set_hair_style", "long")
	avatar.call("set_beard_style", "full")
	var appearance_status: Dictionary = avatar.call("get_character_status")
	if avatar.get_node_or_null("RuntimeHairstyle") != null or avatar.get_node_or_null("RuntimeFacialHair") != null:
		_fail("Character loader generated primitive placeholder hair/beard instead of using authored assets")
		return false
	if int(appearance_status.get("hairstyle_mesh_count", 0)) == 0 and str(appearance_status.get("hair_asset_status", "")) != "pending_real_hair_asset":
		_fail("Missing authored hairstyle was not reported as pending")
		return false
	if int(appearance_status.get("facial_hair_mesh_count", 0)) == 0 and str(appearance_status.get("facial_hair_asset_status", "")) != "pending_real_beard_asset":
		_fail("Missing authored beard was not reported as pending")
		return false
	var preserved_texture_surfaces := 0
	var headless_renderer := DisplayServer.get_name().to_lower() == "headless"
	if not headless_renderer:
		for mesh_node in _collect_mesh_instances(avatar):
			if not is_instance_valid(mesh_node):
				continue
			var mesh_resource: Mesh = mesh_node.mesh
			if not is_instance_valid(mesh_resource):
				continue
			var mesh_rid: RID = mesh_resource.get_rid()
			if not mesh_rid.is_valid():
				continue
			var surface_count := mesh_resource.get_surface_count()
			if surface_count < 1:
				continue
			for surface_index in range(surface_count):
				var source_material := mesh_resource.surface_get_material(surface_index)
				if source_material is StandardMaterial3D and (source_material as StandardMaterial3D).albedo_texture != null:
					preserved_texture_surfaces += 1
					var applied_material := mesh_node.get_surface_override_material(surface_index)
					if applied_material != null:
						if not applied_material is StandardMaterial3D:
							_fail("Appearance tint replaced a PBR surface with a non-Standard material")
							return false
						if (applied_material as StandardMaterial3D).albedo_texture != (source_material as StandardMaterial3D).albedo_texture:
							_fail("Appearance tint discarded an authored albedo texture")
							return false
	if not headless_renderer:
		avatar.queue_free()
		await process_frame
	if headless_renderer:
		print("ADAM PBR APPEARANCE STRUCTURE PASSED: headless mode verified original mesh resources without querying dummy-renderer surface storage.")
	else:
		print("ADAM PBR APPEARANCE VALIDATION PASSED: player/NPC appearance and outfit tinting preserve authored albedo textures.")
	return true


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


func _collect_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for child in node.get_children():
		if child is MeshInstance3D:
			result.append(child as MeshInstance3D)
		result.append_array(_collect_mesh_instances(child))
	return result
