extends Node
class_name SystemAdam163RigController

## Procedural animation driver for the preserved 163-joint Adam source rig.
## This is a runtime motion layer, not a substitute for final authored mocap clips.

var skeleton: Skeleton3D
var activity := "idle"
var elapsed := 0.0
var _base_pose: Dictionary = {}
var _bone_indices: Dictionary = {}

const REQUIRED_BONES := [
	"root", "head", "jaw", "spine05",
	"upperleg01.L", "upperleg01.R",
	"upperarm01.L", "upperarm01.R"
]

func configure(target_skeleton: Skeleton3D) -> bool:
	if not is_instance_valid(target_skeleton):
		return false
	if target_skeleton.get_bone_count() != 163:
		push_warning("Adam rig controller requires exactly 163 bones.")
		return false
	skeleton = target_skeleton
	_base_pose.clear()
	_bone_indices.clear()
	for bone_index in range(skeleton.get_bone_count()):
		var bone_name := skeleton.get_bone_name(bone_index)
		_bone_indices[bone_name] = bone_index
		_base_pose[bone_index] = skeleton.get_bone_pose_rotation(bone_index)
	for required_name in REQUIRED_BONES:
		if not _bone_indices.has(required_name):
			push_warning("Adam 163 rig is missing required bone: " + required_name)
			skeleton = null
			return false
	set_process(true)
	return true

func set_activity(value: String) -> void:
	var normalized := value.to_lower()
	if normalized in ["walking", "wander", "travel", "work"]:
		normalized = "walk"
	elif normalized in ["running", "sprint", "evade"]:
		normalized = "run"
	elif normalized in ["fight", "battle", "combat", "هجوم", "قتال"]:
		normalized = "attack"
	elif normalized in ["block", "protect", "defend", "دفاع"]:
		normalized = "defend"
	elif normalized in ["talking", "speech", "يتكلم", "كلام"]:
		normalized = "talk"
	elif normalized in ["present", "explain", "شرح", "تقديم"]:
		normalized = "present"
	if normalized not in ["idle", "walk", "run", "attack", "defend", "talk", "present", "jump"]:
		normalized = "idle"
	activity = normalized
	# Apply the selected pose immediately as well as during the frame loop.
	# This keeps guide gestures deterministic for dialogue/UI state changes and
	# avoids a one-frame stale pose when the activity changes between ticks.
	_apply_current_pose()

func _process(delta: float) -> void:
	if not is_instance_valid(skeleton):
		set_process(false)
		return
	elapsed += delta
	_apply_current_pose()

func _apply_current_pose() -> void:
	if not is_instance_valid(skeleton):
		return
	_restore_controlled_bones()
	match activity:
		"walk":
			_apply_locomotion(6.0, 0.38, 0.24)
		"run":
			_apply_locomotion(9.0, 0.62, 0.42)
		"attack":
			_apply_attack()
		"defend":
			_apply_defense()
		"talk":
			_apply_talk()
		"present":
			_apply_present()
		"jump":
			_apply_jump()
		_:
			_apply_idle()

func _restore_controlled_bones() -> void:
	for bone_name in _controlled_bone_names():
		if _bone_indices.has(bone_name):
			var index: int = _bone_indices[bone_name]
			skeleton.set_bone_pose_rotation(index, _base_pose[index])

func _controlled_bone_names() -> Array[String]:
	return [
		"spine05", "spine04", "spine03",
		"upperleg01.L", "upperleg01.R",
		"upperleg02.L", "upperleg02.R",
		"lowerleg01.L", "lowerleg01.R",
		"lowerleg02.L", "lowerleg02.R",
		"upperarm01.L", "upperarm01.R",
		"upperarm02.L", "upperarm02.R",
		"lowerarm01.L", "lowerarm01.R",
		"lowerarm02.L", "lowerarm02.R",
		"jaw", "neck01"
	]

func _pose(bone_name: String, axis: Vector3, angle: float) -> void:
	if not _bone_indices.has(bone_name):
		return
	var index: int = _bone_indices[bone_name]
	var base: Quaternion = _base_pose[index]
	skeleton.set_bone_pose_rotation(index, base * Quaternion(axis.normalized(), angle))

func _apply_idle() -> void:
	var breath := sin(elapsed * 1.8) * 0.018
	_pose("spine05", Vector3.RIGHT, breath)
	_pose("spine04", Vector3.RIGHT, breath * 0.45)
	_pose("neck01", Vector3.RIGHT, sin(elapsed * 0.9) * 0.006)

func _apply_locomotion(speed: float, stride: float, arm_swing: float) -> void:
	var phase := elapsed * speed
	var left := sin(phase)
	var right := sin(phase + PI)
	_pose("upperleg01.L", Vector3.RIGHT, left * stride)
	_pose("upperleg01.R", Vector3.RIGHT, right * stride)
	_pose("upperleg02.L", Vector3.RIGHT, maxf(0.0, -left) * stride * 0.42)
	_pose("upperleg02.R", Vector3.RIGHT, maxf(0.0, -right) * stride * 0.42)
	_pose("lowerleg01.L", Vector3.RIGHT, maxf(0.0, -left) * stride * 0.78)
	_pose("lowerleg01.R", Vector3.RIGHT, maxf(0.0, -right) * stride * 0.78)
	_pose("lowerleg02.L", Vector3.RIGHT, maxf(0.0, left) * stride * 0.18)
	_pose("lowerleg02.R", Vector3.RIGHT, maxf(0.0, right) * stride * 0.18)
	_pose("upperarm01.L", Vector3.RIGHT, -right * arm_swing)
	_pose("upperarm01.R", Vector3.RIGHT, -left * arm_swing)
	_pose("upperarm02.L", Vector3.RIGHT, -right * arm_swing * 0.35)
	_pose("upperarm02.R", Vector3.RIGHT, -left * arm_swing * 0.35)
	_pose("lowerarm01.L", Vector3.RIGHT, -0.12)
	_pose("lowerarm01.R", Vector3.RIGHT, -0.12)
	_pose("spine05", Vector3.RIGHT, 0.025 + absf(left) * 0.018)

func _apply_attack() -> void:
	var pulse := sin(elapsed * 7.5)
	var strike := maxf(0.0, pulse)
	_pose("spine05", Vector3.UP, -0.10 * strike)
	_pose("upperarm01.R", Vector3.FORWARD, -0.72 * strike)
	_pose("upperarm02.R", Vector3.RIGHT, -0.24 * strike)
	_pose("lowerarm01.R", Vector3.RIGHT, -0.42 * strike)
	_pose("upperarm01.L", Vector3.FORWARD, 0.28 * strike)
	_pose("lowerarm01.L", Vector3.RIGHT, -0.30)

func _apply_defense() -> void:
	_pose("upperarm01.L", Vector3.FORWARD, -0.48)
	_pose("upperarm01.R", Vector3.FORWARD, 0.48)
	_pose("lowerarm01.L", Vector3.RIGHT, -0.62)
	_pose("lowerarm01.R", Vector3.RIGHT, -0.62)
	_pose("spine05", Vector3.RIGHT, -0.035)

func _apply_talk() -> void:
	_apply_idle()
	var gesture := sin(elapsed * 2.2)
	var open_hand := absf(sin(elapsed * 2.2))
	_pose("upperarm01.L", Vector3.FORWARD, 0.10 + gesture * 0.10)
	_pose("upperarm01.R", Vector3.FORWARD, -0.16 - gesture * 0.14)
	_pose("upperarm02.L", Vector3.RIGHT, -0.06)
	_pose("upperarm02.R", Vector3.RIGHT, -0.08)
	_pose("lowerarm01.L", Vector3.RIGHT, -0.16 - open_hand * 0.12)
	_pose("lowerarm01.R", Vector3.RIGHT, -0.22 - open_hand * 0.16)
	_pose("jaw", Vector3.RIGHT, sin(elapsed * 8.0) * 0.045)

func _apply_present() -> void:
	_apply_idle()
	var gesture := sin(elapsed * 1.35)
	_pose("spine05", Vector3.RIGHT, -0.035)
	_pose("upperarm01.L", Vector3.FORWARD, -0.28 + gesture * 0.06)
	_pose("upperarm01.R", Vector3.FORWARD, -0.48 + gesture * 0.10)
	_pose("upperarm02.L", Vector3.RIGHT, -0.12)
	_pose("upperarm02.R", Vector3.RIGHT, -0.18)
	_pose("lowerarm01.L", Vector3.RIGHT, -0.48)
	_pose("lowerarm01.R", Vector3.RIGHT, -0.58 + absf(gesture) * 0.05)
	_pose("jaw", Vector3.RIGHT, sin(elapsed * 7.5) * 0.04)

func _apply_jump() -> void:
	var phase := sin(elapsed * 4.0)
	_pose("upperleg01.L", Vector3.RIGHT, -0.24 + phase * 0.16)
	_pose("upperleg01.R", Vector3.RIGHT, -0.24 + phase * 0.16)
	_pose("lowerleg01.L", Vector3.RIGHT, 0.32)
	_pose("lowerleg01.R", Vector3.RIGHT, 0.32)
	_pose("upperarm01.L", Vector3.RIGHT, -0.22)
	_pose("upperarm01.R", Vector3.RIGHT, -0.22)
	_pose("spine05", Vector3.RIGHT, -0.06)
