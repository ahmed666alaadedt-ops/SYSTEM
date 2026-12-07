extends Node
class_name MayarIdleMotion

## Temporary procedural idle for the supplied 163-bone base.
## Authored AnimationPlayer clips always take priority.

@export var breathing_speed: float = 0.9
@export var breathing_amount: float = 0.006
@export var sway_speed: float = 0.42
@export var sway_amount: float = 0.004

var skeleton: Skeleton3D
var animation_player: AnimationPlayer

var _time := 0.0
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


func _process(delta: float) -> void:
	if skeleton == null or not is_instance_valid(skeleton):
		return

	# Never compete with authored clips (walk, talk, gestures, etc.).
	if is_instance_valid(animation_player) and animation_player.is_playing():
		return

	_time += delta
	var breath := sin(_time * breathing_speed) * breathing_amount
	var sway := sin(_time * sway_speed) * sway_amount

	_apply("spine01", breath * 0.10, sway * 0.12)
	_apply("spine02", breath * 0.18, sway * 0.20)
	_apply("spine03", breath * 0.25, sway * 0.28)
	_apply("spine04", breath * 0.30, sway * 0.12)
	_apply("spine05", breath * 0.17, -sway * 0.08)
	_apply("neck01", -breath * 0.04, -sway * 0.10)
	_apply("neck02", -breath * 0.03, -sway * 0.08)
	_apply("neck03", -breath * 0.02, -sway * 0.06)
	_apply("head", sin(_time * 0.31) * 0.002, sin(_time * 0.23) * 0.003)


func _apply(bone_name: String, pitch: float, roll: float) -> void:
	if not _bone_ids.has(bone_name):
		return

	var bone_id: int = _bone_ids[bone_name]
	var rest: Quaternion = _rest_rotations[bone_name]
	var offset := Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.FORWARD, roll)
	skeleton.set_bone_pose_rotation(bone_id, (rest * offset).normalized())


func get_cached_bone_count() -> int:
	return _bone_ids.size()
