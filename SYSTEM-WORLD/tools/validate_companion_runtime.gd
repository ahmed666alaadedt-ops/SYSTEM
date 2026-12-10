extends SceneTree

## Confirms Miyar and Adam are interface-only assistants, not player followers.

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

	var adam_ok: bool = await _validate_adam_163_rig()
	if not adam_ok:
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
	var layer := manager.get_node_or_null("SYSTEMCompanionInterface") as CanvasLayer
	if layer == null:
		_fail("The interface-only assistant panel is missing")
		return
	var miyar_button := layer.find_child("MiyarAssistantButton", true, false) as Button
	var adam_button := layer.find_child("AdamAssistantButton", true, false) as Button
	var dialogue := layer.find_child("AssistantDialogue", true, false) as Label
	if miyar_button == null or adam_button == null or dialogue == null:
		_fail("Miyar/Adam assistant controls or dialogue surface are missing")
		return
	miyar_button.pressed.emit()
	if str(manager.get("selected_assistant")) != "miyar" or not dialogue.text.begins_with("ميار:"):
		_fail("Miyar interface selection did not open her SYSTEM explanation")
		return
	adam_button.pressed.emit()
	if str(manager.get("selected_assistant")) != "adam" or not dialogue.text.begins_with("آدم:"):
		_fail("Adam interface selection did not open his SYSTEM explanation")
		return

	print("SYSTEM ASSISTANT INTERFACE VALIDATION PASSED: Miyar and Adam remain UI-only; no world follower models are created.")
	quit(0)


func _fail(reason: String) -> void:
	push_error("SYSTEM ASSISTANT INTERFACE VALIDATION FAILED: " + reason)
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
	for activity in ["idle", "walk", "run", "attack", "defend", "jump", "talk"]:
		controller.call("set_activity", activity)
		await process_frame
	controller.queue_free()
	adam_model.queue_free()
	print("ADAM 163-JOINT RIG VALIDATION PASSED: original GLB imported, required facial/limb bones found, and all seven procedural activity states ran.")
	return true


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null
