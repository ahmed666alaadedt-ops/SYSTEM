extends Node
class_name MayarIdleMotion

## Lightweight procedural upper-body motion for the supplied 163-bone base.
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


func _ready() -> void:
	if skeleton == null:
		push_warning("MayarIdleMotion: Skeleton3D reference was not assigned.")
		set_process(false)
		return

	for bone_name in [
		"spine01", "spine02", "spine03", "spine04", "spine05",
		"neck01", "neck02", "neck03", "head"
	]:
		_cache_bone(bone_name)

	if _bone_ids.is_empty():
		push_warning("MayarIdleMotion: no supported torso/head bones were found.")
		set_process(false)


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

	# Authored clips (when supplied later) own the skeleton while playing.
	if is_instance_valid(animation_player) and animation_player.is_playing():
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

	match _action:
		&"walk":
			var gait_phase := _action_time * 7.2
			walk_bob = abs(sin(gait_phase)) * walk_bob_amount
			walk_sway = sin(gait_phase * 0.5) * walk_sway_amount
			head_pitch = sin(gait_phase) * 0.008
			head_yaw = sin(gait_phase * 0.5) * 0.010
		&"talk":
			talk_motion = sin(_action_time * 4.2) * 0.010
			head_pitch = sin(_action_time * 2.3) * 0.018
			head_yaw = sin(_action_time * 1.4) * 0.012
		&"present":
			talk_motion = sin(_action_time * 2.0) * 0.008
			torso_lean = -0.018
			head_pitch = -0.025 + sin(_action_time * 1.2) * 0.008
		&"happy":
			talk_motion = abs(sin(_action_time * 3.0)) * 0.012
			head_pitch = -0.012 + sin(_action_time * 2.0) * 0.014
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


func _apply(bone_name: String, pitch: float, roll: float) -> void:
	if not _bone_ids.has(bone_name):
		return

	var bone_id: int = _bone_ids[bone_name]
	var rest: Quaternion = _rest_rotations[bone_name]
	var offset := Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.FORWARD, roll)
	skeleton.set_bone_pose_rotation(bone_id, (rest * offset).normalized())


func get_cached_bone_count() -> int:
	return _bone_ids.size()
