extends Node
class_name MayarFacialMotion

## Bone-driven facial expression layer for Mayar's original 163-bone rig.
## Uses only facial bones verified in the imported GLB; no fake face geometry.

@export var blink_interval: float = 4.6
@export var blink_duration: float = 0.14
@export var blink_enabled: bool = true

var skeleton: Skeleton3D
var _time := 0.0
var _expression: StringName = &"neutral"
var _talking := false
var _eye_direction := Vector2.ZERO
var _bone_ids: Dictionary = {}
var _rest_rotations: Dictionary = {}

const FACIAL_BONES := [
	"jaw", "oris02", "oris01", "oris06.L", "oris07.L", "oris06.R", "oris07.R",
	"tongue00", "tongue01", "tongue02", "tongue03", "tongue04",
	"levator02.L", "levator03.L", "levator04.L", "levator05.L",
	"levator02.R", "levator03.R", "levator04.R", "levator05.R",
	"oris04.L", "oris03.L", "oris04.R", "oris03.R", "oris06", "oris05",
	"levator06.L", "levator06.R", "eye.L", "eye.R",
	"orbicularis03.L", "orbicularis04.L", "orbicularis03.R", "orbicularis04.R",
	"oculi02.L", "oculi01.L", "oculi02.R", "oculi01.R",
	"risorius02.L", "risorius03.L", "risorius02.R", "risorius03.R"
]


func _ready() -> void:
	if skeleton == null:
		push_warning("MayarFacialMotion: Skeleton3D reference was not assigned.")
		set_process(false)
		return
	for bone_name in FACIAL_BONES:
		var bone_id := skeleton.find_bone(bone_name)
		if bone_id >= 0:
			_bone_ids[bone_name] = bone_id
			_rest_rotations[bone_name] = skeleton.get_bone_pose_rotation(bone_id)
	if not _bone_ids.has("jaw") or not _bone_ids.has("eye.L") or not _bone_ids.has("eye.R"):
		push_error("MayarFacialMotion: required jaw/eye bones are missing; facial driver disabled.")
		set_process(false)
		return
	_process(0.0)


func set_expression(value: StringName) -> void:
	var normalized := String(value).to_lower()
	if normalized in ["happy", "laughing", "excited", "فرح", "سعيد", "مبتهج"]:
		_expression = &"happy"
	elif normalized in ["sad", "concerned", "worried", "حزين", "قلق", "قلقة"]:
		_expression = &"sad"
	elif normalized in ["surprised", "مندهش", "متفاجئ"]:
		_expression = &"surprised"
	elif normalized in ["serious", "غاضب", "جاد"]:
		_expression = &"serious"
	elif normalized in ["shy", "خجل", "خجول"]:
		_expression = &"shy"
	elif normalized in ["thinking", "تفكير", "يفكر"]:
		_expression = &"thinking"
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


func _process(delta: float) -> void:
	if skeleton == null or not is_instance_valid(skeleton):
		return
	_time += maxf(delta, 0.0)
	_apply_current_pose()


func _apply_current_pose() -> void:
	if skeleton == null or _bone_ids.is_empty():
		return
	var blink := 0.0
	if blink_enabled and blink_interval > 0.1 and blink_duration > 0.0:
		var blink_time := fposmod(_time, blink_interval)
		if blink_time < blink_duration:
			blink = sin(PI * blink_time / blink_duration)
	var speech_open := sin(_time * 9.0) * 0.5 + 0.5 if _talking else 0.0
	var pose: Dictionary = {}
	match _expression:
		&"happy":
			pose = {
				"risorius02.L": Vector3(0.0, 0.0, -0.12),
				"risorius03.L": Vector3(0.0, 0.0, -0.08),
				"risorius02.R": Vector3(0.0, 0.0, 0.12),
				"risorius03.R": Vector3(0.0, 0.0, 0.08),
				"levator06.L": Vector3(0.0, 0.0, -0.035),
				"levator06.R": Vector3(0.0, 0.0, 0.035)
			}
		&"sad":
			pose = {
				"levator02.L": Vector3(0.0, 0.0, 0.045),
				"levator03.L": Vector3(0.0, 0.0, 0.035),
				"levator02.R": Vector3(0.0, 0.0, -0.045),
				"levator03.R": Vector3(0.0, 0.0, -0.035),
				"oris01": Vector3(0.035, 0.0, 0.0)
			}
		&"surprised":
			pose = {"jaw": Vector3(0.18, 0.0, 0.0), "oris01": Vector3(0.045, 0.0, 0.0)}
		&"serious":
			pose = {
				"levator04.L": Vector3(0.0, 0.0, 0.025),
				"levator04.R": Vector3(0.0, 0.0, -0.025)
			}
		&"shy":
			pose = {
				"jaw": Vector3(0.018, 0.0, 0.0),
				"levator06.L": Vector3(0.0, 0.0, -0.02),
				"levator06.R": Vector3(0.0, 0.0, 0.02)
			}
		&"thinking":
			pose = {"jaw": Vector3(0.008, 0.0, 0.0)}
	if _talking:
		# Shape the mouth with the verified jaw and lip rings together. This keeps
		# speech from looking like a jaw-only hinge while preserving the imported
		# rest pose whenever talking is disabled.
		pose["jaw"] = Vector3(0.025 + speech_open * 0.055, 0.0, 0.0)
		pose["oris01"] = Vector3(speech_open * 0.018, 0.0, 0.0)
		pose["oris02"] = Vector3(-speech_open * 0.012, 0.0, 0.0)
		pose["oris06.L"] = Vector3(0.0, 0.0, -speech_open * 0.010)
		pose["oris07.L"] = Vector3(0.0, 0.0, -speech_open * 0.007)
		pose["oris06.R"] = Vector3(0.0, 0.0, speech_open * 0.010)
		pose["oris07.R"] = Vector3(0.0, 0.0, speech_open * 0.007)
	pose["eye.L"] = Vector3(-_eye_direction.y * 0.10, _eye_direction.x * 0.12, 0.0)
	pose["eye.R"] = Vector3(-_eye_direction.y * 0.10, _eye_direction.x * 0.12, 0.0)
	for side in ["L", "R"]:
		pose["orbicularis03." + side] = Vector3(blink * 0.20, 0.0, 0.0)
		pose["orbicularis04." + side] = Vector3(blink * 0.16, 0.0, 0.0)
		pose["oculi01." + side] = Vector3(blink * 0.10, 0.0, 0.0)
		pose["oculi02." + side] = Vector3(blink * 0.08, 0.0, 0.0)
	for bone_name in _bone_ids:
		var bone_id: int = _bone_ids[bone_name]
		var rest: Quaternion = _rest_rotations[bone_name]
		var angles: Vector3 = pose.get(bone_name, Vector3.ZERO)
		var offset := Quaternion(Vector3.RIGHT, angles.x) * Quaternion(Vector3.UP, angles.y) * Quaternion(Vector3.FORWARD, angles.z)
		skeleton.set_bone_pose_rotation(bone_id, (rest * offset).normalized())
