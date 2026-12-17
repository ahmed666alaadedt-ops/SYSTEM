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

	# Gameplay initialization intentionally waits for streamed city regions.
	# Four frames only proved that the main scene was instantiated, not that the
	# world and its society services had finished mounting. Wait for the actual
	# boot contract, with a bounded timeout so a real startup stall still fails.
	var boot_frames := 0
	while not bool(scene.get("gameplay_initialized")) and boot_frames < 1800:
		await process_frame
		boot_frames += 1
	if not bool(scene.get("gameplay_initialized")):
		_fail("Gameplay initialization did not finish within the 1800-frame runtime validation window")
		return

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

	var pedestrians: Dictionary = population.get("pedestrians")
	if pedestrians.size() < mini(18, residents.size()):
		_fail("Visible civilian actors were not created; found " + str(pedestrians.size()))
		return

	# Read the authoritative player reference from main.gd. A recursive name
	# search can match unrelated scene nodes also named "Player" before the
	# actual playable actor, producing a false missing-visual failure.
	var avatar_script := load("res://scripts/npc_character_model.gd") as Script
	if avatar_script == null:
		_fail("Shared NPC/player avatar loader could not be loaded for body preset checks")
		return

	# Validate the mobile creator exposes exactly three body choices per sex
	# and keeps age independent from body type. Child avatars remain NPC-only.
	var creator_script := load("res://scripts/system_player_character_creator.gd") as Script
	if creator_script == null:
		_fail("Player character creator script could not be loaded")
		return
	var creator := creator_script.new() as CanvasLayer
	if creator == null:
		_fail("Player character creator did not instantiate")
		return
	root.add_child(creator)
	creator.call("setup", scene)
	var creator_selectors: Dictionary = creator.get("selectors")
	var gender_selector := creator_selectors.get("gender") as OptionButton
	var age_selector := creator_selectors.get("age_group") as OptionButton
	var body_selector := creator_selectors.get("body_type") as OptionButton
	if not is_instance_valid(gender_selector) or not is_instance_valid(age_selector) or not is_instance_valid(body_selector):
		_fail("Player creator is missing gender, age-group, or body-type selectors")
		return
	var age_values: Array[String] = []
	for option_index in range(age_selector.item_count):
		age_values.append(str(age_selector.get_item_metadata(option_index)))
	if age_values != ["adult", "elder"]:
		_fail("Player creator must expose adult/elder age choices without making child profiles playable")
		return
	var male_body_values: Array[String] = []
	for option_index in range(body_selector.item_count):
		male_body_values.append(str(body_selector.get_item_metadata(option_index)))
	if male_body_values != ["slim", "muscular", "large"]:
		_fail("Male player creator must expose slim, muscular, and large body presets")
		return
	gender_selector.select(1)
	creator.call("_on_gender_selected", 1)
	var female_body_values: Array[String] = []
	for option_index in range(body_selector.item_count):
		female_body_values.append(str(body_selector.get_item_metadata(option_index)))
	if female_body_values != ["athletic", "average", "curvy"]:
		_fail("Female player creator must expose athletic, medium, and curvy body presets")
		return

	# Verify the creator exposes the full appearance controls and the new
	# local-only reference-photo intake without claiming it reconstructs a face.
	for selector_key in ["hair_style", "hair_color", "skin_tone", "eye_color", "face_shape", "beard_style", "height_type"]:
		if not creator_selectors.has(selector_key):
			_fail("Player creator is missing appearance selector: " + selector_key)
			return
	var reference_dialog := creator.get("reference_dialog") as FileDialog
	if not is_instance_valid(reference_dialog):
		_fail("Player creator is missing its reference-photo file picker")
		return
	var visual_status_label := creator.get("visual_status_label") as Label
	if not is_instance_valid(visual_status_label):
		_fail("Player creator is missing the truthful visual-asset readiness panel")
		return
	creator.call("_refresh_visual_status")
	if not visual_status_label.text.contains("حالة الأصول الفعلية"):
		_fail("Player creator did not report the live character asset readiness")
		return
	var reference_source := "user://system_character_reference_test.png"
	var reference_image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	reference_image.fill(Color(0.35, 0.45, 0.55, 1.0))
	if reference_image.save_png(reference_source) != OK:
		_fail("Could not create the local reference-photo test image")
		return
	creator.call("_on_reference_photo_selected", ProjectSettings.globalize_path(reference_source))
	var stored_reference := str(creator.get("profile").get("reference_image_path", ""))
	if stored_reference.is_empty() or not FileAccess.file_exists(stored_reference):
		_fail("Player creator did not store the selected reference image locally")
		return
	if str(creator.get("profile").get("reference_image_status", "")) != "reference_saved_local_reconstruction_pending":
		_fail("Reference photo must remain explicitly marked as awaiting 3D likeness reconstruction")
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(reference_source))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(stored_reference))
	creator.queue_free()

	var player_actor := scene.get("player") as CharacterBody3D
	if not is_instance_valid(player_actor):
		_fail("Main scene did not expose its initialized playable player actor")
		return
	var player_visual := player_actor.get_node_or_null("PlayerCharacterVisual")
	if not is_instance_valid(player_visual):
		var child_names: PackedStringArray = []
		for player_child in player_actor.get_children():
			child_names.append(str(player_child.name))
		_fail("Playable player avatar visual was not created through the shared character loader; player children: " + ", ".join(child_names))
		return
	if not bool(player_visual.get("is_player_character")):
		_fail("Player avatar was not marked as a playable character")
		return
	var player_model := player_visual.get("imported_model") as Node3D
	var player_rig := _find_skeleton(player_model) if is_instance_valid(player_model) else null
	if player_rig == null or player_rig.get_bone_count() != 163:
		_fail("Playable male avatar did not load Adam's approved 163-bone master base")
		return
	if not _has_visible_skinned_mesh(player_model):
		_fail("Playable male avatar has a 163-bone skeleton but no visible weighted mesh surfaces")
		return
	if not str(player_visual.get("selected_model_path")).ends_with("adam_base_male.glb"):
		_fail("Playable male avatar selected a model other than Adam's master base")
		return
	player_visual.call("set_beard_style", "full")
	var player_appearance_status: Dictionary = player_visual.call("get_character_status")
	if str(player_appearance_status.get("beard_style", "")) != "full":
		_fail("Playable Adam avatar did not preserve the selected beard style")
		return
	# The source Adam GLB currently has no authored beard mesh. Accept only an
	# explicit pending status until a real beard asset is added; never require
	# or generate primitive placeholder facial hair in this structural test.
	if int(player_appearance_status.get("facial_hair_mesh_count", 0)) == 0 and str(player_appearance_status.get("facial_hair_asset_status", "")) != "pending_real_beard_asset":
		_fail("Missing authored beard was not exposed as pending")
		return
	player_visual.call("set_activity", "attack")
	if str(player_visual.get("current_activity")) != "attack":
		_fail("Playable Adam avatar was incorrectly blocked from player combat activity")
		return
	var player_adam_motion: Node = player_visual.get("rig_animation_controller")
	if not is_instance_valid(player_adam_motion):
		_fail("Playable Adam 163-bone rig has no procedural motion controller")
		return
	# Verify guide gestures on an isolated avatar instance. The live player is
	# also driven by world/input managers during this scene test; those systems
	# may legitimately change its activity while the validator is sampling.
	var adam_guide_avatar := avatar_script.new() as Node3D
	if adam_guide_avatar == null:
		_fail("Shared avatar loader could not create an isolated Adam guide test rig")
		return
	root.add_child(adam_guide_avatar)
	adam_guide_avatar.call("configure", {"gender": "male", "name": "Adam", "character_id": "adam", "job": "power_tower_leader", "age": 32, "age_group": "adult", "body_type": "average"}, 0)
	await process_frame
	var adam_outfit_status: Dictionary = adam_guide_avatar.call("get_character_status")
	if str(adam_outfit_status.get("outfit_id", "")) != "adam_commander":
		_fail("Adam guide did not resolve the dedicated Power Tower commander outfit profile")
		return
	if str(adam_outfit_status.get("outfit_asset_status", "")) != "pending_real_clothing_asset":
		_fail("Adam's missing authored commander clothing was not accurately reported as pending")
		return
	var guide_model := adam_guide_avatar.get("imported_model") as Node3D
	var guide_rig := _find_skeleton(guide_model) if is_instance_valid(guide_model) else null
	var adam_motion: Node = adam_guide_avatar.get("rig_animation_controller")
	if guide_rig == null or guide_rig.get_bone_count() != 163 or not is_instance_valid(adam_motion):
		_fail("Isolated Adam guide avatar did not load the approved 163-bone rig and motion controller")
		return
	var adam_face_driver: Node = adam_guide_avatar.get("adam_facial_controller")
	if not is_instance_valid(adam_face_driver) or int(adam_face_driver.call("get_cached_face_bone_count")) != 4:
		_fail("Adam original rig did not receive its weighted head/jaw/eye facial motion driver")
		return
	var guide_face_status: Dictionary = adam_guide_avatar.call("get_character_status")
	if str(guide_face_status.get("eye_color_asset_status", "")) != "pending_real_eye_meshes":
		_fail("Adam's missing authored eye meshes were not reported as pending")
		return
	adam_guide_avatar.call("set_facial_expression", "surprised")
	if String(adam_face_driver.call("get_expression")) != "surprised":
		_fail("Adam facial expression control did not respond")
		return
	var requested_gaze := Vector2(0.35, -0.2)
	adam_guide_avatar.call("set_eye_direction", requested_gaze)
	var observed_gaze: Vector2 = adam_face_driver.call("get_eye_direction")
	if not observed_gaze.is_equal_approx(requested_gaze):
		_fail("Adam eye gaze controller did not preserve the requested direction")
		return
	var guide_arm_index := guide_rig.find_bone("upperarm01.R")
	if guide_arm_index < 0:
		_fail("Adam guide arm bone was not found on the approved rig")
		return
	adam_motion.set_process(false)
	adam_guide_avatar.call("set_activity", "talk")
	if str(adam_motion.get("activity")) != "talk":
		_fail("Adam did not enter the Power Tower guide dialogue state")
		return
	if not bool(adam_face_driver.call("is_talking")):
		_fail("Adam facial driver did not activate jaw speech motion for the guide dialogue state")
		return
	var adam_talk_arm: Quaternion = guide_rig.get_bone_pose_rotation(guide_arm_index)
	adam_guide_avatar.call("set_activity", "present")
	if str(adam_motion.get("activity")) != "present":
		_fail("Adam did not enter the Power Tower presentation state")
		return
	var adam_present_arm: Quaternion = guide_rig.get_bone_pose_rotation(guide_arm_index)
	if absf(adam_talk_arm.dot(adam_present_arm)) > 0.99999:
		_fail("Adam talk and presentation states did not produce distinct arm gestures")
		return
	adam_guide_avatar.call("set_activity", "idle")
	adam_guide_avatar.queue_free()
	var mayar_guide_avatar := avatar_script.new() as Node3D
	if mayar_guide_avatar == null:
		_fail("Shared avatar loader could not create an isolated Mayar guide test rig")
		return
	root.add_child(mayar_guide_avatar)
	mayar_guide_avatar.call("configure", {"gender": "female", "name": "Mayar", "character_id": "mayar", "job": "hunter_guild_leader", "age": 32, "age_group": "adult", "body_type": "athletic"}, 1)
	await process_frame
	var mayar_outfit_status: Dictionary = mayar_guide_avatar.call("get_character_status")
	if str(mayar_outfit_status.get("outfit_id", "")) != "mayar_commander":
		_fail("Mayar guide did not resolve the dedicated Hunter Guild commander outfit profile")
		return
	if str(mayar_outfit_status.get("outfit_asset_status", "")) != "pending_real_clothing_asset":
		_fail("Mayar's missing authored commander clothing was not accurately reported as pending")
		return
	var mayar_guide_model := mayar_guide_avatar.get("imported_model") as Node3D
	var mayar_guide_rig := _find_skeleton(mayar_guide_model) if is_instance_valid(mayar_guide_model) else null
	if mayar_guide_rig == null or mayar_guide_rig.get_bone_count() != 163:
		_fail("Mayar commander outfit profile did not preserve the approved 163-bone female rig")
		return
	mayar_guide_avatar.queue_free()
	if is_instance_valid(player_visual):
		player_visual.call("set_activity", "idle")

	var loaded_163_models := 0
	var legacy_or_wrong_rigs := 0
	var fallback_models := 0
	var female_npc_mayar_rigs := 0
	var male_body_profiles := 0
	var female_body_profiles := 0
	var invalid_body_profiles := 0
	for npc_id in pedestrians.keys():
		var record: Dictionary = pedestrians[npc_id]
		var visual := record.get("visual") as Node
		if not is_instance_valid(visual):
			_fail("Visible NPC has no character visual: " + str(npc_id))
			return
		var appearance: Dictionary = visual.get("appearance_profile")
		var gender_text := str(appearance.get("gender", "")).to_lower()
		var body_profile := str(appearance.get("body_type", "")).to_lower()
		if gender_text in ["female", "woman", "girl", "أنثى", "بنت", "امرأة"]:
			female_body_profiles += 1
			if body_profile not in ["athletic", "average", "curvy"]:
				invalid_body_profiles += 1
		elif gender_text in ["male", "man", "boy", "ذكر", "ولد", "رجل"]:
			male_body_profiles += 1
			if body_profile not in ["slim", "muscular", "large"]:
				invalid_body_profiles += 1
		var imported := visual.get("imported_model") as Node3D
		if is_instance_valid(imported):
			if not _has_visible_skinned_mesh(imported):
				_fail("Visible NPC has no visible weighted mesh surfaces: " + str(npc_id))
				return
			var rig := _find_skeleton(imported)
			if rig == null or rig.get_bone_count() != 163:
				legacy_or_wrong_rigs += 1
			else:
				loaded_163_models += 1
				var selected_path := str(visual.get("selected_model_path"))
				if gender_text in ["female", "woman", "girl", "أنثى", "بنت", "امرأة"]:
					if not selected_path.ends_with("Mayar_163Bone_Godot_Import_Package.zip"):
						_fail("Female NPC did not load Mayar's approved 163-bone source package")
						return
					var idle_driver := visual.get("mayar_idle_controller") as Node
					var facial_driver := visual.get("mayar_facial_controller") as Node
					if not is_instance_valid(idle_driver) or not is_instance_valid(facial_driver):
						_fail("Female NPC did not receive Mayar's shared idle and facial controllers")
						return
					if not bool(idle_driver.get("_initialized")) or not bool(facial_driver.get("_initialized")):
						_fail("Female NPC Mayar motion controllers were attached but never initialized against the rig")
						return
					if idle_driver.get("skeleton") != rig or facial_driver.get("skeleton") != rig:
						_fail("Female NPC Mayar motion controllers are not bound to that character's own 163-bone Skeleton3D")
						return
					if int(idle_driver.call("get_cached_bone_count")) < 20 or int(facial_driver.call("get_cached_face_bone_count")) < 3:
						_fail("Female NPC Mayar motion controllers did not cache usable body and facial bones")
						return
					female_npc_mayar_rigs += 1
				elif not selected_path.ends_with("adam_base_male.glb"):
					_fail("Male NPC loaded a model other than the approved 163-bone Adam base")
					return
		else:
			fallback_models += 1

	if legacy_or_wrong_rigs > 0:
		_fail("Legacy/non-163-bone humanoid GLB reached the NPC population: " + str(legacy_or_wrong_rigs))
		return
	if invalid_body_profiles > 0:
		_fail("NPC gender/body preset mismatch detected: " + str(invalid_body_profiles))
		return
	if loaded_163_models < 1:
		_fail("No visible NPC loaded the verified 163-bone master base")
		return
	if female_npc_mayar_rigs < 1:
		_fail("No visible female NPC loaded Mayar's verified 163-bone master base")
		return

	# Exercise independent body/age presets through the exact shared loader used
	# by player avatars and visible NPCs. These are runtime scale presets only;
	# dedicated sculpted elder/child meshes remain a separate completion gate.
	var preset_scales: Dictionary = {}
	var preset_profiles := [
		{"key": "male_slim", "profile": {"gender": "male", "age": 35, "age_group": "adult", "body_type": "slim", "height_type": "average"}},
		{"key": "male_muscular", "profile": {"gender": "male", "age": 35, "age_group": "adult", "body_type": "muscular", "height_type": "average"}},
		{"key": "male_large", "profile": {"gender": "male", "age": 35, "age_group": "adult", "body_type": "large", "height_type": "average"}},
		{"key": "female_athletic", "profile": {"gender": "female", "age": 35, "age_group": "adult", "body_type": "athletic", "height_type": "average"}},
		{"key": "female_medium", "profile": {"gender": "female", "age": 35, "age_group": "adult", "body_type": "average", "height_type": "average"}},
		{"key": "female_curvy", "profile": {"gender": "female", "age": 35, "age_group": "adult", "body_type": "curvy", "height_type": "average"}},
		{"key": "elder_male", "profile": {"gender": "male", "age": 70, "age_group": "elder", "body_type": "average", "height_type": "average"}},
		{"key": "child_male", "profile": {"gender": "male", "age": 10, "age_group": "child", "body_type": "average", "height_type": "average"}}
	]
	var preset_scale_signatures: Array[String] = []
	for preset in preset_profiles:
		var avatar := avatar_script.new() as Node3D
		if avatar == null:
			_fail("Shared avatar loader did not instantiate for preset " + str(preset["key"]))
			return
		root.add_child(avatar)
		avatar.call("configure", preset["profile"], 0)
		await process_frame
		var imported_avatar := avatar.get("imported_model") as Node3D
		var preset_rig := _find_skeleton(imported_avatar) if is_instance_valid(imported_avatar) else null
		if preset_rig == null or preset_rig.get_bone_count() != 163:
			_fail("Age/body preset did not retain its approved shared 163-bone master rig: " + str(preset["key"]))
			return
		var preset_status: Dictionary = avatar.call("get_character_status")
		if str(preset_status.get("age_group", "")) != str(preset["profile"]["age_group"]):
			_fail("Age group was not preserved by shared avatar loader: " + str(preset["key"]))
			return
		var headless_mesh_backend := DisplayServer.get_name().to_lower() == "headless"
		var expected_age_status := "master_163_bone_base"
		if str(preset["profile"]["age_group"]) == "child":
			expected_age_status = "headless_mesh_derivation_skipped" if headless_mesh_backend else "procedurally_deformed_skinned_mesh_child"
		elif str(preset["profile"]["age_group"]) == "elder":
			expected_age_status = "headless_mesh_derivation_skipped" if headless_mesh_backend else "procedurally_deformed_skinned_mesh_elder"
		if str(preset_status.get("age_variant_status", "")) != expected_age_status:
			_fail("Age-specific mesh status did not accurately identify the active rendering backend: " + str(preset["key"]))
			return
		var age_mesh_count := int(preset_status.get("age_variant_mesh_count", 0))
		if str(preset["profile"]["age_group"]) != "adult":
			if headless_mesh_backend and age_mesh_count != 0:
				_fail("Headless validation unexpectedly attempted real mesh surface deformation: " + str(preset["key"]))
				return
			if not headless_mesh_backend and age_mesh_count < 1:
				_fail("Child/elder profile did not produce a distinct derived skinned mesh: " + str(preset["key"]))
				return
		if str(preset_status.get("body_variant_status", "")) != "master_base_profile_scale_pending_sculpted_mesh":
			_fail("Sculpted body-mesh status was not reported accurately: " + str(preset["key"]))
			return
		if str(preset_status.get("body_type", "")) != str(preset["profile"]["body_type"]):
			_fail("Requested body preset was not preserved: " + str(preset["key"]))
			return
		preset_scales[str(preset["key"])] = imported_avatar.scale
		preset_scale_signatures.append(str(imported_avatar.scale))
		avatar.queue_free()
		await process_frame

	if preset_scales.size() != 8 or preset_scale_signatures.size() != 8:
		_fail("The six body presets and two independent age profiles were not all exercised")
		return
	var unique_body_scales: Array[String] = []
	for preset_key in ["male_slim", "male_muscular", "male_large", "female_athletic", "female_medium", "female_curvy"]:
		var scale_signature := str(preset_scales.get(preset_key, Vector3.ZERO))
		if not unique_body_scales.has(scale_signature):
			unique_body_scales.append(scale_signature)
	if unique_body_scales.size() != 6:
		_fail("The six male/female body presets did not resolve to six distinct runtime proportions")
		return
	print("SYSTEM SIX BODY PRESET VALIDATION PASSED: male slim/muscular/large and female athletic/medium/curvy all retain the shared 163-bone master architecture; sculpted anatomy remains pending.")

	# Female avatars must resolve only to Mayar's approved 163-bone base.
	# Exercise adult, elder and child female profiles independently. If Mayar's
	# original asset is absent, each profile must stay on the safe fallback and
	# explicitly report the pending female master rig; it must never borrow
	# Adam's male rig or load a legacy 45-bone GLB.
	var female_presets := [
		{"key": "adult_female_player", "profile": {"gender": "female", "is_player_character": true, "age": 32, "age_group": "adult", "body_type": "athletic"}},
		{"key": "elder_female", "profile": {"gender": "female", "age": 70, "age_group": "elder", "body_type": "average"}},
		{"key": "child_female", "profile": {"gender": "female", "age": 10, "age_group": "child", "body_type": "average"}}
	]
	var has_mayar_base := FileAccess.file_exists("res://assets/characters/Mayar_163Bone_Godot_Import_Package.zip")
	for female_preset in female_presets:
		var female_avatar := avatar_script.new() as Node3D
		if female_avatar == null:
			_fail("Shared avatar loader did not instantiate for " + str(female_preset["key"]))
			return
		root.add_child(female_avatar)
		female_avatar.call("configure", female_preset["profile"], 1)
		await process_frame
		var female_status: Dictionary = female_avatar.call("get_character_status")
		var female_imported := female_avatar.get("imported_model") as Node3D
		if str(female_status.get("gender", "")) != "female":
			_fail("Female gender was not preserved by shared avatar loader: " + str(female_preset["key"]))
			return
		if str(female_preset["key"]) == "adult_female_player":
			if not bool(female_avatar.get("is_player_character")):
				_fail("Playable Mayar avatar was not marked as the player character")
				return
			if str(female_avatar.name) != "PlayerCharacterVisual":
				_fail("Playable Mayar avatar did not preserve the stable PlayerCharacterVisual node name")
				return
			if not str(female_avatar.get("selected_model_path")).ends_with("Mayar_163Bone_Godot_Import_Package.zip"):
				_fail("Playable Mayar avatar selected a model other than the approved 163-bone source")
				return
		if str(female_status.get("age_group", "")) != str(female_preset["profile"]["age_group"]):
			_fail("Female age group was not preserved: " + str(female_preset["key"]))
			return
		var headless_female_mesh_backend := DisplayServer.get_name().to_lower() == "headless"
		var expected_female_age_status := "master_163_bone_base"
		if str(female_preset["profile"]["age_group"]) == "child":
			expected_female_age_status = "headless_mesh_derivation_skipped" if headless_female_mesh_backend else "procedurally_deformed_skinned_mesh_child"
		elif str(female_preset["profile"]["age_group"]) == "elder":
			expected_female_age_status = "headless_mesh_derivation_skipped" if headless_female_mesh_backend else "procedurally_deformed_skinned_mesh_elder"
		if str(female_status.get("age_variant_status", "")) != expected_female_age_status:
			_fail("Female age-mesh status did not accurately identify the active rendering backend: " + str(female_preset["key"]))
			return
		var female_age_mesh_count := int(female_status.get("age_variant_mesh_count", 0))
		if str(female_preset["profile"]["age_group"]) != "adult":
			if headless_female_mesh_backend and female_age_mesh_count != 0:
				_fail("Headless female validation unexpectedly attempted real mesh surface deformation: " + str(female_preset["key"]))
				return
			if not headless_female_mesh_backend and female_age_mesh_count < 1:
				_fail("Female child/elder profile did not produce a distinct derived skinned mesh: " + str(female_preset["key"]))
				return
		if str(female_status.get("body_variant_status", "")) != "master_base_profile_scale_pending_sculpted_mesh":
			_fail("Female sculpted body-mesh status was not reported accurately: " + str(female_preset["key"]))
			return
		if has_mayar_base:
			if not _has_visible_skinned_mesh(female_imported):
				_fail("Mayar GLB parsed with a 163-bone rig but has no visible weighted mesh surfaces: " + str(female_preset["key"]))
				return
			var female_rig := _find_skeleton(female_imported) if is_instance_valid(female_imported) else null
			if female_rig == null or female_rig.get_bone_count() != 163:
				_fail("Mayar female base exists but did not load as a 163-bone rig: " + str(female_preset["key"]))
				return
			if str(female_status.get("rig_status", "")) != "verified_163_bone":
				_fail("Mayar female base was loaded without verified rig status: " + str(female_preset["key"]))
				return
			if not str(female_status.get("model_path", "")).ends_with("Mayar_163Bone_Godot_Import_Package.zip"):
				_fail("Female avatar did not load the approved Mayar source package: " + str(female_preset["key"]))
				return
			if not is_instance_valid(female_avatar.get("mayar_idle_controller")) or not is_instance_valid(female_avatar.get("mayar_facial_controller")):
				_fail("Mayar motion/facial drivers were not attached to the 163-bone female avatar: " + str(female_preset["key"]))
				return
			if str(female_preset["key"]) == "adult_female_player":
				female_avatar.call("set_activity", "talk")
				var idle_driver: Node = female_avatar.get("mayar_idle_controller")
				if String(idle_driver.call("get_action")) != "talk":
					_fail("Playable Mayar did not enter the talk motion state")
					return
				for _gesture_frame in range(8):
					await process_frame
				var mayar_rig := _find_skeleton(female_avatar.get("imported_model"))
				if mayar_rig == null or mayar_rig.find_bone("upperarm01.R") < 0:
					_fail("Mayar guide gesture bone was not found on the 163-bone skeleton")
					return
				var talk_arm_pose := mayar_rig.get_bone_pose_rotation(mayar_rig.find_bone("upperarm01.R"))
				female_avatar.call("set_activity", "present")
				if String(idle_driver.call("get_action")) != "present":
					_fail("Playable Mayar did not enter the guide presentation motion state")
					return
				for _presentation_frame in range(8):
					await process_frame
				var presentation_arm_pose := mayar_rig.get_bone_pose_rotation(mayar_rig.find_bone("upperarm01.R"))
				if absf(talk_arm_pose.dot(presentation_arm_pose)) > 0.99999:
					_fail("Mayar talk and presentation states did not produce distinct arm gestures")
					return
				var face_driver: Node = female_avatar.get("mayar_facial_controller")
				if int(face_driver.call("get_cached_face_bone_count")) < 3:
					_fail("Playable Mayar facial driver did not cache the required jaw and eye controls")
					return
				face_driver.call("set_expression", &"happy")
				if String(face_driver.call("get_expression")) != "happy":
					_fail("Playable Mayar facial expression control did not respond")
					return
				face_driver.call("set_eye_direction", Vector2(0.35, -0.2))
				female_avatar.call("set_activity", "idle")
				print("SYSTEM PLAYABLE MAYAR VALIDATION PASSED: original 163-bone base, stable player node, talk/present motion and facial/eye controls.")
		else:
			if is_instance_valid(female_imported):
				_fail("Female avatar silently loaded a substitute model while Mayar's approved base is absent: " + str(female_preset["key"]))
				return
			if str(female_status.get("rig_status", "")) != "pending_miyar_163_bone_base":
				_fail("Missing Mayar female base was not clearly reported as pending: " + str(female_preset["key"]))
				return
			if not is_instance_valid(female_avatar.get("fallback_model")):
				_fail("Female safe fallback was not created while Mayar's base is pending: " + str(female_preset["key"]))
				return
		female_avatar.queue_free()
		await process_frame

	var slim_scale: Vector3 = preset_scales["male_slim"]
	var muscular_scale: Vector3 = preset_scales["male_muscular"]
	if not (slim_scale.x < muscular_scale.x):
		_fail("Slim and muscular body presets did not produce distinct proportions")
		return
	print("SYSTEM NPC AGE PROFILE VALIDATION PASSED: child/elder profiles retain 163-bone rigs; headless renderer skips mesh deformation, while real rendering backends perform the procedural variant. Authored age-specific models remain pending.")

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

	var social_status: Dictionary = social.call("get_social_status")
	if not bool(social_status.get("active", false)):
		_fail("NPC social interaction manager is not processing")

	var navigation_status: Dictionary = navigation.call("get_navigation_status")
	if not bool(navigation_status.get("active", false)):
		_fail("NPC city navigation manager is not connected to the city region")

	print("SYSTEM NPC SOCIETY OK: residents=", residents.size(),
		" visible=", pedestrians.size(),
		" verified_163_bone_models=", loaded_163_models,
		" safe_fallback_models=", fallback_models,
		" male_body_profiles=", male_body_profiles,
		" female_body_profiles=", female_body_profiles,
		" rejected_legacy_rigs=", legacy_or_wrong_rigs)
	print("SYSTEM NPC SOCIAL STATUS: ", social_status)
	print("SYSTEM NPC NAVIGATION STATUS: ", navigation_status)
	# Player age is independent from body family. The playable creator offers
	# adult/elder profiles only; preserve elder age instead of silently forcing adult.
	var elder_profile := {"gender": "male", "age_group": "elder", "age": 72, "body_type": "large", "is_player_character": true}
	scene.call("apply_player_appearance", elder_profile, false)
	await process_frame
	var applied_player_profile: Dictionary = scene.get("player_appearance_profile")
	if str(applied_player_profile.get("age_group", "")) != "elder" or int(applied_player_profile.get("age", 0)) != 72:
		_fail("Playable elder profile was silently normalized back to adult or lost its selected age")
		return
	var elder_player_visual := scene.get("player_mesh") as Node3D
	var elder_player_model := elder_player_visual.get("imported_model") as Node3D if is_instance_valid(elder_player_visual) else null
	var elder_player_rig := _find_skeleton(elder_player_model) if is_instance_valid(elder_player_model) else null
	if elder_player_rig == null or elder_player_rig.get_bone_count() != 163:
		_fail("Playable elder profile did not retain Adam's shared 163-bone master rig")
		return
	print("SYSTEM PLAYER AGE PROFILE VALIDATION PASSED: adult/elder selection is retained independently from body type on the shared 163-bone rig.")
	print("SYSTEM PLAYER AVATAR VALIDATION PASSED: playable male uses Adam's 163-bone master rig, supports selected facial hair, and can enter player attack state.")
	print("SYSTEM NPC SOCIETY RUNTIME VALIDATION PASSED")
	quit(0)


func _fail(reason: String) -> void:
	push_error("SYSTEM NPC SOCIETY RUNTIME VALIDATION FAILED: " + reason)
	quit(1)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

func _has_visible_skinned_mesh(root_model: Node) -> bool:
	if not is_instance_valid(root_model):
		return false
	var mesh_nodes := _collect_mesh_instances(root_model)
	var visible_surface_count := 0
	var visible_skinned_mesh_count := 0
	var headless_renderer := DisplayServer.get_name().to_lower() == "headless"
	for mesh_node in mesh_nodes:
		if not is_instance_valid(mesh_node) or not mesh_node.visible:
			continue
		if bool(mesh_node.get_meta("system_empty_mesh_sanitized", false)):
			continue
		var mesh_resource: Mesh = mesh_node.mesh
		if not is_instance_valid(mesh_resource):
			continue
		# The dummy/headless renderer does not own real mesh surface storage.
		# Validate the imported mesh reference and skin binding structurally,
		# without querying RenderingServer-backed surface metadata.
		if headless_renderer:
			if mesh_node.get("skin") is Skin:
				visible_skinned_mesh_count += 1
			continue
		var mesh_rid: RID = mesh_resource.get_rid()
		if not mesh_rid.is_valid():
			continue
		var surface_count := mesh_resource.get_surface_count()
		if surface_count < 1:
			continue
		if mesh_resource.get_aabb().size.length() <= 0.001:
			continue
		visible_surface_count += surface_count
		if mesh_node.get("skin") is Skin:
			visible_skinned_mesh_count += 1
	return visible_skinned_mesh_count > 0 and (headless_renderer or visible_surface_count > 0)


func _collect_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for child in node.get_children():
		if child is MeshInstance3D:
			result.append(child as MeshInstance3D)
		result.append_array(_collect_mesh_instances(child))
	return result
