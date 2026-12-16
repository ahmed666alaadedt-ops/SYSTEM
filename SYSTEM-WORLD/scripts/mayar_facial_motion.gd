extends Node
class_name MayarFacialMotion

## Bone-driven facial motion restricted to controls with verified vertex weights
## in the supplied GLB. Rotation-only controls without weighted vertices are
## intentionally excluded because they cannot deform the visible face.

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
	"jaw", "oris01", "oris03.L", "oris03.R", "oris05",
	"oris07.L", "oris07.R",
	"levator05.L", "levator05.R", "levator06.L", "levator06.R",
	"eye.L", "eye.R",
	"orbicularis03.L", "orbicularis04.L",
	"orbicularis03.R", "orbicularis04.R",
	"oculi01.L", "oculi01.R",
	"risorius03.L", "risorius03.R"
]


var _initialized := false

func _ready() -> void:
	# Controllers can be attached before their Skeleton3D is resolved by a
	# streamed character. Do not schedule a one-frame null-binding warning:
	# bind_skeleton() is the single explicit initialization point for late binds.
	if is_instance_valid(skeleton):
		_initialize_driver()
	else:
		set_process(false)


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
		push_warning("MayarFacialMotion: Skeleton3D reference is still unavailable after scene attachment.")
		set_process(false)
		return
	if skeleton.get_bone_count() != 163:
		push_error("MayarFacialMotion: refusing non-163-bone skeleton.")
		set_process(false)
		return
	for bone_name in FACIAL_BONES:
		var bone_id := skeleton.find_bone(bone_name)
		if bone_id >= 0:
			_bone_ids[bone_name] = bone_id
			_rest_rotations[bone_name] = skeleton.get_bone_pose_rotation(bone_id)
	if not _bone_ids.has("jaw") or not _bone_ids.has("eye.L") or not _bone_ids.has("eye.R"):
		push_error("MayarFacialMotion: required weighted jaw/eye controls are missing; facial driver disabled.")
		set_process(false)
		return
	if _bone_ids.size() != FACIAL_BONES.size():
		push_warning("MayarFacialMotion: expected %d weighted facial controls, found %d." % [FACIAL_BONES.size(), _bone_ids.size()])
	_initialized = true
	set_process(true)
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
				"risorius03.L": Vector3(0.0, 0.0, -0.08),
				"risorius03.R": Vector3(0.0, 0.0, 0.08),
				"levator06.L": Vector3(0.0, 0.0, -0.035),
				"levator06.R": Vector3(0.0, 0.0, 0.035)
			}
		&"sad":
			pose = {
				"levator05.L": Vector3(0.0, 0.0, 0.045),
				"levator05.R": Vector3(0.0, 0.0, -0.045),
				"oris01": Vector3(0.035, 0.0, 0.0)
			}
		&"surprised":
			pose = {"jaw": Vector3(0.18, 0.0, 0.0), "oris01": Vector3(0.045, 0.0, 0.0)}
		&"serious":
			pose = {
				"levator05.L": Vector3(0.0, 0.0, 0.025),
				"levator05.R": Vector3(0.0, 0.0, -0.025)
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
		# Animate only jaw and lip controls that actually influence source vertices.
		pose["jaw"] = Vector3(0.025 + speech_open * 0.055, 0.0, 0.0)
		pose["oris01"] = Vector3(speech_open * 0.018, 0.0, 0.0)
		pose["oris07.L"] = Vector3(0.0, 0.0, -speech_open * 0.007)
		pose["oris07.R"] = Vector3(0.0, 0.0, speech_open * 0.007)
		pose["oris03.L"] = Vector3(0.0, 0.0, -speech_open * 0.006)
		pose["oris03.R"] = Vector3(0.0, 0.0, speech_open * 0.006)
	pose["eye.L"] = Vector3(-_eye_direction.y * 0.10, _eye_direction.x * 0.12, 0.0)
	pose["eye.R"] = Vector3(-_eye_direction.y * 0.10, _eye_direction.x * 0.12, 0.0)
	for side in ["L", "R"]:
		pose["orbicularis03." + side] = Vector3(blink * 0.20, 0.0, 0.0)
		pose["orbicularis04." + side] = Vector3(blink * 0.16, 0.0, 0.0)
		pose["oculi01." + side] = Vector3(blink * 0.10, 0.0, 0.0)
	for bone_name in _bone_ids:
		var bone_id: int = _bone_ids[bone_name]
		var rest: Quaternion = _rest_rotations[bone_name]
		var angles: Vector3 = pose.get(bone_name, Vector3.ZERO)
		var offset := Quaternion(Vector3.RIGHT, angles.x) * Quaternion(Vector3.UP, angles.y) * Quaternion(Vector3.FORWARD, angles.z)
		skeleton.set_bone_pose_rotation(bone_id, (rest * offset).normalized())
