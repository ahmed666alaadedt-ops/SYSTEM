extends Node
class_name MayarIdleMotion

## Procedural guide motion using verified bone names from the supplied 163-bone GLB.
## Authored AnimationPlayer clips always take priority.

@export var breathing_speed: float = 0.9
@export var breathing_amount: float = 0.006
@export var sway_speed: float = 0.42
@export var sway_amount: float = 0.004
@export var walk_bob_amount: float = 0.012
@export var walk_sway_amount: float = 0.022

var skeleton: Skeleton3D
var animation_player: AnimationPlayer

var _time := 0.0
var _action_time := 0.0
var _action: StringName = &"idle"
var _bone_ids: Dictionary = {}
var _rest_rotations: Dictionary = {}

const TORSO_BONES := [
	"spine01", "spine02", "spine03", "spine04", "spine05",
	"neck01", "neck02", "neck03", "head"
]
const LIMB_BONES := [
	"clavicle.L", "upperarm01.L", "upperarm02.L", "lowerarm01.L", "lowerarm02.L",
	"clavicle.R", "upperarm01.R", "upperarm02.R", "lowerarm01.R", "lowerarm02.R",
	"upperleg01.L", "upperleg02.L", "lowerleg01.L", "lowerleg02.L", "foot.L",
	"upperleg01.R", "upperleg02.R", "lowerleg01.R", "lowerleg02.R", "foot.R"
]


var _initialized := false

func _ready() -> void:
	# npc_character_model assigns the verified Skeleton3D before attaching
	# this controller. Initialize immediately when that reference is ready;
	# defer only for callers that attach the controller before binding it.
	if is_instance_valid(skeleton):
		_initialize_driver()
	else:
		call_deferred("_initialize_driver")


func bind_skeleton(value: Skeleton3D) -> void:
	skeleton = value
	_initialized = false
	_bone_ids.clear()
	_rest_rotations.clear()
	# Bind immediately: the skeleton is already known by the shared character loader.
	# This avoids a deferred _ready/bind race when the controller is attached during NPC streaming.
	_initialize_driver()


func _initialize_driver() -> void:
	if _initialized:
		return
	if not is_instance_valid(skeleton):
		push_warning("MayarIdleMotion: Skeleton3D reference is still unavailable after scene attachment.")
		set_process(false)
		return
	if skeleton.get_bone_count() != 163:
		push_error("MayarIdleMotion: refusing non-163-bone skeleton.")
		set_process(false)
		return

	# Run after imported animation nodes so guide gestures are the final pose
	# writer for the frame whenever the procedural controller owns the rig.
	set_process_priority(100)
	set_process(true)

	for bone_name in TORSO_BONES:
		_cache_bone(bone_name)
	for bone_name in LIMB_BONES:
		_cache_bone(bone_name)

	_initialized = true
	if _bone_ids.size() != TORSO_BONES.size() + LIMB_BONES.size():
		push_warning(
			"MayarIdleMotion: expected %d named torso/limb bones, cached %d."
			% [TORSO_BONES.size() + LIMB_BONES.size(), _bone_ids.size()]
		)


func _cache_bone(bone_name: String) -> void:
	var bone_id := skeleton.find_bone(bone_name)
	if bone_id < 0:
		return
	_bone_ids[bone_name] = bone_id
	_rest_rotations[bone_name] = skeleton.get_bone_pose_rotation(bone_id)


func set_action(action: StringName) -> void:
	var supported := [&"idle", &"walk", &"talk", &"present", &"happy", &"concerned", &"thinking"]
	_action = action if supported.has(action) else &"idle"
	_action_time = 0.0


func get_action() -> StringName:
	return _action


func _process(delta: float) -> void:
	if skeleton == null or not is_instance_valid(skeleton):
		return

	# An active authored clip owns the rig. A stopped/deactivated imported
	# AnimationPlayer must never block procedural talk/presentation gestures:
	# is_playing() can remain true after active=false on imported scenes.
	if is_instance_valid(animation_player) and animation_player.active and animation_player.is_playing():
		return

	_time += delta
	_action_time += delta
	var breath := sin(_time * breathing_speed) * breathing_amount
	var sway := sin(_time * sway_speed) * sway_amount
	var talk_motion := 0.0
	var head_pitch := 0.0
	var head_yaw := 0.0
	var torso_lean := 0.0
	var walk_bob := 0.0
	var walk_sway := 0.0
	var left_leg_swing := 0.0
	var right_leg_swing := 0.0
	var left_knee_bend := 0.0
	var right_knee_bend := 0.0
	var left_arm_gesture := 0.0
	var right_arm_gesture := 0.0
	var left_elbow_gesture := 0.0
	var right_elbow_gesture := 0.0
	var hand_flex := 0.0

	match _action:
		&"walk":
			var gait_phase := _action_time * 7.2
			left_leg_swing = sin(gait_phase) * 0.16
			right_leg_swing = -left_leg_swing
			left_knee_bend = maxf(0.0, sin(gait_phase + PI)) * 0.20
			right_knee_bend = maxf(0.0, sin(gait_phase)) * 0.20
			walk_bob = abs(sin(gait_phase)) * walk_bob_amount
			walk_sway = sin(gait_phase * 0.5) * walk_sway_amount
			head_pitch = sin(gait_phase) * 0.008
			head_yaw = sin(gait_phase * 0.5) * 0.010
		&"talk":
			var gesture_phase := _action_time * 2.1
			talk_motion = sin(_action_time * 4.2) * 0.010
			head_pitch = sin(_action_time * 2.3) * 0.018
			head_yaw = sin(_action_time * 1.4) * 0.012
			left_arm_gesture = sin(gesture_phase + PI) * 0.045
			right_arm_gesture = sin(gesture_phase) * 0.065
			left_elbow_gesture = 0.035 + absf(sin(gesture_phase + PI)) * 0.035
			right_elbow_gesture = 0.045 + absf(sin(gesture_phase)) * 0.045
			hand_flex = sin(gesture_phase * 0.7) * 0.025
		&"present":
			var presentation_phase := _action_time * 1.35
			talk_motion = sin(_action_time * 2.0) * 0.008
			torso_lean = -0.018
			head_pitch = -0.025 + sin(_action_time * 1.2) * 0.008
			left_arm_gesture = -0.10 + sin(presentation_phase) * 0.025
			right_arm_gesture = -0.20 + sin(presentation_phase) * 0.035
			left_elbow_gesture = 0.18
			right_elbow_gesture = 0.24 + sin(presentation_phase) * 0.025
			hand_flex = -0.035
		&"happy":
			talk_motion = abs(sin(_action_time * 3.0)) * 0.012
			head_pitch = -0.012 + sin(_action_time * 2.0) * 0.014
			left_arm_gesture = -0.045 + sin(_action_time * 2.8) * 0.025
			right_arm_gesture = -0.045 - sin(_action_time * 2.8) * 0.025
			left_elbow_gesture = 0.08
			right_elbow_gesture = 0.08
		&"concerned":
			torso_lean = 0.012
			head_pitch = 0.025 + sin(_action_time * 1.1) * 0.008
		&"thinking":
			head_pitch = 0.035 + sin(_action_time * 0.8) * 0.006
			head_yaw = sin(_action_time * 0.55) * 0.025

	_apply("spine01", breath * 0.10 + torso_lean * 0.10 + walk_bob * 0.12, sway * 0.12 + walk_sway * 0.10)
	_apply("spine02", breath * 0.18 + torso_lean * 0.20 + walk_bob * 0.22, sway * 0.20 + walk_sway * 0.20)
	_apply("spine03", breath * 0.25 + torso_lean * 0.30 + talk_motion * 0.25 + walk_bob * 0.30, sway * 0.28 + walk_sway * 0.28)
	_apply("spine04", breath * 0.30 + torso_lean * 0.25 + talk_motion * 0.35 + walk_bob * 0.22, sway * 0.12 + walk_sway * 0.16)
	_apply("spine05", breath * 0.17 + talk_motion * 0.20, -sway * 0.08 - walk_sway * 0.10)
	_apply("neck01", -breath * 0.04 + head_pitch * 0.15, -sway * 0.10)
	_apply("neck02", -breath * 0.03 + head_pitch * 0.20, -sway * 0.08)
	_apply("neck03", -breath * 0.02 + head_pitch * 0.25, -sway * 0.06)
	_apply("head", head_pitch * 0.40 + sin(_time * 0.31) * 0.002, head_yaw + sin(_time * 0.23) * 0.003)

	_apply_walk_side("L", left_leg_swing, left_knee_bend)
	_apply_walk_side("R", right_leg_swing, right_knee_bend)
	if _action in [&"talk", &"present", &"happy"]:
		_apply("upperarm01.L", left_arm_gesture, 0.0)
		_apply("upperarm01.R", right_arm_gesture, 0.0)
		_apply("upperarm02.L", left_arm_gesture * 0.30, 0.0)
		_apply("upperarm02.R", right_arm_gesture * 0.30, 0.0)
		_apply("lowerarm01.L", left_elbow_gesture, hand_flex)
		_apply("lowerarm01.R", right_elbow_gesture, -hand_flex)
		_apply("lowerarm02.L", left_elbow_gesture * 0.35, hand_flex * 0.5)
		_apply("lowerarm02.R", right_elbow_gesture * 0.35, -hand_flex * 0.5)


func _apply_walk_side(side: String, leg_swing: float, knee_bend: float) -> void:
	var arm_swing := -leg_swing * 0.65
	_apply("upperleg01." + side, leg_swing * 0.65, 0.0)
	_apply("upperleg02." + side, leg_swing * 0.35, 0.0)
	_apply("lowerleg01." + side, knee_bend * 0.70, 0.0)
	_apply("lowerleg02." + side, knee_bend * 0.30, 0.0)
	_apply("foot." + side, -knee_bend * 0.12, 0.0)
	_apply("clavicle." + side, 0.0, arm_swing * 0.06)
	_apply("upperarm01." + side, arm_swing * 0.65, 0.0)
	_apply("upperarm02." + side, arm_swing * 0.35, 0.0)
	_apply("lowerarm01." + side, absf(arm_swing) * 0.12, 0.0)
	_apply("lowerarm02." + side, absf(arm_swing) * 0.06, 0.0)


func _apply(bone_name: String, pitch: float, roll: float) -> void:
	if not _bone_ids.has(bone_name):
		return

	var bone_id: int = _bone_ids[bone_name]
	var rest: Quaternion = _rest_rotations[bone_name]
	var offset := Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.FORWARD, roll)
	skeleton.set_bone_pose_rotation(bone_id, (rest * offset).normalized())


func get_cached_bone_count() -> int:
	return _bone_ids.size()


func get_cached_limb_bone_count() -> int:
	var count := 0
	for bone_name in LIMB_BONES:
		if _bone_ids.has(bone_name):
			count += 1
	return count
