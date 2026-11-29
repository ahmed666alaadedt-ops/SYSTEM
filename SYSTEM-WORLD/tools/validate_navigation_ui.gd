extends SceneTree

func _initialize() -> void:
	call_deferred("_run_validation")

func _run_validation() -> void:
	var packed_scene := load("res://MainScene.tscn") as PackedScene
	if packed_scene == null:
		_fail("MainScene.tscn could not be loaded.")
		return
	var main := packed_scene.instantiate() as Node3D
	if main == null:
		_fail("MainScene.tscn did not instantiate as Node3D.")
		return
	root.add_child(main)
	for frame_index in range(18):
		await process_frame

	var opening := main.get_node_or_null("SYSTEMOpeningExperience")
	if opening == null or not bool(opening.get("_intro_running")):
		_fail("The opening cinematic did not start.")
		return
	if str(opening.get("_title").text) != "XSX" or not bool(opening.get("_logo").visible):
		_fail("The opening cinematic must begin with the XSX logo.")
		return
	if int(opening.get("_beat_index")) != 0:
		_fail("The opening did not remain on its opening-logo beat at startup.")
		return
	if opening.get("_miyar_viewport") != null or opening.get("_miyar_model") != null or opening.get("_menu") != null:
		_fail("Miyar or the main menu was instantiated during the intro video.")
		return
	if opening.find_child("MiyarGuideCharacter", true, false) != null or opening.find_child("Miyar3DViewport", true, false) != null:
		_fail("Miyar assets are present inside the intro scene.")
		return
	var cinematic_fighters: Array = opening.get("_cinematic_fighters")
	if cinematic_fighters.size() != 2:
		_fail("The intro combat must instantiate two rigged 3D gameplay fighters.")
		return
	for fighter in cinematic_fighters:
		if fighter == null or not is_instance_valid(fighter) or not fighter.has_method("get_character_status"):
			_fail("A cinematic fighter is missing its shared gameplay character model.")
			return
		var fighter_status: Dictionary = fighter.call("get_character_status")
		if str(fighter_status.get("model_source", "")) != "glb":
			_fail("The cinematic fighter did not load the shared rigged GLB source asset.")
			return
		if not bool(fighter.get("is_player_character")):
			_fail("Cinematic combat actors must use the player-capable combat animation permission.")
			return
	var combat_viewport := opening.get("_cinematic_viewport_container") as SubViewportContainer
	if combat_viewport == null:
		_fail("The real-time 3D cinematic combat viewport was not created.")
		return
	opening.call("_apply_beat_visual", "nen", Color(0.75, 0.38, 0.92))
	await process_frame
	if not combat_viewport.visible:
		_fail("The 3D combat viewport did not activate for the Nen combat beat.")
		return
	var world_layers: Dictionary = opening.get("_world_backdrop_layers")
	var world_beats := {
		"world_modern": "modern",
		"world_historical": "historical",
		"world_fantasy": "fantasy",
		"world_greed": "greed_island"
	}
	for beat_kind in world_beats:
		opening.call("_apply_beat_visual", beat_kind, Color(0.82, 0.68, 0.4))
		await process_frame
		var expected_layer := str(world_beats[beat_kind])
		for world_key in world_layers:
			var layer := world_layers[world_key] as Node2D
			if layer.visible != (str(world_key) == expected_layer):
				_fail("World reveal backdrop does not match cinematic beat: " + beat_kind)
				return

	# Simulate the end of the cinematic (also the destination of Skip).
	opening.call("_finish_intro")
	await process_frame
	await process_frame
	if not bool(opening.get("_menu_visible")):
		_fail("The main menu did not appear after the intro finished.")
		return
	if opening.get("_miyar_model") == null or not is_instance_valid(opening.get("_miyar_model")):
		_fail("Miyar was not created after the intro ended.")
		return
	var world_menu := opening.get("_menu") as Control
	if world_menu == null or not world_menu.visible:
		_fail("The four-world menu is not visible after the intro.")
		return
	for world_id in ["modern", "historical", "fantasy", "greed_island"]:
		if world_menu.find_child("World_" + world_id, true, false) == null:
			_fail("Missing post-intro world button: " + world_id)
			return
	if not bool(opening.get("_guide_tour_active")):
		_fail("Miyar's automatic four-world guide tour did not start.")
		return
	var explanations: Array = opening.get("WORLD_EXPLANATIONS")
	if explanations.size() != 4:
		_fail("Miyar must have a distinct explanation for each of the four worlds.")
		return
	for world_index in range(4):
		opening.call("_on_world_selected",world_index)
		if str(opening.get("_miyar_dialogue").text) != str(explanations[world_index]):
			_fail("Miyar's explanation is missing or mismatched for world index " + str(world_index))
			return
		if int(opening.get("_selected_world")) != world_index:
			_fail("World guide selection did not advance to world index " + str(world_index))
			return
		await process_frame
	if opening.get("_miyar_frame") == null or not is_instance_valid(opening.get("_miyar_frame")):
		_fail("Miyar's guide panel is missing; she cannot move beside the world cards.")
		return

	var hud := main.get_node_or_null("SYSTEMWorldNavigationHUD")
	if hud == null:
		_fail("The navigation HUD is not attached to the live main scene.")
		return
	var navigation_root := hud.get_node_or_null("WorldNavigationRoot/WorldNavigationScroll/WorldNavigationBar")
	if navigation_root == null:
		_fail("The navigation bar was not built.")
		return

	for key in ["map", "inventory", "missions", "shop", "profile", "worlds", "settings", "global_chat", "clan_chat", "clans", "friends", "character", "close"]:
		if navigation_root.get_node_or_null("Navigation_" + key) == null:
			_fail("Missing navigation button: " + key)
			return

	_press(hud, "map")
	if not bool(hud.get("_map_panel").visible):
		_fail("Map button did not open the map panel.")
		return
	_press(hud, "map")
	if bool(hud.get("_map_panel").visible):
		_fail("Map button did not close the map panel.")
		return

	_press(hud, "inventory")
	var inventory := main.get_node_or_null("SYSTEMInventoryPanel")
	if inventory == null or not bool(inventory.get("panel").visible):
		_fail("Inventory button did not open the inventory panel.")
		return
	_press(hud, "inventory")
	if bool(inventory.get("panel").visible):
		_fail("Inventory button did not close the inventory panel.")
		return

	_press(hud, "missions")
	var guild := main.get_node_or_null("HunterGuildMenu")
	if guild == null or not bool(guild.get("guild_panel").visible):
		_fail("Missions button did not open the Hunter Guild panel.")
		return

	_press(hud, "profile")
	var account := main.get_node_or_null("AccountMenu")
	if account == null or not bool(account.get("account_panel").visible):
		_fail("Profile button did not open the account panel.")
		return

	_press(hud, "worlds")
	var portals := main.get_node_or_null("WorldPortalMenu")
	if portals == null or portals.get("portal_panel") == null or not bool(portals.get("portal_panel").visible):
		_fail("Worlds button did not open the world-gate information panel.")
		return
	if not portals.has_method("refresh_status"):
		_fail("Worlds panel does not expose live Star Gate status refresh.")
		return
	portals.call("refresh_status")
	var gate_status := portals.get("portal_panel").find_child("GateStatus", true, false) as Label
	if gate_status == null or not gate_status.text.contains("مركز البوابات في بغداد"):
		_fail("Worlds panel does not explain the Baghdad-only Star Gate hub.")
		return
	if not gate_status.text.contains("بوابة جزيرة الطمع"):
		_fail("Worlds panel does not show the seasonal Greed Island gate status.")
		return

	_press(hud, "settings")
	var settings_panel := hud.get("_settings_panel") as Control
	if settings_panel == null or not settings_panel.visible:
		_fail("Settings button did not open the settings panel.")
		return
	var camera_button := settings_panel.find_child("ToggleCameraView", true, false) as Button
	if camera_button == null:
		_fail("Camera view setting button is missing.")
		return
	var old_camera_mode := bool(main.get("first_person"))
	camera_button.emit_signal("pressed")
	if bool(main.get("first_person")) == old_camera_mode:
		_fail("Camera view setting did not change the camera mode.")
		return
	camera_button.emit_signal("pressed")

	var volume_slider := settings_panel.find_child("MasterVolumeSlider", true, false) as HSlider
	var master_bus := AudioServer.get_bus_index("Master")
	if volume_slider == null or master_bus < 0:
		_fail("Master volume slider or Master audio bus is missing.")
		return
	var original_volume: float = db_to_linear(AudioServer.get_bus_volume_db(master_bus))
	volume_slider.value = 35.0
	if not is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(master_bus)), 0.35):
		_fail("Master volume slider did not update the actual audio bus.")
		return
	volume_slider.value = original_volume * 100.0

	_press(hud, "shop")
	var towers := main.get_node_or_null("BaghdadTowerOperationsManager")
	if towers == null or not towers.has_method("open_tower"):
		_fail("Shopping tower manager is unavailable.")
		return
	var tower_panel := towers.get("panel") as Control
	if tower_panel == null or not tower_panel.visible:
		_fail("Shop button did not open the Shopping Tower operations panel.")
		return


	_press(hud, "global_chat")
	var social := main.get_node_or_null("SocialChat")
	if social == null or social.get("social_panel") == null or not bool(social.get("social_panel").visible):
		_fail("Global chat button did not open the social chat panel.")
		return
	if str(social.get("current_channel")) != "global":
		_fail("Global chat button did not select the global channel.")
		return

	_press(hud, "friends")
	if str(social.get("current_channel")) != "friends":
		_fail("Friends button did not select the friends view.")
		return

	_press(hud, "clan_chat")
	var clan := main.get_node_or_null("ClanManager")
	if clan == null or clan.get("clan_chat_panel") == null or not bool(clan.get("clan_chat_panel").visible):
		_fail("Clan chat button did not open the dedicated clan chat panel.")
		return
	_press(hud, "clans")
	if clan.get("clan_panel") == null or not bool(clan.get("clan_panel").visible):
		_fail("Clans button did not open clan management.")
		return
	_press(hud, "character")
	var character_creator := main.get_node_or_null("SYSTEMPlayerCharacterCreator")
	if character_creator == null:
		_fail("Character editor manager was not created by the main scene.")
		return
	
	_press(hud, "close")
	if bool(hud.get("_map_panel").visible) or bool(hud.get("_settings_panel").visible):
		_fail("Close button did not close HUD-owned panels.")
		return
	for node_name in ["SYSTEMInventoryPanel", "HunterGuildMenu", "AccountMenu", "WorldPortalMenu", "BaghdadTowerOperationsManager", "ClanManager", "SocialChat"]:
		var node := main.get_node_or_null(node_name)
		if node == null:
			continue
		for property_name in ["panel", "guild_panel", "account_panel", "portal_panel"]:
			if _has_property(node, property_name):
				var panel := node.get(property_name) as Control
				if panel != null and panel.visible:
					_fail("Close button left a panel open: " + node_name + "." + property_name)
					return

	_press(hud, "map")
	if not bool(hud.get("_map_panel").visible):
		_fail("Map panel did not reopen before Android back-key validation.")
		return
	var back_event := InputEventAction.new()
	back_event.action = "ui_cancel"
	back_event.pressed = true
	hud.call("_unhandled_input", back_event)
	if bool(hud.get("_map_panel").visible):
		_fail("Android back/ui_cancel did not dismiss the open map panel.")
		return

	print("SYSTEM NAVIGATION QA PASS: all thirteen navigation buttons are present; map, inventory, missions, shop, profile, worlds and settings open their intended interfaces; camera setting changes mode; close and Android back dismiss open panels.")
	quit(0)

func _press(hud: Node, key: String) -> void:
	var buttons: Dictionary = hud.get("_buttons")
	var button := buttons.get(key) as Button
	if button != null:
		button.emit_signal("pressed")

func _has_property(target: Object, property_name: String) -> bool:
	for property_info in target.get_property_list():
		if str(property_info.get("name", "")) == property_name:
			return true
	return false

func _fail(message: String) -> void:
	push_error("SYSTEM NAVIGATION QA FAIL: " + message)
	quit(1)
