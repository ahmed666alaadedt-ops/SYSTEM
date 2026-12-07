extends SceneTree

const SCENE_PATH := "res://scenes/miyar_character.tscn"
const EXPECTED_BONES := 163
const HAPPY_EMOTION_VALUE := 1 # MiyarPersonalityController.Emotion.HAPPY


func _initialize() -> void:
	call_deferred("_run_scene_test")


func _run_scene_test() -> void:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		_fail("Could not load the production Mayar character scene.")
		return

	var mayar := packed.instantiate() as Node3D
	if mayar == null:
		_fail("Production Mayar scene root is not Node3D.")
		return

	var controller = mayar.get_script()
	if controller == null or not controller.can_instantiate():
		_fail("Mayar personality controller is missing.")
		mayar.free()
		return

	if mayar.get("allow_following") != false:
		_fail("Mayar must remain a stationary guide by default.")
		mayar.free()
		return

	var loader := mayar.get_node_or_null("CharacterModelRoot/ModelAttachmentPoint")
	if loader == null or loader.get_script() == null:
		_fail("Production scene is missing the model loader attachment.")
		mayar.free()
		return

	if loader.get("expected_joint_count") != EXPECTED_BONES:
		_fail("Production scene is not configured for exactly 163 bones.")
		mayar.free()
		return

	root.add_child(mayar)
	await process_frame

	var model = loader.get("model_instance") as Node3D
	if model == null:
		_fail("Production scene did not load Mayar from the import ZIP.")
		return

	var skeleton := _find_skeleton(model)
	if skeleton == null:
		_fail("Loaded Mayar model has no Skeleton3D.")
		return

	var actual_bones := skeleton.get_bone_count()
	if actual_bones != EXPECTED_BONES:
		_fail("Production scene expected 163 bones but loaded %d." % actual_bones)
		return

	var idle_driver := loader.get_node_or_null("MayarProceduralIdle")
	if idle_driver == null or idle_driver.get_cached_bone_count() != 29:
		_fail("Production scene did not attach the idle layer to all 29 verified torso/limb bones.")
		return

	if idle_driver.get_cached_limb_bone_count() != 20:
		_fail("Production scene did not bind all 20 verified arm/leg bones.")
		return

	mayar.say("اختبار حركة الكلام", HAPPY_EMOTION_VALUE)
	if idle_driver.get_action() != &"talk":
		_fail("Dialogue did not activate the procedural talking gesture.")
		return

	mayar.finish_speaking()
	if idle_driver.get_action() != &"idle":
		_fail("Finishing dialogue did not restore the idle gesture.")
		return

	# Speech can end while a guide is in a movement state; the talk pose
	# must still be cleared even when a walk clip is requested.
	mayar.set("current_movement", 1) # MovementState.WALKING
	mayar.say("اختبار إنهاء الكلام أثناء الحركة", HAPPY_EMOTION_VALUE)
	mayar.finish_speaking()
	if idle_driver.get_action() != &"idle":
		_fail("Finishing dialogue during movement left the talk gesture active.")
		return
	mayar.set("current_movement", 0) # MovementState.IDLE

	var left_leg_id := skeleton.find_bone("upperleg01.L")
	var left_arm_id := skeleton.find_bone("upperarm01.L")
	if left_leg_id < 0 or left_arm_id < 0:
		_fail("Verified left arm/leg bones are missing from the imported skeleton.")
		return
	var leg_rotation_before: Quaternion = skeleton.get_bone_pose_rotation(left_leg_id)
	var arm_rotation_before: Quaternion = skeleton.get_bone_pose_rotation(left_arm_id)
	idle_driver.set_action(&"walk")
	idle_driver._process(0.16)
	if idle_driver.get_action() != &"walk":
		_fail("Procedural limb gait state could not be activated.")
		return
	if skeleton.get_bone_pose_rotation(left_leg_id).is_equal_approx(leg_rotation_before):
		_fail("Walking did not apply rotation to the left leg bone.")
		return
	if skeleton.get_bone_pose_rotation(left_arm_id).is_equal_approx(arm_rotation_before):
		_fail("Walking did not apply counter-swing rotation to the left arm bone.")
		return

	mayar.stop_following()
	if idle_driver.get_action() != &"idle":
		_fail("Stopping guide movement did not restore the idle pose.")
		return

	mayar.present_to_player("اختبار وضعية الشرح")
	if idle_driver.get_action() != &"present":
		_fail("Guide presentation did not activate its presentation gesture.")
		return

	print("MAYAR PRODUCTION SCENE + GESTURES PASS: stationary guide, ZIP model, %d bones" % actual_bones)
	quit(0)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


func _fail(message: String) -> void:
	push_error("Mayar production scene test failed: " + message)
	quit(1)
