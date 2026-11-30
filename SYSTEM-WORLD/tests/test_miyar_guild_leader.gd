extends Node

const MAIN_SCENE := preload("res://MainScene.tscn")
const NPC_FALLBACK_VISUAL := preload("res://scripts/npc_humanoid_visual.gd")
const NPC_CHARACTER_MODEL := preload("res://scripts/npc_character_model.gd")


func _ready() -> void:
	call_deferred("_run_miyar_acceptance")


func _run_miyar_acceptance() -> void:
	# Verify the shared fallback NPC model still carries individualized visual
	# details and a working skeletal walk cycle when no cinematic GLB is present.
	var fallback_npc := NPC_FALLBACK_VISUAL.new()
	add_child(fallback_npc)
	fallback_npc.call("configure", {
		"name": "Fallback Visual Acceptance",
		"gender": "female",
		"age": 34,
		"body_type": "heavy",
		"skin_tone": "dark",
		"eye_color": "green",
		"face_shape": "wide",
		"hair_color": "brown",
		"hair_style": "long",
		"occupation": "doctor"
	}, 3)
	var fallback_status: Dictionary = fallback_npc.call("get_skeleton_status")
	if not bool(fallback_status.get("has_skeleton", false)) or int(fallback_status.get("bone_count", 0)) < 20:
		_fail("Generic NPC fallback did not build its complete hierarchical humanoid rig.")
		return
	if fallback_npc.find_child("LeftIris", true, false) == null or fallback_npc.find_child("RightIris", true, false) == null:
		_fail("Generic NPC fallback is missing separate iris details for both eyes.")
		return
	if fallback_npc.get("hair_nodes").size() < 3:
		_fail("Generic NPC fallback did not generate the selected long hairstyle.")
		return
	var fallback_body: Node3D = fallback_npc.get("body_root")
	if fallback_body == null or fallback_body.scale.x <= 1.0:
		_fail("Generic NPC fallback did not apply the requested body type and proportions.")
		return
	var left_iris := fallback_npc.find_child("LeftIris", true, false) as MeshInstance3D
	var face_mesh := fallback_npc.find_child("Face", true, false) as MeshInstance3D
	if left_iris == null or face_mesh == null:
		_fail("Generic NPC fallback face details could not be resolved.")
		return
	var iris_material := left_iris.material_override as StandardMaterial3D
	var face_material := face_mesh.material_override as StandardMaterial3D
	if iris_material == null or iris_material.albedo_color.g < 0.4:
		_fail("Generic NPC fallback did not apply the selected green eye color.")
		return
	if face_material == null or face_material.albedo_color.r > 0.5 or face_mesh.scale.x < 0.42:
		_fail("Generic NPC fallback did not apply the selected skin tone and wide face shape.")
		return
	var fallback_mouth := fallback_npc.find_child("Mouth", true, false) as MeshInstance3D
	if fallback_mouth == null:
		_fail("Generic NPC fallback is missing its facial expression control mesh.")
		return
	var neutral_mouth_scale := fallback_mouth.scale
	fallback_npc.call("set_facial_expression", "happy")
	if fallback_mouth.scale.y <= neutral_mouth_scale.y:
		_fail("Generic NPC fallback happy expression did not animate the mouth.")
		return
	fallback_npc.call("set_facial_expression", "serious")
	if fallback_mouth.scale.y >= neutral_mouth_scale.y:
		_fail("Generic NPC fallback serious expression did not change the mouth pose.")
		return
	var serious_mouth_scale := fallback_mouth.scale
	fallback_npc.call("set_viseme_weights", {"aa": 0.7})
	if fallback_mouth.scale.y <= serious_mouth_scale.y:
		_fail("Generic NPC fallback did not animate mouth movement from speech visemes.")
		return
	fallback_npc.call("clear_visemes")
	if not is_equal_approx(fallback_mouth.scale.y, serious_mouth_scale.y):
		_fail("Generic NPC fallback did not restore the active serious expression after speech silence.")
		return
	var iris_before_gaze := left_iris.position
	fallback_npc.call("set_eye_direction", Vector2(1.0, -1.0))
	# Gaze is intentionally smoothed; advance one runtime frame before asserting.
	fallback_npc.call("_process", 0.2)
	if left_iris.position.is_equal_approx(iris_before_gaze):
		_fail("Generic NPC fallback gaze controller did not move the iris meshes.")
		return
	var left_eye_white := fallback_npc.find_child("LeftEyeWhite", true, false) as MeshInstance3D
	var right_eye_white := fallback_npc.find_child("RightEyeWhite", true, false) as MeshInstance3D
	if left_eye_white == null or right_eye_white == null:
		_fail("Generic NPC fallback is missing bilateral eye surfaces for blinking.")
		return
	var left_eye_open_scale := left_eye_white.scale.y
	var right_eye_open_scale := right_eye_white.scale.y
	fallback_npc.set("blink_timer", 0.0)
	fallback_npc.call("_process", 0.016)
	if left_eye_white.scale.y >= left_eye_open_scale * 0.2 or right_eye_white.scale.y >= right_eye_open_scale * 0.2:
		_fail("Generic NPC fallback did not close both eyes during its idle blink.")
		return
	fallback_npc.call("_process", 0.13)
	if not is_equal_approx(left_eye_white.scale.y, left_eye_open_scale) or not is_equal_approx(right_eye_white.scale.y, right_eye_open_scale):
		_fail("Generic NPC fallback did not reopen both eyes after blinking.")
		return
	fallback_npc.call("set_activity", "walk")
	fallback_npc.call("_process", 0.2)
	if fallback_body.position.y <= 0.001:
		_fail("Generic NPC fallback walk cycle did not add natural body motion.")
		return
	var fallback_skeleton: Skeleton3D = fallback_npc.get("skeleton")
	var left_thigh := fallback_skeleton.find_bone("left_thigh")
	if left_thigh < 0 or fallback_skeleton.get_bone_pose_rotation(left_thigh).is_equal_approx(Quaternion.IDENTITY):
		_fail("Generic NPC fallback walk activity did not animate its leg rig.")
		return
	fallback_npc.call("set_activity", "evade")
	fallback_npc.call("_process", 0.2)
	if fallback_skeleton.get_bone_pose_rotation(left_thigh).is_equal_approx(Quaternion.IDENTITY):
		_fail("Generic NPC fallback evade activity did not animate retreat locomotion.")
		return
	fallback_npc.call("set_activity", "defend")
	fallback_npc.call("_process", 0.016)
	var left_upper_arm := fallback_skeleton.find_bone("left_upper_arm")
	if left_upper_arm < 0 or fallback_skeleton.get_bone_pose_rotation(left_upper_arm).is_equal_approx(Quaternion.IDENTITY):
		_fail("Generic NPC fallback defensive activity did not raise its guard pose.")
		return
	fallback_npc.queue_free()

	# Verify the shared character wrapper forwards face, speech and gaze controls
	# to its fallback visual and reports that fallback capability accurately.
	var wrapper := NPC_CHARACTER_MODEL.new()
	add_child(wrapper)
	var wrapper_profile := {
		"name": "NPC Wrapper Acceptance",
		"gender": "male",
		"age": 42,
		"body_type": "average",
		"skin_tone": "olive",
		"eye_color": "brown",
		"face_shape": "balanced",
		"hair_color": "black",
		"hair_style": "short",
		"enable_idle_blink": true,
		"occupation": "teacher"
	}
	wrapper.set("appearance_profile", wrapper_profile)
	wrapper.set("idle_blink_enabled", true)
	wrapper.call("_build_fallback", wrapper_profile, 2)
	wrapper.call("set_facial_expression", "happy")
	wrapper.call("set_viseme_weights", {"aa": 0.6})
	wrapper.call("set_eye_direction", Vector2(0.3, -0.2))
	var wrapper_status: Dictionary = wrapper.call("get_character_status")
	if str(wrapper_status.get("model_source", "")) != "procedural_fallback" or not bool(wrapper_status.get("has_visual_rig", false)):
		_fail("Shared NPC character wrapper did not expose its fallback visual rig.")
		return
	if not bool(wrapper_status.get("fallback_facial_animation_ready", false)) or not bool(wrapper_status.get("fallback_speech_animation_ready", false)) or not bool(wrapper_status.get("facial_animation_ready", false)):
		_fail("Shared NPC character wrapper did not report its fallback face and speech controls as ready.")
		return
	wrapper.call("clear_visemes")
	wrapper.queue_free()

	# A named assistant must never silently become a generic NPC when its
	# dedicated source asset is absent.
	var strict_assistant := NPC_CHARACTER_MODEL.new()
	add_child(strict_assistant)
	strict_assistant.call("configure", {
		"name": "Missing Dedicated Assistant Acceptance",
		"gender": "female",
		"job": "hunter_guild_leader",
		"require_dedicated_model": true,
		"model_path": "res://assets/characters/assistants/desktop/MISSING_Miyar.glb"
	})
	var strict_status: Dictionary = strict_assistant.call("get_character_status")
	if str(strict_status.get("model_source", "")) != "missing_required_asset" or is_instance_valid(strict_assistant.get("fallback_model")):
		_fail("Named assistant silently fell back to a generic NPC when its dedicated GLB was missing.")
		return
	strict_assistant.queue_free()

	var elder_visual := NPC_FALLBACK_VISUAL.new()
	add_child(elder_visual)
	elder_visual.call("configure", {
		"name": "Elder Visual Acceptance",
		"gender": "male",
		"age": 72,
		"age_group": "elder",
		"body_type": "average",
		"skin_tone": "tan",
		"eye_color": "hazel",
		"face_shape": "long",
		"hair_color": "gray",
		"hair_style": "short",
		"occupation": "unemployed"
	}, 4)
	var elder_status: Dictionary = elder_visual.call("get_skeleton_status")
	var elder_body: Node3D = elder_visual.get("body_root")
	if int(elder_status.get("age_detail_mesh_count", 0)) < 5:
		_fail("Elder NPC fallback did not generate age-appropriate facial details.")
		return
	if elder_body == null or elder_body.scale.y >= 1.0:
		_fail("Elder NPC fallback did not apply age-appropriate stature.")
		return
	elder_visual.queue_free()

	var main_scene := MAIN_SCENE.instantiate()
	get_tree().root.add_child(main_scene)

	# Allow world managers and the Baghdad tower operations manager to initialize.
	for _frame in range(18):
		await get_tree().process_frame

	var miyar := main_scene.find_child("MiyarGuildLeader", true, false) as Node3D
	if miyar == null:
		_fail("MiyarGuildLeader was not spawned in the runtime scene.")
		return

	if miyar.get_parent() == null or miyar.get_parent().name != "PublicLobby_Blockout":
		_fail("Mayar is not located inside the Hunter Association public lobby.")
		return

	if not miyar.is_in_group("system_interactable"):
		_fail("Mayar is missing the system_interactable group.")
		return
	if not bool(miyar.get_meta("system_miyar_guild_leader", false)):
		_fail("Mayar leader identity metadata was not registered.")
		return
	var miyar_model := miyar.get_node_or_null("MiyarCharacterModel")
	if miyar_model == null or not miyar_model.has_method("get_character_status"):
		_fail("Mayar's live 3D character model is missing.")
		return
	var miyar_character_status: Dictionary = miyar_model.call("get_character_status")
	if str(miyar_character_status.get("model_source", "")) != "glb":
		_fail("Mayar did not load the rigged female GLB model.")
		return
	if not bool(miyar_character_status.get("requires_dedicated_model", false)) or not bool(miyar_character_status.get("dedicated_model_loaded", false)):
		_fail("Mayar is not locked to her own dedicated cinematic GLB.")
		return
	if not str(miyar_character_status.get("model_path", "")).ends_with("SYSTEM_Miyar_Cinematic.glb"):
		_fail("Mayar did not load her dedicated cinematic GLB model.")
		return
	if not bool(miyar_character_status.get("facial_animation_ready", false)):
		_fail("Mayar's facial expression and speech blend shapes are incomplete.")
		return
	# Cinematic Ara3D faces are driven by facial blend shapes (including bilateral
	# blink and jaw morphs), so six named facial bones are not mandatory when the
	# complete morph + viseme set is present.
	var morph_face_ready := int(miyar_character_status.get("blend_shape_count", 0)) >= 20 and int(miyar_character_status.get("speech_blend_shape_count", 0)) >= 14
	if not bool(miyar_character_status.get("facial_controls_complete", false)) and not morph_face_ready:
		_fail("Mayar has neither the complete six-bone face rig nor the required cinematic facial morph and speech controls.")
		return
	if int(miyar_character_status.get("blend_shape_count", 0)) < 20 or int(miyar_character_status.get("speech_blend_shape_count", 0)) < 14:
		_fail("Mayar's facial morph or speech viseme count is too low.")
		return
	if not bool(miyar_character_status.get("idle_blink_enabled", false)):
		_fail("Mayar idle facial animation is not enabled.")
		return
	if not bool(miyar_character_status.get("uses_cinematic_assistant_asset", false)):
		_fail("Mayar's dedicated cinematic GLB was not selected.")
		return
	if not bool(miyar_character_status.get("animation_playing", false)) or not str(miyar_character_status.get("current_animation", "")).to_lower().contains("idle"):
		_fail("Mayar's cinematic idle body animation is not actively playing.")
		return
	if int(miyar_character_status.get("job_accessory_mesh_count", 0)) < 3:
		_fail("Mayar's Hunter Association leader insignia is missing.")
		return
	if str(miyar.get_meta("system_interaction_prompt", "")).is_empty():
		_fail("Mayar interaction prompt is missing.")
		return

	var interaction_area := miyar.get_node_or_null("MiyarInteractionArea") as Area3D
	if interaction_area == null:
		_fail("Mayar interaction Area3D is missing.")
		return
	var interaction_shape := interaction_area.get_node_or_null("MiyarInteractionShape") as CollisionShape3D
	if interaction_shape == null or interaction_shape.shape == null:
		_fail("Mayar interaction collision shape is missing.")
		return

	var guide_ui := main_scene.get_node_or_null("MiyarGuideUI")
	if guide_ui == null or not guide_ui.has_method("open_guide"):
		_fail("Miyar guide UI is not connected to MainScene.")
		return

	main_scene.call("_on_interaction_performed", miyar, "")
	await get_tree().process_frame
	var guide_panel: Variant = guide_ui.get("guide_panel")
	if not guide_panel is Control or not (guide_panel as Control).visible:
		_fail("Interacting with Mayar did not open the existing guide panel.")
		return

	guide_ui.call("_apply_responsive_panel_layout", 480.0, 320.0)
	if absf((guide_panel as Control).anchor_left - 0.03) > 0.001 or absf((guide_panel as Control).anchor_right - 0.97) > 0.001:
		_fail("Mayar guide panel did not expand to a phone-friendly width.")
		return
	if absf((guide_panel as Control).anchor_top - 0.02) > 0.001 or absf((guide_panel as Control).anchor_bottom - 0.98) > 0.001:
		_fail("Mayar guide panel did not adapt to a short landscape phone viewport.")
		return
	if float((guide_ui.get("body_text") as RichTextLabel).custom_minimum_size.y) > 55.0:
		_fail("Mayar guide body retained an oversized minimum height on a short phone viewport.")
		return
	guide_ui.call("_apply_responsive_panel_layout", 480.0, 800.0)
	guide_ui.call("_apply_responsive_panel_layout", 1200.0, 800.0)
	if absf((guide_panel as Control).anchor_left - 0.48) > 0.001 or absf((guide_panel as Control).anchor_right - 0.98) > 0.001:
		_fail("Mayar guide desktop panel layout was not preserved.")
		return

	var miyar_preview: Node3D = guide_ui.get("miyar_preview_model") as Node3D
	if miyar_preview == null:
		_fail("Mayar 3D guide preview is missing.")
		return
	miyar_preview.set("_blink_timer", 0.0)
	miyar_preview.call("_process", 0.016)
	if _find_blend_shape_weight(miyar_preview, "eyeBlinkLeft") < 0.5:
		_fail("Mayar cinematic GLB did not execute its idle blink morph.")
		return
	if _find_blend_shape_weight(miyar_preview, "eyeBlinkRight") < 0.5:
		_fail("Mayar cinematic GLB did not blink the right eye with the left eye.")
		return
	miyar_preview.call("set_viseme_weights", {"aa": 0.45, "O": 0.3})
	if absf(_find_blend_shape_weight(miyar_preview, "viseme_aa") - 0.45) > 0.03:
		_fail("Mayar speech viseme driver did not apply the requested blend weight.")
		return
	miyar_preview.call("set_facial_expression", "happy")
	if _find_blend_shape_weight(miyar_preview, "mouthSmile") < 0.5:
		_fail("Mayar happy facial expression did not drive the mouth blend shape.")
		return
	if absf(_find_blend_shape_weight(miyar_preview, "viseme_aa") - 0.45) > 0.03 or absf(_find_blend_shape_weight(miyar_preview, "viseme_O") - 0.3) > 0.03:
		_fail("Mayar facial expression unexpectedly cleared active speech visemes.")
		return
	# Finish the previous blink before starting a second deterministic blink.
	# Otherwise _blink_remaining is still active and the next _process call
	# correctly advances the existing blink instead of starting a new one.
	miyar_preview.call("_process", 0.13)
	# A blink must be temporary and restore the active expression afterwards.
	miyar_preview.set("_blink_timer", 0.0)
	miyar_preview.call("_process", 0.016)
	if _find_blend_shape_weight(miyar_preview, "eyeBlinkLeft") < 0.5 or _find_blend_shape_weight(miyar_preview, "eyeBlinkRight") < 0.5:
		_fail("Mayar idle blink did not close both eyes during the expression test.")
		return
	miyar_preview.call("_process", 0.13)
	if _find_blend_shape_weight(miyar_preview, "mouthSmile") < 0.5 or _find_blend_shape_weight(miyar_preview, "eyeBlinkLeft") > 0.03 or _find_blend_shape_weight(miyar_preview, "eyeBlinkRight") > 0.03:
		_fail("Mayar blink did not restore her active happy expression and reopen both eyes.")
		return
	if absf(_find_blend_shape_weight(miyar_preview, "viseme_aa") - 0.45) > 0.03 or absf(_find_blend_shape_weight(miyar_preview, "viseme_O") - 0.3) > 0.03:
		_fail("Mayar idle blink or expression restoration cleared active speech visemes.")
		return

	# Exercise the real on-screen button, not only the guide API.
	var miyar_open_button := guide_ui.find_child("MiyarOpenButton", true, false) as Button
	if miyar_open_button == null:
		_fail("Mayar on-screen guide button is missing.")
		return
	miyar_open_button.emit_signal("pressed")
	await get_tree().process_frame
	if bool((guide_panel as Control).visible):
		_fail("Mayar on-screen button did not close her guide panel.")
		return
	miyar_open_button.emit_signal("pressed")
	await get_tree().process_frame
	if not bool((guide_panel as Control).visible):
		_fail("Mayar on-screen button did not reopen her guide panel.")
		return

	var adam_ui := main_scene.get_node_or_null("AdamPowerTowerUI")
	if adam_ui == null or not adam_ui.has_method("close_guide"):
		_fail("Adam's independent guide UI is missing.")
		return
	adam_ui.call("open_guide", "welcome")
	if not bool(adam_ui.get("guide_panel").visible):
		_fail("Adam's guide did not open before testing exclusive panel switching.")
		return
	guide_ui.call("open_guide", "exam")
	if not (guide_panel as Control).visible or bool(adam_ui.get("guide_panel").visible):
		_fail("Opening Mayar's guide did not close Adam's panel exclusively.")
		return
	var exam_tab := guide_ui.find_child("MiyarTab_exam", true, false) as Button
	if exam_tab == null:
		_fail("Mayar exam tab button is missing.")
		return
	exam_tab.emit_signal("pressed")
	if str(guide_ui.get("section_title").text) != "اختبار الصيادين":
		_fail("Mayar exam tab button did not open the exam section.")
		return
	if str(guide_ui.get("section_title").text) != "اختبار الصيادين" or not str(guide_ui.get("body_text").text).contains("رقم متسابق ثابت"):
		_fail("Mayar's Hunter Exam section omitted the stable competitor serial guidance.")
		return
	guide_ui.call("open_guide", "rewards")
	if not bool(guide_ui.get("rewards_list").visible) or bool(guide_ui.get("body_text").visible):
		_fail("Mayar's rewards section did not switch to the existing guild mission list.")
		return
	var guild_button: Button
	for candidate in guide_ui.find_children("*", "Button", true, false):
		if (candidate as Button).text == "فتح لوحة النقابة":
			guild_button = candidate as Button
			break
	if guild_button == null:
		_fail("Mayar guide is missing its existing guild menu button.")
		return
	var guild_menu := main_scene.get_node_or_null("HunterGuildMenu")
	if guild_menu == null or not guild_menu.has_method("get"):
		_fail("Existing Hunter Guild menu is unavailable to Mayar's guide.")
		return
	var guild_panel: Variant = guild_menu.get("guild_panel")
	if not guild_panel is Control:
		_fail("Existing Hunter Guild panel is missing.")
		return
	guild_button.emit_signal("pressed")
	await get_tree().process_frame
	if bool((guide_panel as Control).visible) or not (guild_panel as Control).visible:
		_fail("Mayar's guild button did not open the existing Hunter Guild panel.")
		return

	guide_ui.call("open_guide", "welcome")
	var miyar_close := guide_ui.find_child("MiyarHeaderCloseButton", true, false) as Button
	if miyar_close == null:
		_fail("Mayar header close button is missing.")
		return
	miyar_close.emit_signal("pressed")
	if bool((guide_panel as Control).visible):
		_fail("Mayar header close button did not close her guide.")
		return

	if miyar.get_parent() == main_scene.get("player"):
		_fail("Mayar was incorrectly parented to the player.")
		return

	print("SYSTEM MIYAR ACCEPTANCE: PASS — lobby spawn, identity, interaction collider and guide UI callback verified.")
	get_tree().quit(0)


func _fail(reason: String) -> void:
	push_error("SYSTEM MIYAR ACCEPTANCE: FAIL — " + reason)
	get_tree().quit(1)


func _find_blend_shape_weight(root: Node, shape_name: String) -> float:
	if root is MeshInstance3D:
		var mesh_node := root as MeshInstance3D
		var blend_mesh := mesh_node.mesh as ArrayMesh
		if blend_mesh != null:
			for shape_index in range(blend_mesh.get_blend_shape_count()):
				if str(blend_mesh.get_blend_shape_name(shape_index)) == shape_name:
					return mesh_node.get_blend_shape_value(shape_index)
	for child in root.get_children():
		var result := _find_blend_shape_weight(child, shape_name)
		if result >= 0.0:
			return result
	return -1.0
