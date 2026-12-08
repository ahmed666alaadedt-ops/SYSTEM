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

	var facial_driver := loader.get_node_or_null("MayarFacialMotion")
	if facial_driver == null or facial_driver.get_cached_face_bone_count() != 21:
		_fail("Production scene did not bind the verified facial skeleton.")
		return
	facial_driver.set("blink_enabled", false)
	var jaw_id := skeleton.find_bone("jaw")
	var smile_id := skeleton.find_bone("risorius03.L")
	var eye_id := skeleton.find_bone("eye.L")
	var jaw_rest: Quaternion = skeleton.get_bone_pose_rotation(jaw_id)
	var smile_rest: Quaternion = skeleton.get_bone_pose_rotation(smile_id)
	var eye_rest: Quaternion = skeleton.get_bone_pose_rotation(eye_id)
	var lip_id := skeleton.find_bone("oris01")
	if lip_id < 0:
		_fail("Verified weighted lip control bone is missing.")
		return
	var lip_rest: Quaternion = skeleton.get_bone_pose_rotation(lip_id)
	facial_driver.set_expression(&"surprised")
	facial_driver._process(0.05)
	if skeleton.get_bone_pose_rotation(jaw_id).is_equal_approx(jaw_rest):
		_fail("Surprised facial expression did not articulate the jaw.")
		return
	facial_driver.set_expression(&"happy")
	facial_driver._process(0.05)
	if skeleton.get_bone_pose_rotation(smile_id).is_equal_approx(smile_rest):
		_fail("Happy facial expression did not animate the smile muscles.")
		return
	var concern_id := skeleton.find_bone("levator05.L")
	var concern_rest: Quaternion = skeleton.get_bone_pose_rotation(concern_id)
	facial_driver.set_expression(&"concerned")
	if facial_driver.get_expression() != &"sad":
		_fail("Concerned emotion did not map to the supported concerned/sad facial pose.")
		return
	facial_driver._process(0.05)
	if skeleton.get_bone_pose_rotation(concern_id).is_equal_approx(concern_rest):
		_fail("Concerned facial expression did not articulate the brow muscles.")
		return
	facial_driver.set_expression(&"worried")
	if facial_driver.get_expression() != &"sad":
		_fail("Worried alias did not map to the supported sad facial pose.")
		return
	facial_driver.set_talking(true)
	facial_driver._process(0.05)
	if skeleton.get_bone_pose_rotation(jaw_id).is_equal_approx(jaw_rest):
		_fail("Talking state did not animate the jaw.")
		return
	if skeleton.get_bone_pose_rotation(lip_id).is_equal_approx(lip_rest):
		_fail("Talking state did not animate the verified weighted lip control.")
		return
	facial_driver.set_talking(false)
	facial_driver.set_expression(&"neutral")
	facial_driver.set_eye_direction(Vector2(0.5, -0.25))
	facial_driver._process(0.05)
	if skeleton.get_bone_pose_rotation(eye_id).is_equal_approx(eye_rest):
		_fail("Eye-look control did not move the eye bone.")
		return
	facial_driver.set_eye_direction(Vector2.ZERO)
	facial_driver._process(0.05)
	if not skeleton.get_bone_pose_rotation(jaw_id).is_equal_approx(jaw_rest):
		_fail("Neutral face did not restore the jaw rest pose.")
		return
	if not skeleton.get_bone_pose_rotation(smile_id).is_equal_approx(smile_rest):
		_fail("Neutral face did not restore the smile-muscle rest pose.")
		return
	if not skeleton.get_bone_pose_rotation(lip_id).is_equal_approx(lip_rest):
		_fail("Neutral face did not restore the imported lip rest pose.")
		return
	if not skeleton.get_bone_pose_rotation(eye_id).is_equal_approx(eye_rest):
		_fail("Neutral eye direction did not restore the imported eye pose.")
		return

	# A timed blink must close the eyelids, then restore their imported rest pose.
	var eyelid_id := skeleton.find_bone("orbicularis03.L")
	if eyelid_id < 0:
		_fail("Verified eyelid control bone is missing.")
		return
	var eyelid_rest: Quaternion = skeleton.get_bone_pose_rotation(eyelid_id)
	var right_eyelid_id := skeleton.find_bone("orbicularis03.R")
	if right_eyelid_id < 0:
		_fail("Verified right eyelid control bone is missing.")
		return
	var right_eyelid_rest: Quaternion = skeleton.get_bone_pose_rotation(right_eyelid_id)
	facial_driver.set("blink_enabled", true)
	facial_driver.set("_time", 0.07) # Midpoint of the configured 0.14-second blink.
	facial_driver._process(0.0)
	if skeleton.get_bone_pose_rotation(eyelid_id).is_equal_approx(eyelid_rest):
		_fail("Timed blink did not animate the verified left eyelid muscle.")
		return
	if skeleton.get_bone_pose_rotation(right_eyelid_id).is_equal_approx(right_eyelid_rest):
		_fail("Timed blink did not animate the verified right eyelid muscle.")
		return
	facial_driver.set("blink_enabled", false)
	facial_driver._process(0.0)
	if not skeleton.get_bone_pose_rotation(eyelid_id).is_equal_approx(eyelid_rest):
		_fail("Disabling the blink did not restore the imported left eyelid rest pose.")
		return
	if not skeleton.get_bone_pose_rotation(right_eyelid_id).is_equal_approx(right_eyelid_rest):
		_fail("Disabling the blink did not restore the imported right eyelid rest pose.")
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

	# Capture all 20 limb rest poses, then sample more than one gait phase.
	# At a single phase one knee may be straight, so its bend joints correctly
	# remain at rest until the opposite half of the stride.
	var limb_names := [
		"clavicle.L", "upperarm01.L", "upperarm02.L", "lowerarm01.L", "lowerarm02.L",
		"clavicle.R", "upperarm01.R", "upperarm02.R", "lowerarm01.R", "lowerarm02.R",
		"upperleg01.L", "upperleg02.L", "lowerleg01.L", "lowerleg02.L", "foot.L",
		"upperleg01.R", "upperleg02.R", "lowerleg01.R", "lowerleg02.R", "foot.R"
	]
	var rest_poses: Dictionary = {}
	var moved_by_bone: Dictionary = {}
	for bone_name in limb_names:
		var bone_id := skeleton.find_bone(bone_name)
		if bone_id < 0:
			_fail("Verified limb bone is missing: " + bone_name)
			return
		rest_poses[bone_name] = skeleton.get_bone_pose_rotation(bone_id)
		moved_by_bone[bone_name] = false

	idle_driver.set_action(&"walk")
	if idle_driver.get_action() != &"walk":
		_fail("Procedural limb gait state could not be activated.")
		return

	for gait_sample in range(4):
		idle_driver._process(0.16)
		for bone_name in limb_names:
			var bone_id := skeleton.find_bone(bone_name)
			var posed: Quaternion = skeleton.get_bone_pose_rotation(bone_id)
			if not posed.is_equal_approx(rest_poses[bone_name]):
				moved_by_bone[bone_name] = true

	var moved_bones := 0
	for bone_name in limb_names:
		if moved_by_bone[bone_name]:
			moved_bones += 1
	if moved_bones != limb_names.size():
		_fail("Walking moved %d of %d expected arm/leg bones across four gait phases." % [moved_bones, limb_names.size()])
		return

	# Returning to idle must restore every limb to its imported rest pose.
	idle_driver.set_action(&"idle")
	idle_driver._process(0.016)
	for bone_name in limb_names:
		var bone_id := skeleton.find_bone(bone_name)
		var restored: Quaternion = skeleton.get_bone_pose_rotation(bone_id)
		if not restored.is_equal_approx(rest_poses[bone_name]):
			_fail("Idle did not restore the imported rest pose for " + bone_name)
			return

	mayar.stop_following()
	if idle_driver.get_action() != &"idle":
		_fail("Stopping guide movement did not restore the idle pose.")
		return

	mayar.present_to_player("اختبار وضعية الشرح")
	if idle_driver.get_action() != &"present":
		_fail("Guide presentation did not activate its presentation gesture.")
		return

	print("MAYAR PRODUCTION SCENE + 20-LIMB GAIT/RESTORE PASS: stationary guide, ZIP model, %d bones" % actual_bones)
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
