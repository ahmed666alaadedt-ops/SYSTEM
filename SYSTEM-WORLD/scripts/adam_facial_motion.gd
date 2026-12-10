extends Node
class_name AdamFacialMotion

## Lightweight facial layer for Adam's original 163-bone rig.
## The source GLB has weighted head, jaw, and eye controls, but no brow/lip
## blendshapes. This driver provides natural blinking, gaze, and jaw motion;
## it does not claim phoneme-accurate lip sync.

@export var blink_interval: float = 4.4
@export var blink_duration: float = 0.14
@export var blink_enabled: bool = true

var skeleton: Skeleton3D
var _time := 0.0
var _expression: StringName = &"neutral"
var _talking := false
var _eye_direction := Vector2.ZERO
var _bone_ids: Dictionary = {}
var _rest_rotations: Dictionary = {}
var _rest_scales: Dictionary = {}

const FACIAL_BONES := ["head", "jaw", "eye.L", "eye.R"]


func _ready() -> void:
	if not is_instance_valid(skeleton):
		push_warning("AdamFacialMotion: Skeleton3D reference was not assigned.")
		set_process(false)
		return
	for bone_name in FACIAL_BONES:
		var bone_id := skeleton.find_bone(bone_name)
		if bone_id >= 0:
			_bone_ids[bone_name] = bone_id
			_rest_rotations[bone_name] = skeleton.get_bone_pose_rotation(bone_id)
			_rest_scales[bone_name] = skeleton.get_bone_pose_scale(bone_id)
	if not _bone_ids.has("jaw") or not _bone_ids.has("eye.L") or not _bone_ids.has("eye.R"):
		push_error("AdamFacialMotion: required weighted jaw/eye controls are missing.")
		set_process(false)
		return
	set_process_priority(200)
	set_process(true)
	_apply_current_pose()


func set_expression(value: StringName) -> void:
	var normalized := String(value).to_lower()
	if normalized in ["happy", "فرح", "سعيد"]:
		_expression = &"happy"
	elif normalized in ["sad", "حزين"]:
		_expression = &"sad"
	elif normalized in ["surprised", "مندهش"]:
		_expression = &"surprised"
	elif normalized in ["serious", "angry", "غاضب", "جاد"]:
		_expression = &"serious"
	else:
		_expression = &"neutral"
	_apply_current_pose()


func set_talking(enabled: bool) -> void:
	_talking = enabled


func set_eye_direction(direction: Vector2) -> void:
	_eye_direction = Vector2(clampf(direction.x, -1.0, 1.0), clampf(direction.y, -1.0, 1.0))


func get_cached_face_bone_count() -> int:
	return _bone_ids.size()


func get_expression() -> StringName:
	return _expression


func is_talking() -> bool:
	return _talking


func get_eye_direction() -> Vector2:
	return _eye_direction


func _process(delta: float) -> void:
	if not is_instance_valid(skeleton):
		set_process(false)
		return
	_time += maxf(delta, 0.0)
	_apply_current_pose()


func _apply_current_pose() -> void:
	if not is_instance_valid(skeleton) or _bone_ids.is_empty():
		return
	var blink := 0.0
	if blink_enabled and blink_interval > 0.1 and blink_duration > 0.0:
		var blink_time := fposmod(_time, blink_interval)
		if blink_time < blink_duration:
			blink = sin(PI * blink_time / blink_duration)

	var jaw_pitch := 0.0
	match _expression:
		&"happy":
			jaw_pitch = -0.012
		&"sad":
			jaw_pitch = 0.018
		&"surprised":
			jaw_pitch = -0.10
		&"serious":
			jaw_pitch = 0.012
	if _talking:
		jaw_pitch += 0.025 + sin(_time * 8.4) * 0.045
	var jaw_id: int = _bone_ids["jaw"]
	var jaw_rest: Quaternion = _rest_rotations["jaw"]
	skeleton.set_bone_pose_rotation(jaw_id, (jaw_rest * Quaternion(Vector3.RIGHT, jaw_pitch)).normalized())

	var yaw := _eye_direction.x * 0.16
	var pitch := -_eye_direction.y * 0.12
	for side in ["L", "R"]:
		var eye_name: String = "eye." + str(side)
		var eye_id: int = _bone_ids[eye_name]
		var eye_rest: Quaternion = _rest_rotations[eye_name]
		var eye_scale: Vector3 = _rest_scales[eye_name]
		var gaze_rotation := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, pitch)
		skeleton.set_bone_pose_rotation(eye_id, (eye_rest * gaze_rotation).normalized())
		skeleton.set_bone_pose_scale(eye_id, eye_scale * Vector3(1.0, maxf(0.12, 1.0 - blink * 0.88), 1.0))
