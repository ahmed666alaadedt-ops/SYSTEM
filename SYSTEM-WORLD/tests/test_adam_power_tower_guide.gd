extends Node

const MAIN_SCENE := preload("res://MainScene.tscn")


func _ready() -> void:
	call_deferred("_run_adam_acceptance")


func _run_adam_acceptance() -> void:
	var main_scene := MAIN_SCENE.instantiate()
	get_tree().root.add_child(main_scene)
	for _frame in range(24):
		await get_tree().process_frame

	var adam_ui := main_scene.get_node_or_null("AdamPowerTowerUI")
	if adam_ui == null:
		_fail("Adam Power Tower guide UI is missing from MainScene.")
		return
	if not adam_ui.has_method("open_guide") or not adam_ui.has_method("close_guide"):
		_fail("Adam guide open/close API is incomplete.")
		return

	var adam_button := adam_ui.find_child("AdamOpenButton", true, false) as Button
	var adam_panel := adam_ui.get("guide_panel") as Control
	if adam_button == null or adam_panel == null:
		_fail("Adam open button or guide panel is missing.")
		return

	adam_ui.call("_apply_responsive_panel_layout", 480.0, 320.0)
	if absf(adam_panel.anchor_left - 0.03) > 0.001 or absf(adam_panel.anchor_right - 0.97) > 0.001:
		_fail("Adam guide panel did not expand to a phone-friendly width.")
		return
	if absf(adam_panel.anchor_top - 0.02) > 0.001 or absf(adam_panel.anchor_bottom - 0.98) > 0.001:
		_fail("Adam guide panel did not adapt to a short landscape phone viewport.")
		return
	if float((adam_ui.get("body_text") as RichTextLabel).custom_minimum_size.y) > 55.0:
		_fail("Adam guide body retained an oversized minimum height on a short phone viewport.")
		return
	adam_ui.call("_apply_responsive_panel_layout", 480.0, 800.0)
	adam_ui.call("_apply_responsive_panel_layout", 1200.0, 800.0)
	if absf(adam_panel.anchor_left - 0.02) > 0.001 or absf(adam_panel.anchor_right - 0.52) > 0.001:
		_fail("Adam guide desktop panel layout was not preserved.")
		return

	var preview := adam_ui.get("preview_model") as Node3D
	if preview == null or not preview.has_method("get_character_status"):
		_fail("Adam's live 3D character preview was not created.")
		return
	var character_status: Dictionary = preview.call("get_character_status")
	if str(character_status.get("model_source", "")) != "glb":
		_fail("Adam preview did not load the rigged male GLB model.")
		return
	if not bool(character_status.get("requires_dedicated_model", false)) or not bool(character_status.get("dedicated_model_loaded", false)):
		_fail("Adam preview is not locked to his own dedicated cinematic GLB.")
		return
	if not str(character_status.get("model_path", "")).ends_with("SYSTEM_Adam_Cinematic.glb"):
		_fail("Adam preview did not use the male character asset.")
		return
	if int(character_status.get("skeleton_count", 0)) < 1:
		_fail("Adam's GLB character has no skeleton.")
		return
	if not bool(character_status.get("facial_animation_ready", false)):
		_fail("Adam's facial expression and speech blend shapes are incomplete.")
		return
	if not bool(character_status.get("facial_controls_complete", false)):
		_fail("Adam's six facial control bones are incomplete.")
		return
	if int(character_status.get("blend_shape_count", 0)) < 20 or int(character_status.get("speech_blend_shape_count", 0)) < 14:
		_fail("Adam's facial morph or speech viseme count is too low.")
		return
	if not bool(character_status.get("has_animation_player", false)) or character_status.get("animation_clips", []).is_empty():
		_fail("Adam's cinematic character has no imported animation clips.")
		return
	preview.call("set_viseme_weights", {"aa": 0.45, "O": 0.3})
	if absf(_find_blend_shape_weight(preview, "viseme_aa") - 0.45) > 0.03:
		_fail("Adam's speech viseme driver did not apply the requested blend weight.")
		return
	preview.call("set_facial_expression", "happy")
	if _find_blend_shape_weight(preview, "mouthSmile") < 0.5:
		_fail("Adam's happy facial expression did not drive the mouth blend shape.")
		return
	if absf(_find_blend_shape_weight(preview, "viseme_aa") - 0.45) > 0.03 or absf(_find_blend_shape_weight(preview, "viseme_O") - 0.3) > 0.03:
		_fail("Adam facial expression unexpectedly cleared active speech visemes.")
		return
	# A blink must be temporary and restore the active expression afterwards.
	preview.set("_blink_timer", 0.0)
	preview.call("_process", 0.016)
	if _find_blend_shape_weight(preview, "eyeBlinkLeft") < 0.5 or _find_blend_shape_weight(preview, "eyeBlinkRight") < 0.5:
		_fail("Adam idle blink did not close both eyes during the expression test.")
		return
	preview.call("_process", 0.13)
	if _find_blend_shape_weight(preview, "mouthSmile") < 0.5 or _find_blend_shape_weight(preview, "eyeBlinkLeft") > 0.03 or _find_blend_shape_weight(preview, "eyeBlinkRight") > 0.03:
		_fail("Adam blink did not restore his active happy expression and reopen both eyes.")
		return
	if absf(_find_blend_shape_weight(preview, "viseme_aa") - 0.45) > 0.03 or absf(_find_blend_shape_weight(preview, "viseme_O") - 0.3) > 0.03:
		_fail("Adam idle blink or expression restoration cleared active speech visemes.")
		return
	if not bool(character_status.get("idle_blink_enabled", false)):
		_fail("Adam idle facial animation is not enabled.")
		return
	if not bool(character_status.get("uses_cinematic_assistant_asset", false)):
		_fail("Adam's dedicated cinematic GLB was not selected.")
		return
	if not bool(character_status.get("animation_playing", false)) or not str(character_status.get("current_animation", "")).to_lower().contains("idle"):
		_fail("Adam's cinematic idle body animation is not actively playing.")
		return
	if int(character_status.get("job_accessory_mesh_count", 0)) < 3:
		_fail("Adam's Power Tower leader insignia and uniform details are missing.")
		return

	var tower_manager := main_scene.get_node_or_null("PowerTowerManager")
	if tower_manager == null or not tower_manager.has_method("get_tower_status"):
		_fail("Adam guide is not connected to the existing Power Tower manager.")
		return
	var floor_one: Dictionary = tower_manager.call("get_floor_data", 1)
	var final_floor: Dictionary = tower_manager.call("get_floor_data", 200)
	if str(floor_one.get("rank", "")) != "F" or str(final_floor.get("rank", "")) != "SSS":
		_fail("Power Tower rank ladder does not span F through SSS.")
		return
	var career_status: Dictionary = tower_manager.call("get_duel_career_status")
	if str(career_status.get("rank", "")) != "F":
		_fail("New Power Tower career did not start at rank F.")
		return

	adam_ui.call("open_guide", "welcome")
	await get_tree().process_frame
	if not adam_panel.visible:
		_fail("Adam welcome guide did not open.")
		return
	preview.set("_blink_timer", 0.0)
	preview.call("_process", 0.016)
	if _find_blend_shape_weight(preview, "eyeBlinkLeft") < 0.5:
		_fail("Adam cinematic GLB did not execute its idle blink morph.")
		return
	if _find_blend_shape_weight(preview, "eyeBlinkRight") < 0.5:
		_fail("Adam cinematic GLB did not blink the right eye with the left eye.")
		return
	preview.call("set_viseme_weights", {"aa": 0.45, "O": 0.3})
	if absf(_find_blend_shape_weight(preview, "viseme_aa") - 0.45) > 0.03:
		_fail("Adam speech viseme driver did not apply the requested blend weight.")
		return
	preview.call("set_facial_expression", "happy")
	if _find_blend_shape_weight(preview, "mouthSmile") < 0.5:
		_fail("Adam happy facial expression did not drive the mouth blend shape.")
		return
	preview.call("set_facial_expression", "serious")
	if _find_blend_shape_weight(preview, "mouthSmile") > 0.03:
		_fail("Adam serious expression did not clear the previous smile blend shape.")
		return
	adam_ui.call("open_guide", "floors")
	if str(adam_ui.get("section_title").text) != "رحلة البرج — 200 طابق":
		_fail("Adam floor information section did not load.")
		return
	var floors_tab := adam_ui.find_child("AdamTab_floors", true, false) as Button
	if floors_tab == null:
		_fail("Adam floors tab button is missing.")
		return
	floors_tab.emit_signal("pressed")
	if str(adam_ui.get("section_title").text) != "رحلة البرج — 200 طابق":
		_fail("Adam floors tab button did not open the floor section.")
		return
	if not str(adam_ui.get("body_text").text).contains("1 ضد 1"):
		_fail("Adam floor information omitted the official one-versus-one rule.")
		return
	adam_ui.call("open_guide", "ranks")
	if not str(adam_ui.get("body_text").text).contains("الانتصارات") or not str(adam_ui.get("body_text").text).contains("SSS"):
		_fail("Adam rank ladder F-to-SSS and duel record section did not load.")
		return

	var before_status: Dictionary = tower_manager.call("get_tower_status")
	adam_ui.call("open_guide", "rewards")
	if not str(adam_ui.get("body_text").text).contains("معاينة للمكافآت"):
		_fail("Adam rewards panel does not clearly identify rewards as informational preview.")
		return
	var after_status: Dictionary = tower_manager.call("get_tower_status")
	if int(before_status.get("total_credits_earned", 0)) != int(after_status.get("total_credits_earned", 0)):
		_fail("Opening Adam's guide changed the player's tower credits.")
		return

	var miyar_ui := main_scene.get_node_or_null("MiyarGuideUI")
	if miyar_ui == null or not miyar_ui.has_method("open_guide"):
		_fail("Existing Miyar guide UI is missing.")
		return
	var miyar_button := miyar_ui.find_child("MiyarOpenButton", true, false) as Button
	if miyar_button == null:
		_fail("Mayar's on-screen guide button is missing.")
		return
	var miyar_panel := miyar_ui.get("guide_panel") as Control
	adam_button.emit_signal("pressed")
	await get_tree().process_frame
	if not adam_panel.visible:
		_fail("Adam's actual on-screen button did not open his guide.")
		return
	miyar_button.emit_signal("pressed")
	await get_tree().process_frame
	if miyar_panel == null or not miyar_panel.visible or adam_panel.visible:
		_fail("Mayar's actual button did not switch panels exclusively.")
		return
	adam_button.emit_signal("pressed")
	await get_tree().process_frame
	if not adam_panel.visible or miyar_panel.visible:
		_fail("Adam's actual button did not switch panels exclusively.")
		return

	var adam_close := adam_ui.find_child("AdamHeaderCloseButton", true, false) as Button
	if adam_close == null:
		_fail("Adam header close button is missing.")
		return
	adam_close.emit_signal("pressed")
	if adam_panel.visible:
		_fail("Adam header close button did not close his guide.")
		return

	print("SYSTEM ADAM ACCEPTANCE: PASS — male GLB preview, facial rig, tower status, floors, ranks, reward preview and exclusive guide panels.")
	get_tree().quit(0)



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
	push_error("SYSTEM ADAM ACCEPTANCE: FAIL — " + reason)
	get_tree().quit(1)
