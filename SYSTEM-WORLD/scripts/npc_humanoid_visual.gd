extends Node3D
class_name SystemNPCHumanoidVisual

## Procedural humanoid with a real Godot Skeleton3D hierarchy.
## Body pieces are attached to named bones so the full rig can be animated.
## Final production meshes can later replace these generated mesh pieces.

const WALK_FREQUENCY := 7.0
const WALK_SWING := 0.48

var skeleton: Skeleton3D
var bone_ids: Dictionary = {}
var attachments: Dictionary = {}
var outfit_meshes: Array[MeshInstance3D] = []
var body_root: Node3D
var walk_time := 0.0
var walking := false
var defending := false
var activity := "rest"
var outfit_material: StandardMaterial3D
var hair_attachment: BoneAttachment3D
var hair_nodes: Array[MeshInstance3D] = []
var hair_material: StandardMaterial3D
var hair_style := "short"
var age_detail_mesh_count := 0
var idle_blink_enabled := true
var blink_timer := 3.8
var blink_remaining := 0.0
var eye_meshes: Dictionary = {}
var eye_mesh_original_scales: Dictionary = {}
var eye_mesh_original_positions: Dictionary = {}
var current_expression := "neutral"
var mouth_mesh: MeshInstance3D
var left_brow_mesh: MeshInstance3D
var right_brow_mesh: MeshInstance3D
var mouth_base_scale := Vector3.ONE
var expression_mouth_multiplier := 1.0
var speech_mouth_open := 0.0
var eye_direction := Vector2.ZERO
var eye_direction_target := Vector2.ZERO
const EYE_GAZE_SMOOTHING := 11.0
const HEAD_GAZE_FOLLOW := 0.045
var head_look_rotation := Quaternion.IDENTITY

func _ready() -> void:
	_ensure_rig_initialized()


func _ensure_rig_initialized() -> void:
	if not is_instance_valid(skeleton):
		_build_rigged_body()

func configure(profile: Dictionary, palette_index: int = 0) -> void:
	_ensure_rig_initialized()
	name = "NPCVisual_" + str(profile.get("name", "Resident")).replace(" ", "_")
	activity = str(profile.get("state", "rest"))
	idle_blink_enabled = bool(profile.get("enable_idle_blink", true))
	blink_timer = randf_range(3.2, 5.4)
	blink_remaining = 0.0
	set_activity(activity)

	var age := float(profile.get("age", profile.get("age_years", 30.0)))
	var age_group := str(profile.get("age_group", ""))
	if age_group.is_empty():
		age_group = "child" if age < 18.0 else ("elder" if age >= 60.0 else "adult")
	var gender := str(profile.get("gender", "male")).to_lower()
	var width_scale := 1.0
	var height_scale := 1.0
	if gender in ["female", "woman", "girl", "أنثى", "بنت", "امرأة"]:
		width_scale = 0.96
	if age_group in ["child", "children", "طفل", "طفلة"]:
		width_scale *= 0.88
		height_scale = 0.76
	elif age_group in ["elder", "elderly", "senior", "مسن", "مسنة"]:
		height_scale = 0.94
	var body_type := str(profile.get("body_type", "average")).to_lower()
	match body_type:
		"slim", "thin", "نحيف":
			width_scale *= 0.88
		"athletic", "رياضي":
			width_scale *= 1.04
		"heavy", "overweight", "بدين", "سمين":
			width_scale *= 1.16
		"muscular", "strong", "قوي":
			width_scale *= 1.12
	body_root.scale = Vector3(width_scale, height_scale, width_scale)

	outfit_material = _material(_outfit_color(palette_index, str(profile.get("job", profile.get("occupation", "")))))
	for part in outfit_meshes:
		if is_instance_valid(part):
			part.material_override = outfit_material
	set_skin_tone(str(profile.get("skin_tone", "olive")))
	set_eye_color(str(profile.get("eye_color", "brown")))
	set_face_shape(str(profile.get("face_shape", "balanced")))
	set_hair_color(str(profile.get("hair_color", "black")))
	set_hair_style(str(profile.get("hair_style", "short")))
	_cache_eye_meshes()
	mouth_mesh = _find_mesh_by_name(self, "Mouth")
	left_brow_mesh = _find_mesh_by_name(self, "LeftEyebrow")
	right_brow_mesh = _find_mesh_by_name(self, "RightEyebrow")
	if is_instance_valid(mouth_mesh):
		mouth_base_scale = mouth_mesh.scale
	set_facial_expression("neutral")
	if age_group in ["elder", "elderly", "senior", "مسن", "مسنة"]:
		_apply_age_details()


func _apply_age_details() -> void:
	age_detail_mesh_count = 0
	var wrinkle_material := _material(Color8(118, 88, 72))
	for side in [-1.0, 1.0]:
		_add_box("head", "ElderUnderEyeWrinkle", Vector3(side * 0.075, 0.035, -0.176), Vector3(0.045, 0.004, 0.006), wrinkle_material)
		_add_box("head", "ElderSmileLine", Vector3(side * 0.105, -0.015, -0.16), Vector3(0.025, 0.004, 0.006), wrinkle_material)
	_add_box("head", "ElderForeheadWrinkle", Vector3(0.0, 0.175, -0.15), Vector3(0.13, 0.004, 0.006), wrinkle_material)
	age_detail_mesh_count = 5


func set_hair_color(color_id: String) -> void:
	_ensure_rig_initialized()
	var color := _hair_color_from_id(color_id)
	hair_material = _material(color)
	if attachments.has("head"):
		var head_attachment := attachments["head"] as BoneAttachment3D
		for child in head_attachment.get_children():
			if child is MeshInstance3D and ("HairCap" in child.name or "Eyebrow" in child.name or child.name.begins_with("RuntimeHair")):
				child.material_override = hair_material

func set_skin_tone(tone_id: String) -> void:
	_ensure_rig_initialized()
	var color := Color8(190, 143, 105)
	match tone_id.to_lower().strip_edges():
		"fair", "فاتح", "بيضاء":
			color = Color8(238, 205, 178)
		"olive", "قمحي", "حنطي":
			color = Color8(190, 143, 105)
		"tan", "أسمر", "برونزي":
			color = Color8(151, 101, 72)
		"dark", "داكن", "غامق":
			color = Color8(91, 59, 45)
	var material := _material(color)
	for bone_name in attachments.keys():
		var attachment := attachments[bone_name] as BoneAttachment3D
		for child in attachment.get_children():
			if child is MeshInstance3D:
				var part_name := str(child.name).to_lower()
				if part_name in ["face", "neck", "nose", "leftear", "rightear", "leftforearm", "rightforearm", "lefthand", "righthand"]:
					(child as MeshInstance3D).material_override = material


func set_eye_color(color_id: String) -> void:
	_ensure_rig_initialized()
	var color := Color8(104, 64, 35)
	match color_id.to_lower().strip_edges():
		"green", "أخضر":
			color = Color8(55, 125, 76)
		"gray", "رمادي":
			color = Color8(116, 132, 145)
		"hazel", "عسلي":
			color = Color8(151, 111, 54)
		"blue", "أزرق":
			color = Color8(45, 112, 174)
	var material := _material(color)
	var head := attachments.get("head") as BoneAttachment3D
	if not is_instance_valid(head):
		return
	for child in head.get_children():
		if child is MeshInstance3D and str(child.name).to_lower() in ["leftiris", "rightiris"]:
			(child as MeshInstance3D).material_override = material


func set_face_shape(shape_id: String) -> void:
	_ensure_rig_initialized()
	var face := _find_mesh_by_name(self, "Face")
	if face == null:
		return
	var dimensions := Vector3(0.38, 0.46, 0.35)
	match shape_id.to_lower():
		"sharp", "حاد":
			dimensions = Vector3(0.35, 0.48, 0.34)
		"soft", "ناعم":
			dimensions = Vector3(0.40, 0.46, 0.37)
		"wide", "عريض":
			dimensions = Vector3(0.43, 0.44, 0.35)
		"long", "طويل":
			dimensions = Vector3(0.36, 0.50, 0.35)
		"round", "مستدير":
			dimensions = Vector3(0.41, 0.44, 0.38)
		"heart", "قلبي":
			dimensions = Vector3(0.39, 0.47, 0.35)
	face.scale = dimensions


func _find_mesh_by_name(root: Node, target_name: String) -> MeshInstance3D:
	for child in root.get_children():
		if child is MeshInstance3D and str(child.name) == target_name:
			return child as MeshInstance3D
		var nested := _find_mesh_by_name(child, target_name)
		if nested != null:
			return nested
	return null


func _hair_color_from_id(color_id: String) -> Color:
	match color_id.to_lower().strip_edges():
		"black", "أسود", "اسود": return Color8(28, 22, 20)
		"brown", "بني": return Color8(92, 52, 30)
		"blonde", "yellow", "أشقر", "أصفر": return Color8(220, 184, 72)
		"white", "silver", "أبيض", "فضي": return Color8(215, 218, 220)
		"gray", "grey", "رمادي": return Color8(112, 119, 128)
		"red", "أحمر": return Color8(178, 35, 42)
		"blue", "أزرق": return Color8(35, 105, 220)
		"navy", "dark_blue", "أزرق داكن": return Color8(24, 45, 112)
		"cyan", "turquoise", "سماوي": return Color8(38, 190, 205)
		"purple", "violet", "بنفسجي": return Color8(132, 62, 190)
		"pink", "وردي": return Color8(230, 92, 158)
		"green", "أخضر": return Color8(45, 145, 82)
		"orange", "ginger", "برتقالي": return Color8(220, 104, 38)
		"gold", "ذهبي": return Color8(224, 176, 55)
		"magenta", "أرجواني": return Color8(190, 45, 160)
		_: return Color8(28, 22, 20)

func set_hair_style(style_id: String) -> void:
	_ensure_rig_initialized()
	var style := style_id.to_lower().strip_edges().replace("-", "_").replace(" ", "_")
	match style:
		"fade", "low_fade", "mid_fade", "high_fade", "taper_fade", "undercut", "محلوق_الجوانب": hair_style = "undercut"
		"buzz_cut", "crew_cut", "french_crop": hair_style = "short"
		"textured_crop", "quiff", "pompadour": hair_style = "spiky"
		"slick_back", "side_part": hair_style = "side_swept"
		"شعر_طويل", "شعر_طويل_مدرج", "شعر_ويفي_طويل", "شعر_مجعد_طويل", "long", "طويل", "very_long", "طويل_جدا": hair_style = "long"
		"شعر_متوسط", "medium", "متوسط": hair_style = "medium"
		"ذيل_حصان_رجالي", "ponytail", "pony_tail", "ذيل_حصان": hair_style = "ponytail"
		"كعكة_رجالية", "man_bun", "topknot", "مرفوع": hair_style = "topknot"
		"ضفائر_رجالية", "braided", "braid", "ضفيرة": hair_style = "braided"
		"medium", "متوسط": hair_style = "medium"
		"layered", "مدرج": hair_style = "layered"
		"curly", "مجعد", "كيرلي", "afro", "أفرو": hair_style = "curly"
		"braided", "braid", "ضفيرة", "مضفور": hair_style = "braided"
		"ponytail", "pony_tail", "ذيل_حصان": hair_style = "ponytail"
		"bun", "كعكة": hair_style = "bun"
		"topknot", "man_bun", "مرفوع": hair_style = "topknot"
		"bob", "بوب": hair_style = "bob"
		"pixie", "بيكسي": hair_style = "pixie"
		"spiky", "شائك": hair_style = "spiky"
		"side_swept", "جانبي": hair_style = "side_swept"
		"undercut", "محلوق_الجوانب": hair_style = "undercut"
		"dreadlocks", "دريدلوك": hair_style = "dreadlocks"
		"twin_tails", "ضفيرتان": hair_style = "twin_tails"
		_: hair_style = "short"
	if not is_instance_valid(hair_attachment):
		hair_attachment = _attachment_for_bone("head")
	for part in hair_nodes:
		if is_instance_valid(part):
			part.queue_free()
	hair_nodes.clear()
	if not is_instance_valid(hair_material):
		hair_material = _material(Color8(28, 22, 20))
	match hair_style:
		"long":
			_add_runtime_hair_capsule("RuntimeHairLongLeft", Vector3(-0.15, -0.03, 0.035), 0.035, 0.38)
			_add_runtime_hair_capsule("RuntimeHairLongRight", Vector3(0.15, -0.03, 0.035), 0.035, 0.38)
			_add_runtime_hair_capsule("RuntimeHairLongBack", Vector3(0.0, -0.03, 0.13), 0.045, 0.42)
		"medium", "bob", "layered":
			_add_runtime_hair_capsule("RuntimeHairMediumLeft", Vector3(-0.14, 0.08, 0.035), 0.035, 0.25)
			_add_runtime_hair_capsule("RuntimeHairMediumRight", Vector3(0.14, 0.08, 0.035), 0.035, 0.25)
		"curly":
			for x in [-0.13, -0.08, -0.025, 0.035, 0.09, 0.14]:
				_add_runtime_hair_sphere("RuntimeHairCurl", Vector3(x, 0.20, 0.02), Vector3(0.065, 0.065, 0.065))
		"braided", "dreadlocks":
			var braid_sides: Array = [-1.0]
			if hair_style == "dreadlocks":
				braid_sides = [-1.0, 1.0]
			for side in braid_sides:
				_add_runtime_hair_capsule("RuntimeHairBraid", Vector3(0.14 * side, 0.0, 0.05), 0.028, 0.38)
		"ponytail", "twin_tails":
			var sides: Array = [-1.0, 1.0] if hair_style == "twin_tails" else [0.0]
			for side in sides:
				_add_runtime_hair_capsule("RuntimeHairTail", Vector3(0.17 * side, -0.02, 0.16), 0.04, 0.38)
		"bun", "topknot":
			_add_runtime_hair_sphere("RuntimeHairBun", Vector3(0.0, 0.23, 0.13), Vector3(0.11, 0.12, 0.10))
		"spiky", "pixie", "undercut", "side_swept":
			_add_runtime_hair_capsule("RuntimeHairFringe", Vector3(0.0, 0.22, -0.05), 0.035, 0.20)

func _add_runtime_hair_sphere(piece_name: String, at: Vector3, dimensions: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var instance := MeshInstance3D.new()
	instance.name = piece_name
	instance.mesh = mesh
	instance.position = at
	instance.scale = dimensions
	instance.material_override = hair_material
	hair_attachment.add_child(instance)
	hair_nodes.append(instance)

func _add_runtime_hair_capsule(piece_name: String, at: Vector3, radius: float, height: float) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.name = piece_name
	instance.mesh = mesh
	instance.position = at
	instance.material_override = hair_material
	hair_attachment.add_child(instance)
	hair_nodes.append(instance)

func set_activity(value: String) -> void:
	activity = value
	var normalized := value.to_lower()
	walking = normalized in ["work", "eat", "socialize", "wander", "travel", "walk", "run", "running", "sprint", "evade"]
	defending = normalized in ["defend", "block", "protect", "call_for_help"]
	if not walking and not defending:
		_reset_pose()

func _process(delta: float) -> void:
	walk_time += delta * (WALK_FREQUENCY if walking else 1.7)
	var gaze_weight := 1.0 - exp(-EYE_GAZE_SMOOTHING * maxf(delta, 0.0))
	var next_gaze := eye_direction.lerp(eye_direction_target, gaze_weight)
	if not next_gaze.is_equal_approx(eye_direction):
		eye_direction = next_gaze
		_apply_eye_direction_pose()
	if idle_blink_enabled and is_visible_in_tree() and not eye_meshes.is_empty():
		if blink_remaining > 0.0:
			blink_remaining = maxf(0.0, blink_remaining - delta)
			if blink_remaining == 0.0:
				_set_eyes_closed(false)
		else:
			blink_timer -= delta
			if blink_timer <= 0.0:
				_set_eyes_closed(true)
				blink_remaining = 0.12
				blink_timer = randf_range(3.2, 5.4)
	if not is_instance_valid(skeleton):
		return
	var swing := sin(walk_time) * (WALK_SWING if walking else 0.018)
	if is_instance_valid(body_root):
		body_root.position.y = absf(sin(walk_time * 2.0)) * 0.025 if walking else sin(walk_time * 0.7) * 0.004
	_set_bone_rotation("pelvis", sin(walk_time) * 0.025 if walking else sin(walk_time * 0.5) * 0.004)
	_set_bone_rotation("left_thigh", swing)
	_set_bone_rotation("right_thigh", -swing)
	_set_bone_rotation("left_calf", maxf(0.0, -swing) * 0.85)
	_set_bone_rotation("right_calf", maxf(0.0, swing) * 0.85)
	_set_bone_rotation("left_foot", maxf(0.0, swing) * 0.22)
	_set_bone_rotation("right_foot", maxf(0.0, -swing) * 0.22)
	_set_bone_rotation("left_upper_arm", -swing * 0.68)
	_set_bone_rotation("right_upper_arm", swing * 0.68)
	_set_bone_rotation("left_forearm", -0.08 if walking else 0.0)
	_set_bone_rotation("right_forearm", -0.08 if walking else 0.0)
	_set_bone_rotation("spine", sin(walk_time * 0.5) * 0.018)
	_apply_head_gaze_pose(delta)
	if defending:
		_set_bone_rotation("left_upper_arm", -0.48)
		_set_bone_rotation("right_upper_arm", -0.48)
		_set_bone_rotation("left_forearm", -0.72)
		_set_bone_rotation("right_forearm", -0.72)

func _cache_eye_meshes() -> void:
	eye_meshes.clear()
	eye_mesh_original_scales.clear()
	eye_mesh_original_positions.clear()
	for eye_name in ["LeftEyeWhite", "RightEyeWhite", "LeftIris", "RightIris", "LeftPupil", "RightPupil"]:
		var eye := _find_mesh_by_name(self, eye_name)
		if eye != null:
			eye_meshes[eye_name] = eye
			eye_mesh_original_scales[eye_name] = eye.scale
			eye_mesh_original_positions[eye_name] = eye.position


func set_facial_expression(expression: String) -> void:
	current_expression = expression.to_lower()
	expression_mouth_multiplier = 1.0
	if is_instance_valid(mouth_mesh):
		mouth_mesh.rotation.z = 0.0
	if is_instance_valid(left_brow_mesh):
		left_brow_mesh.rotation.z = 0.0
	if is_instance_valid(right_brow_mesh):
		right_brow_mesh.rotation.z = 0.0
	match current_expression:
		"happy", "فرح", "سعيد":
			expression_mouth_multiplier = 1.65
			if is_instance_valid(left_brow_mesh):
				left_brow_mesh.rotation.z = -0.08
			if is_instance_valid(right_brow_mesh):
				right_brow_mesh.rotation.z = 0.08
		"sad", "حزين":
			expression_mouth_multiplier = 0.65
			if is_instance_valid(mouth_mesh):
				mouth_mesh.rotation.z = PI
		"angry", "غاضب", "serious", "جاد":
			expression_mouth_multiplier = 0.72
			if is_instance_valid(left_brow_mesh):
				left_brow_mesh.rotation.z = 0.18
			if is_instance_valid(right_brow_mesh):
				right_brow_mesh.rotation.z = -0.18
		"surprised", "مندهش":
			expression_mouth_multiplier = 2.2
	_apply_mouth_pose()


func set_viseme(viseme_id: String, weight: float = 1.0) -> void:
	set_viseme_weights({viseme_id: clampf(weight, 0.0, 1.0)})


func set_viseme_weights(weights: Dictionary) -> void:
	var aa := 0.0
	var ee := 0.0
	var oo := 0.0
	var uu := 0.0
	var dd := 0.0
	var th := 0.0
	var kk := 0.0
	var pp := 0.0
	for key in weights.keys():
		var name := str(key).strip_edges().to_lower()
		if name == "sil":
			continue
		if not name.begins_with("viseme_"):
			name = "viseme_" + name
		var value := clampf(float(weights[key]), 0.0, 1.0)
		match name:
			"viseme_aa": aa = value
			"viseme_e": ee = value
			"viseme_o": oo = value
			"viseme_u": uu = value
			"viseme_dd": dd = value
			"viseme_th": th = value
			"viseme_kk": kk = value
			"viseme_pp": pp = value
	speech_mouth_open = clampf(aa * 0.9 + ee * 0.38 + oo * 0.7 + uu * 0.58 + dd * 0.28 + th * 0.22 + kk * 0.3 - pp * 0.35, 0.0, 1.0)
	_apply_mouth_pose()


func clear_visemes() -> void:
	speech_mouth_open = 0.0
	_apply_mouth_pose()


func _apply_mouth_pose() -> void:
	if not is_instance_valid(mouth_mesh):
		return
	var mouth_open_scale := expression_mouth_multiplier
	if speech_mouth_open > 0.01:
		mouth_open_scale = maxf(expression_mouth_multiplier, 1.0 + speech_mouth_open * 1.6)
	mouth_mesh.scale = mouth_base_scale * Vector3(1.0, mouth_open_scale, 1.0)


func set_eye_direction(direction: Vector2) -> void:
	eye_direction_target = Vector2(clampf(direction.x, -1.0, 1.0), clampf(direction.y, -1.0, 1.0))


func _apply_head_gaze_pose(delta: float) -> void:
	if not bone_ids.has("head"):
		return
	var idle_pitch := sin(walk_time * 0.7) * 0.012
	var target_rotation := Quaternion(Vector3.UP, eye_direction.x * HEAD_GAZE_FOLLOW) * Quaternion(Vector3.RIGHT, idle_pitch - eye_direction.y * HEAD_GAZE_FOLLOW)
	var blend := 1.0 - exp(-8.0 * maxf(delta, 0.0))
	head_look_rotation = head_look_rotation.slerp(target_rotation, blend).normalized()
	skeleton.set_bone_pose_rotation(int(bone_ids["head"]), head_look_rotation)


func _apply_eye_direction_pose() -> void:
	var horizontal := eye_direction.x * 0.025
	var vertical := eye_direction.y * 0.018
	for eye_name in ["LeftIris", "RightIris", "LeftPupil", "RightPupil"]:
		if not eye_meshes.has(eye_name):
			continue
		var eye := eye_meshes[eye_name] as MeshInstance3D
		var origin: Vector3 = eye_mesh_original_positions.get(eye_name, eye.position)
		eye.position = origin + Vector3(horizontal, vertical, 0.0)




func _set_eyes_closed(closed: bool) -> void:
	for eye_name in eye_meshes.keys():
		var eye := eye_meshes[eye_name] as MeshInstance3D
		if not is_instance_valid(eye):
			continue
		var original: Vector3 = eye_mesh_original_scales.get(eye_name, eye.scale)
		var target := original
		if closed:
			target.y = original.y * 0.08
		eye.scale = target


func _reset_pose() -> void:
	if not is_instance_valid(skeleton):
		return
	for bone_name in bone_ids.keys():
		skeleton.set_bone_pose_rotation(int(bone_ids[bone_name]), Quaternion.IDENTITY)

func _set_bone_rotation(bone_name: String, angle: float) -> void:
	if not bone_ids.has(bone_name):
		return
	var index := int(bone_ids[bone_name])
	skeleton.set_bone_pose_rotation(index, Quaternion(Vector3.RIGHT, angle))

func _build_rigged_body() -> void:
	if is_instance_valid(skeleton):
		return
	body_root = Node3D.new()
	body_root.name = "BodyRoot"
	add_child(body_root)

	skeleton = Skeleton3D.new()
	skeleton.name = "HumanoidSkeleton"
	body_root.add_child(skeleton)
	_create_bone_hierarchy()
	_create_body_parts()

func _create_bone_hierarchy() -> void:
	_add_bone("root", "", Vector3.ZERO)
	_add_bone("pelvis", "root", Vector3(0, 0.91, 0))
	_add_bone("spine", "pelvis", Vector3(0, 0.17, 0))
	_add_bone("chest", "spine", Vector3(0, 0.34, 0))
	_add_bone("neck", "chest", Vector3(0, 0.34, 0))
	_add_bone("head", "neck", Vector3(0, 0.15, 0))

	_add_bone("left_clavicle", "chest", Vector3(-0.22, 0.22, 0))
	_add_bone("left_upper_arm", "left_clavicle", Vector3(-0.09, -0.02, 0))
	_add_bone("left_forearm", "left_upper_arm", Vector3(0, -0.31, 0))
	_add_bone("left_hand", "left_forearm", Vector3(0, -0.28, 0))
	_add_bone("right_clavicle", "chest", Vector3(0.22, 0.22, 0))
	_add_bone("right_upper_arm", "right_clavicle", Vector3(0.09, -0.02, 0))
	_add_bone("right_forearm", "right_upper_arm", Vector3(0, -0.31, 0))
	_add_bone("right_hand", "right_forearm", Vector3(0, -0.28, 0))

	_add_bone("left_thigh", "pelvis", Vector3(-0.12, -0.08, 0))
	_add_bone("left_calf", "left_thigh", Vector3(0, -0.39, 0))
	_add_bone("left_foot", "left_calf", Vector3(0, -0.38, -0.035))
	_add_bone("right_thigh", "pelvis", Vector3(0.12, -0.08, 0))
	_add_bone("right_calf", "right_thigh", Vector3(0, -0.39, 0))
	_add_bone("right_foot", "right_calf", Vector3(0, -0.38, -0.035))

func _add_bone(bone_name: String, parent_name: String, rest_position: Vector3) -> void:
	var index := skeleton.get_bone_count()
	skeleton.add_bone(bone_name)
	bone_ids[bone_name] = index
	if not parent_name.is_empty():
		skeleton.set_bone_parent(index, int(bone_ids[parent_name]))
	skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, rest_position))

func _create_body_parts() -> void:
	var skin := _material(Color(0.72, 0.49, 0.35))
	var hair := _material(Color(0.075, 0.045, 0.035))
	var cloth := _material(Color(0.12, 0.22, 0.34))
	var trim := _material(Color(0.72, 0.52, 0.22))
	var pants := _material(Color(0.075, 0.095, 0.13))
	var shoes := _material(Color(0.035, 0.04, 0.05))
	var eye_white := _material(Color8(238, 232, 218))
	var iris := _material(Color8(104, 64, 35))
	var pupil := _material(Color8(8, 7, 8))
	var mouth := _material(Color(0.25, 0.075, 0.065))

	_add_box("pelvis", "PelvisClothing", Vector3.ZERO, Vector3(0.39, 0.27, 0.25), pants, true)
	_add_capsule("spine", "Abdomen", Vector3(0, 0.14, 0), 0.19, 0.42, cloth, true)
	_add_box("chest", "ChestClothing", Vector3(0, 0.02, 0), Vector3(0.47, 0.40, 0.28), cloth, true)
	_add_box("chest", "ChestTrim", Vector3(0, -0.02, -0.146), Vector3(0.12, 0.32, 0.014), trim, true)
	_add_capsule("neck", "Neck", Vector3(0, 0.015, 0), 0.075, 0.19, skin)
	_add_sphere("head", "Face", Vector3(0, 0.065, 0), Vector3(0.38, 0.46, 0.35), skin)
	_add_sphere("head", "HairCap", Vector3(0, 0.19, 0.018), Vector3(0.395, 0.20, 0.37), hair)
	_add_sphere("head", "LeftEyeWhite", Vector3(-0.075, 0.075, -0.166), Vector3(0.047, 0.036, 0.018), eye_white)
	_add_sphere("head", "RightEyeWhite", Vector3(0.075, 0.075, -0.166), Vector3(0.047, 0.036, 0.018), eye_white)
	_add_sphere("head", "LeftIris", Vector3(-0.075, 0.075, -0.181), Vector3(0.022, 0.026, 0.012), iris)
	_add_sphere("head", "RightIris", Vector3(0.075, 0.075, -0.181), Vector3(0.022, 0.026, 0.012), iris)
	_add_sphere("head", "LeftPupil", Vector3(-0.075, 0.075, -0.191), Vector3(0.011, 0.016, 0.008), pupil)
	_add_sphere("head", "RightPupil", Vector3(0.075, 0.075, -0.191), Vector3(0.011, 0.016, 0.008), pupil)
	_add_box("head", "Nose", Vector3(0, 0.025, -0.184), Vector3(0.045, 0.075, 0.055), skin)
	_add_box("head", "LeftEyebrow", Vector3(-0.075, 0.135, -0.17), Vector3(0.075, 0.012, 0.018), hair)
	_add_box("head", "RightEyebrow", Vector3(0.075, 0.135, -0.17), Vector3(0.075, 0.012, 0.018), hair)
	_add_box("head", "Mouth", Vector3(0, -0.045, -0.174), Vector3(0.075, 0.014, 0.012), mouth)
	_add_sphere("head", "LeftEar", Vector3(-0.195, 0.055, 0), Vector3(0.075, 0.11, 0.075), skin)
	_add_sphere("head", "RightEar", Vector3(0.195, 0.055, 0), Vector3(0.075, 0.11, 0.075), skin)

	_add_capsule("left_upper_arm", "LeftSleeve", Vector3(0, -0.15, 0), 0.082, 0.34, cloth, true)
	_add_capsule("left_forearm", "LeftForearm", Vector3(0, -0.14, 0), 0.065, 0.31, skin)
	_add_capsule("left_hand", "LeftHand", Vector3(0, -0.045, 0), 0.052, 0.13, skin)
	_add_capsule("right_upper_arm", "RightSleeve", Vector3(0, -0.15, 0), 0.082, 0.34, cloth, true)
	_add_capsule("right_forearm", "RightForearm", Vector3(0, -0.14, 0), 0.065, 0.31, skin)
	_add_capsule("right_hand", "RightHand", Vector3(0, -0.045, 0), 0.052, 0.13, skin)

	_add_capsule("left_thigh", "LeftTrouserUpper", Vector3(0, -0.18, 0), 0.095, 0.39, pants, true)
	_add_capsule("left_calf", "LeftTrouserLower", Vector3(0, -0.18, 0), 0.078, 0.38, pants, true)
	_add_box("left_foot", "LeftBoot", Vector3(0, -0.015, -0.07), Vector3(0.16, 0.12, 0.27), shoes)
	_add_capsule("right_thigh", "RightTrouserUpper", Vector3(0, -0.18, 0), 0.095, 0.39, pants, true)
	_add_capsule("right_calf", "RightTrouserLower", Vector3(0, -0.18, 0), 0.078, 0.38, pants, true)
	_add_box("right_foot", "RightBoot", Vector3(0, -0.015, -0.07), Vector3(0.16, 0.12, 0.27), shoes)

func _attachment_for_bone(bone_name: String) -> BoneAttachment3D:
	if not is_instance_valid(skeleton):
		_ensure_rig_initialized()
	if attachments.has(bone_name):
		return attachments[bone_name]
	var attachment := BoneAttachment3D.new()
	attachment.name = bone_name.capitalize() + "Attachment"
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	attachments[bone_name] = attachment
	return attachment

func _add_box(bone_name: String, node_name: String, at: Vector3, dimensions: Vector3, mat: Material, is_clothing: bool = false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	_add_mesh(bone_name, node_name, mesh, at, mat, Vector3.ONE, is_clothing)

func _add_capsule(bone_name: String, node_name: String, at: Vector3, radius: float, height: float, mat: Material, is_clothing: bool = false) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	_add_mesh(bone_name, node_name, mesh, at, mat, Vector3.ONE, is_clothing)

func _add_sphere(bone_name: String, node_name: String, at: Vector3, dimensions: Vector3, mat: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	_add_mesh(bone_name, node_name, mesh, at, mat, dimensions)

func _add_mesh(bone_name: String, node_name: String, mesh: Mesh, at: Vector3, mat: Material, scale_value: Vector3 = Vector3.ONE, is_clothing: bool = false) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = at
	instance.scale = scale_value
	instance.material_override = mat
	_attachment_for_bone(bone_name).add_child(instance)
	if is_clothing:
		outfit_meshes.append(instance)

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	return mat

func get_skeleton_status() -> Dictionary:
	return {
		"has_skeleton": is_instance_valid(skeleton),
		"bone_count": skeleton.get_bone_count() if is_instance_valid(skeleton) else 0,
		"bones": bone_ids.keys(),
		"rig_type": "procedural_hierarchical_bone_attachments",
		"skinned_mesh_deformation": false,
		"eye_detail_count": eye_meshes.size(),
		"idle_blink_enabled": idle_blink_enabled,
		"hair_style": hair_style,
		"hair_mesh_count": hair_nodes.size(),
		"outfit_mesh_count": outfit_meshes.size(),
		"age_detail_mesh_count": age_detail_mesh_count,
		"current_expression": current_expression,
		"face_shape_scale": _find_mesh_by_name(self, "Face").scale if _find_mesh_by_name(self, "Face") != null else Vector3.ONE
	}

func _outfit_color(index: int, occupation: String) -> Color:
	match occupation.to_lower():
		"doctor", "nurse", "طبيبة", "طبيب": return Color(0.78, 0.82, 0.86)
		"guard", "حارس": return Color(0.12, 0.18, 0.27)
		"farmer", "مزارعة": return Color(0.20, 0.34, 0.18)
		"cook", "خباز": return Color(0.48, 0.29, 0.15)
		"shopkeeper", "تاجرة": return Color(0.34, 0.16, 0.28)
		"builder", "mechanic", "نجار": return Color(0.38, 0.25, 0.13)
		"teacher", "accountant", "engineer": return Color(0.16, 0.25, 0.38)
		"driver": return Color(0.18, 0.32, 0.34)
		_: return Color.from_hsv(fposmod(float(index) * 0.137, 1.0), 0.48, 0.68)
