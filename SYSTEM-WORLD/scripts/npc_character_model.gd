extends Node3D
class_name SystemNPCCharacterModel

## Loads generated rigged GLB characters when available.
## Keeps the procedural Godot model as a safe fallback.

const FALLBACK_VISUAL = preload("res://scripts/npc_humanoid_visual.gd")
const MALE_MODEL_PATH := "res://assets/characters/SYSTEM_Humanoid_Male.glb"
const FEMALE_MODEL_PATH := "res://assets/characters/SYSTEM_Humanoid_Female.glb"
const ELDER_MALE_MODEL_PATH := "res://assets/characters/SYSTEM_Humanoid_Elder_Male.glb"
const ELDER_FEMALE_MODEL_PATH := "res://assets/characters/SYSTEM_Humanoid_Elder_Female.glb"
const CHILD_MALE_MODEL_PATH := "res://assets/characters/SYSTEM_Humanoid_Child_Male.glb"
const CHILD_FEMALE_MODEL_PATH := "res://assets/characters/SYSTEM_Humanoid_Child_Female.glb"

var imported_model: Node3D
var fallback_model: Node3D
var animation_player: AnimationPlayer
var current_activity := "idle"
var selected_model_path := ""
var appearance_profile: Dictionary = {}
var age_group := "adult"
var body_type := "average"
var height_type := "average"
var hair_style := "short"
var hairstyle_attachment: BoneAttachment3D
var hairstyle_mesh_count := 0
var face_attachment: BoneAttachment3D
var outfit_attachment: Node3D
var face_detail_mesh_count := 0
var job_accessory_mesh_count := 0
var is_player_character := false
var idle_blink_enabled := false
var uses_cinematic_assistant_asset := false
var requires_dedicated_model := false
var _blink_timer := 3.8
var _blink_remaining := 0.0
var _current_expression := "neutral"
var _speech_jaw_open := 0.0
var _eye_direction := Vector2.ZERO
var _eye_direction_target := Vector2.ZERO
var _head_gaze_applied_offset := Quaternion.IDENTITY
const EYE_GAZE_SMOOTHING := 11.0
const HEAD_GAZE_FOLLOW := 0.035
const HEAD_GAZE_SMOOTHING := 8.0
var _uses_jaw_speech_fallback := false

func configure(profile: Dictionary, palette_index: int = 0) -> void:
	name = "NPCCharacter_" + str(profile.get("name", "Resident")).replace(" ", "_")
	appearance_profile = profile.duplicate(true)
	is_player_character = bool(profile.get("is_player_character", false))
	idle_blink_enabled = bool(profile.get("enable_idle_blink", false))
	_blink_timer = randf_range(3.2, 5.4)
	hair_style = _normalize_hair_style(str(profile.get("hair_style", "short")))
	var gender_text := str(profile.get("gender", profile.get("appearance", ""))).to_lower()
	var is_female := gender_text in ["female", "woman", "girl", "أنثى", "بنت", "امرأة"]
	if gender_text.is_empty():
		is_female = (palette_index % 2) == 1
	var age_value := float(profile.get("age", 30.0))
	age_group = str(profile.get("age_group", "")).to_lower()
	if age_group.is_empty():
		age_group = "child" if age_value < 18.0 else ("elder" if age_value >= 65.0 else "adult")
	if age_group in ["طفل", "طفلة", "child", "children"]:
		age_group = "child"
	elif age_group in ["elder", "elders", "كبير السن", "مسن", "مسنة", "elderly", "senior", "older_adult"]:
		age_group = "elder"
	else:
		age_group = "adult"
	appearance_profile["age_group"] = age_group
	var requested_role := str(appearance_profile.get("job", appearance_profile.get("occupation", ""))).to_lower().strip_edges()
	var restricted_roles := [
		"police", "policeman", "police_officer", "guard", "security",
		"monitor", "supervisor", "administrator", "admin", "soldier", "military",
		"شرطة", "شرطي", "حارس", "مراقب", "مشرف", "إداري", "عسكري"
	]
	if restricted_roles.has(requested_role):
		appearance_profile["job"] = "civilian"
		appearance_profile["occupation"] = "civilian"
	if age_group == "child":
		# Keep the civilian-only rule consistent in both imported and fallback models.
		appearance_profile["job"] = "civilian"
		appearance_profile["occupation"] = "civilian"
	if age_group == "child":
		selected_model_path = CHILD_FEMALE_MODEL_PATH if is_female else CHILD_MALE_MODEL_PATH
	elif age_group == "elder":
		selected_model_path = ELDER_FEMALE_MODEL_PATH if is_female else ELDER_MALE_MODEL_PATH
	else:
		selected_model_path = FEMALE_MODEL_PATH if is_female else MALE_MODEL_PATH
	var standard_model_path := selected_model_path
	var requested_model_path := str(profile.get("model_path", "")).strip_edges()
	var requested_mobile_path := str(profile.get("model_path_mobile", "")).strip_edges()
	if OS.has_feature("mobile") and not requested_mobile_path.is_empty():
		requested_model_path = requested_mobile_path
	requires_dedicated_model = bool(profile.get("require_dedicated_model", false)) or requested_role.contains("hunter_guild_leader") or requested_role.contains("hunter_association_leader") or requested_role.contains("power_tower_leader")
	if requires_dedicated_model:
		if not requested_model_path.begins_with("res://assets/characters/assistants/"):
			push_error("SYSTEM assistant: dedicated Mayar/Adam GLB path is required; generic NPC substitution is blocked.")
			selected_model_path = ""
			return
		if not FileAccess.file_exists(requested_model_path):
			push_error("SYSTEM assistant: dedicated GLB is missing; generic NPC substitution is blocked: " + requested_model_path)
			selected_model_path = requested_model_path
			return
		selected_model_path = requested_model_path
	elif requested_model_path.begins_with("res://"):
		if ResourceLoader.exists(requested_model_path) or FileAccess.file_exists(requested_model_path):
			selected_model_path = requested_model_path
		else:
			push_warning("SYSTEM NPC: requested cinematic assistant model is missing; using the standard rigged model: " + requested_model_path)
	body_type = str(profile.get("body_type", profile.get("body", "average"))).to_lower()
	height_type = str(profile.get("height_type", "average")).to_lower()
	uses_cinematic_assistant_asset = selected_model_path.contains("/assistants/")
	if _load_imported_model(selected_model_path):
		var role := str(appearance_profile.get("job", appearance_profile.get("occupation", ""))).to_lower()
		var world_value := str(profile.get("world_id", profile.get("world", "modern"))).to_lower()
		var outfit_id := "modern"
		if world_value in ["historical", "history", "التاريخي", "تاريخي"]:
			outfit_id = "historical"
		elif world_value in ["fantasy", "mythic", "mythology", "الأسطوري", "الخيالي"]:
			outfit_id = "mythic"
		elif world_value in ["greed_island", "greed island", "جزيرة الطمع"]:
			outfit_id = "greed_island"
		# Children are civilian/family residents only. Never dress them as
		# guards, soldiers, hunters, guild fighters, or combat-capable nobles.
		if age_group == "child":
			outfit_id = "civilian"
		elif "guard" in role or "soldier" in role or "police" in role or "حارس" in role:
			outfit_id = "guard"
		elif "power_tower_leader" in role or "قائد برج القوة" in role:
			outfit_id = "power_staff"
		elif "hunter_guild_leader" in role or "hunter_association_leader" in role or "قائدة جمعية الصيادين" in role:
			outfit_id = "hunter_staff"
		elif "hunter" in role or "guild" in role or "صياد" in role:
			outfit_id = "hunter"
		elif "noble" in role or "royal" in role or "نبيل" in role:
			outfit_id = "royal"
		appearance_profile["resolved_outfit_id"] = outfit_id
		if uses_cinematic_assistant_asset:
			# The Ara3D GLB already contains authored skin, eye, hair, clothing
			# and face morphs. Preserve its PBR materials and add leader insignia
			# as lightweight bone-attached geometry.
			var cinematic_skeleton := _find_skeleton(imported_model)
			if is_instance_valid(cinematic_skeleton):
				_apply_profession_accessories(cinematic_skeleton)
		else:
			set_appearance(palette_index)
			set_outfit(outfit_id, palette_index)
		return
	if requires_dedicated_model:
		push_error("SYSTEM assistant: dedicated GLB failed to load; refusing generic NPC fallback: " + selected_model_path)
		return
	if uses_cinematic_assistant_asset and selected_model_path != standard_model_path:
		# Ordinary NPCs may retry the standard rig. Named assistants never enter
		# this path: their identity must not silently become a generic NPC.
		selected_model_path = standard_model_path
		uses_cinematic_assistant_asset = false
		if _load_imported_model(selected_model_path):
			set_appearance(palette_index)
			set_outfit("modern", palette_index)
			return
	uses_cinematic_assistant_asset = false
	_build_fallback(appearance_profile, palette_index)

func _load_imported_model(path: String) -> bool:
	# GLB files may be present on disk before Godot has registered their imported
	# resource metadata in a headless/runtime-only launch. Check the source file
	# directly, then let load() resolve the imported PackedScene.
	if not FileAccess.file_exists(path):
		return false
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("SYSTEM NPC: GLB scene could not be loaded: " + path)
		return false
	imported_model = packed.instantiate() as Node3D
	if imported_model == null:
		push_warning("SYSTEM NPC: GLB root is not Node3D: " + path)
		return false
	imported_model.name = "RiggedGLBCharacter"
	var width_scale := 1.0
	var depth_scale := 1.0
	if body_type in ["slim", "thin", "lean", "نحيف", "ضعيف"]:
		width_scale = 0.84
		depth_scale = 0.90
	elif body_type in ["heavy", "overweight", "بدين", "سمين"]:
		width_scale = 1.18
		depth_scale = 1.14
	elif body_type in ["athletic", "رياضي"]:
		width_scale = 1.06
		depth_scale = 1.02
	elif body_type in ["muscular", "strong", "قوي", "ضخم العضلات"]:
		width_scale = 1.14
		depth_scale = 1.08
	var stature := 1.0
	if height_type in ["short", "قصير", "قصيرة"]:
		stature = 0.92
	elif height_type in ["tall", "طويل", "طويلة"]:
		stature = 1.08
	imported_model.scale = Vector3(width_scale, stature, depth_scale)
	# Some exported GLBs contain empty MeshInstance3D placeholders. Give those
	# nodes a valid zero-surface mesh before entering the scene tree so the
	# rendering server never receives a null mesh handle.
	_sanitize_empty_mesh_instances(imported_model)
	add_child(imported_model)
	animation_player = _find_animation_player(imported_model)
	set_activity(current_activity)
	return true

func _build_fallback(profile: Dictionary, palette_index: int) -> void:
	fallback_model = FALLBACK_VISUAL.new()
	fallback_model.name = "ProceduralFallbackCharacter"
	add_child(fallback_model)
	if fallback_model.has_method("configure"):
		fallback_model.call("configure", profile, palette_index)

func _find_animation_player(root: Node) -> AnimationPlayer:
	for child in root.get_children():
		if child is AnimationPlayer:
			return child as AnimationPlayer
		var nested := _find_animation_player(child)
		if nested != null:
			return nested
	return null

var is_defending := false

func set_activity(value: String) -> void:
	var requested_activity := value.to_lower()
	var combat_activities := ["attack", "combat", "fight", "battle", "قتال", "هجوم", "معركة"]
	# Civilian NPCs never initiate offensive combat, regardless of age.
	if requested_activity in combat_activities and not is_player_character:
		current_activity = "idle"
		is_defending = false
		_apply_activity_animation("idle")
		return
	current_activity = value
	is_defending = requested_activity in ["defend", "evade", "call_for_help"]
	_apply_activity_animation(value)

## Called by the threat-response system after any civilian NPC is attacked.
## Adults adopt a defensive stance; minors evade toward safety. No NPC counterattacks.
func respond_to_attack() -> bool:
	is_defending = true
	if age_group == "child":
		current_activity = "evade"
		_apply_activity_animation("evade")
	else:
		current_activity = "defend"
		_apply_activity_animation("defend")
	return true

func _apply_activity_animation(value: String) -> void:
	if is_instance_valid(fallback_model):
		fallback_model.call("set_activity", value)
		return
	if not is_instance_valid(animation_player):
		return
	var requested := value.to_lower()
	var candidates: Array[String] = ["Idle_Breathing", "Idle"]
	if requested in ["run", "sprint", "running", "evade"]:
		candidates = ["Run_Cycle", "Run", "Running"]
		# Most NPC rigs ship an idle/walk/emote set rather than a dedicated run.
		# Any run/evade request must still visibly locomote instead of idling.
		candidates.append_array(["Walk_Cycle", "Walk", "Walking"])
	elif requested in ["walk", "work", "eat", "socialize", "wander", "travel"]:
		candidates = ["Walk_Cycle", "Walk", "Walking"]
	elif requested in ["defend", "block", "protect"]:
		candidates = ["Block_Animation", "Block"]
	elif requested in ["talk", "talking", "speak", "present", "يتكلم"]:
		candidates = ["talk_gestures", "Talk_with_gestures", "Talk with gestures", "talk"]
	elif requested in ["jump", "leap"]:
		candidates = ["Jump_Animation", "Jump"]
	elif requested in ["attack", "combat", "fight"]:
		candidates = ["Attack_Animation", "Attack"]
	var available := animation_player.get_animation_list()
	var selected_clip := _find_activity_animation_clip(candidates, available)
	if selected_clip.is_empty() and requested not in ["attack", "combat", "fight"]:
		# Imported exporters often prefix clips with an armature or take name.
		# Only use a safe idle clip as a last resort; never pick the first clip.
		selected_clip = _find_activity_animation_clip(["idle"], available)
	if selected_clip.is_empty():
		push_warning("SYSTEM NPC: no safe animation clip for activity " + value)
		return
	# Population managers can request the same activity every update. Preserve
	# playback position rather than restarting the clip each time.
	if animation_player.current_animation == selected_clip and animation_player.is_playing():
		return
	animation_player.play(selected_clip)


func _find_activity_animation_clip(candidates: Array[String], available: PackedStringArray) -> String:
	for candidate in candidates:
		for animation_name in available:
			if str(animation_name).to_lower() == candidate.to_lower():
				return str(animation_name)
	for candidate in candidates:
		var normalized_candidate := candidate.to_lower().replace("_", "").replace(" ", "")
		for animation_name in available:
			var normalized_name := str(animation_name).to_lower().replace("_", "").replace(" ", "")
			if normalized_name.contains(normalized_candidate):
				return str(animation_name)
	return ""

func set_appearance(variant_index: int = 0) -> void:
	if not is_instance_valid(imported_model):
		return
	var skin_tones := [
		Color8(232, 190, 154), Color8(190, 133, 96),
		Color8(139, 91, 66), Color8(104, 70, 56)
	]
	var hair_tones := [
		Color8(35, 22, 17), Color8(72, 43, 25),
		Color8(116, 83, 48), Color8(35, 39, 48)
	]
	var skin_color: Color = skin_tones[posmod(variant_index, skin_tones.size())]
	var hair_color: Color = hair_tones[posmod(variant_index, hair_tones.size())]
	match str(appearance_profile.get("skin_tone", "")).to_lower():
		"fair", "فاتح", "بيضاء":
			skin_color = Color8(238, 205, 178)
		"olive", "قمحي", "حنطي":
			skin_color = Color8(190, 143, 105)
		"tan", "أسمر", "برونزي":
			skin_color = Color8(151, 101, 72)
		"dark", "داكن", "غامق":
			skin_color = Color8(91, 59, 45)
	hair_color = _resolve_hair_color(str(appearance_profile.get("hair_color", "black")))
	var eye_color := Color8(45, 112, 174)
	match str(appearance_profile.get("eye_color", "")).to_lower():
		"brown", "بني":
			eye_color = Color8(104, 64, 35)
		"green", "أخضر":
			eye_color = Color8(55, 125, 76)
		"gray", "رمادي":
			eye_color = Color8(116, 132, 145)
		"hazel", "عسلي":
			eye_color = Color8(151, 111, 54)
		"blue", "أزرق":
			eye_color = Color8(45, 112, 174)
	var face_shape := str(appearance_profile.get("face_shape", appearance_profile.get("face", ""))).to_lower()
	if face_shape.is_empty():
		var face_variants := ["balanced", "sharp", "soft", "wide", "long", "round", "heart"]
		face_shape = face_variants[posmod(variant_index, face_variants.size())]
	set_face_shape(face_shape)
	var lip_color := Color8(150, 78, 75)
	var sclera_color := Color8(238, 232, 218)
	for node in _collect_mesh_nodes(imported_model):
		var mesh_node := node as MeshInstance3D
		var part_name := mesh_node.name.to_lower()
		var is_skin := "body" in part_name or "faceskin" in part_name or "hands" in part_name or "nose" in part_name or "ear" in part_name or "cheek" in part_name or "palm" in part_name or "finger" in part_name or "upperarm" in part_name or "forearm" in part_name or "thigh" in part_name or "calf" in part_name or "foot" in part_name or "jaw" in part_name
		var is_hair := "hair" in part_name or "brow" in part_name or "eyebrow" in part_name or "beard" in part_name or "mustache" in part_name
		var is_iris := "iris" in part_name
		var is_pupil := "pupil" in part_name
		var is_sclera := "eyewhite" in part_name or "sclera" in part_name or "eyeleft" in part_name or "eyeright" in part_name or part_name.ends_with("_eyes")
		var is_lip := "lip" in part_name or "mouth" in part_name
		var is_highlight := "highlight" in part_name or "catchlight" in part_name
		if is_skin or is_hair or is_iris or is_pupil or is_sclera or is_lip or is_highlight:
			# Duplicate the imported surface material instead of replacing it with a
			# flat material. This preserves authored texture maps and PBR settings.
			var material := _duplicate_surface_material(mesh_node)
			if is_skin:
				material.albedo_color = skin_color
				material.roughness = 0.62
				material.subsurf_scatter_enabled = true
				material.subsurf_scatter_strength = 0.16
				material.clearcoat_enabled = false
			elif is_hair:
				material.albedo_color = hair_color
				material.roughness = 0.42
				material.clearcoat_enabled = true
				material.clearcoat = 0.12
			elif is_iris:
				material.albedo_color = eye_color
				material.roughness = 0.16
				material.clearcoat_enabled = true
				material.clearcoat = 0.32
			elif is_pupil:
				material.albedo_color = Color8(8, 7, 8)
				material.roughness = 0.12
			elif is_sclera:
				material.albedo_color = sclera_color
				material.roughness = 0.24
			elif is_lip:
				material.albedo_color = lip_color
				material.roughness = 0.38
			else:
				material.albedo_color = Color8(255, 248, 232)
				material.roughness = 0.18
			mesh_node.material_override = material
	var hair_rig := _find_skeleton(imported_model)
	if is_instance_valid(hair_rig):
		_apply_hair_style(hair_rig, hair_color)
		_apply_face_details(hair_rig, skin_color)
		_apply_profession_accessories(hair_rig)

func _make_bone_attachment(skeleton: Skeleton3D, bone: String, attachment_name: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	attachment.name = attachment_name
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	return attachment


func _apply_face_details(skeleton: Skeleton3D, skin_color: Color) -> void:
	if is_instance_valid(face_attachment):
		face_attachment.queue_free()
	face_detail_mesh_count = 0
	face_attachment = _make_bone_attachment(skeleton, "head", "RuntimeFaceDetails")
	var dark := StandardMaterial3D.new()
	dark.albedo_color = _resolve_hair_color(str(appearance_profile.get("hair_color", "black")))
	dark.roughness = 0.48
	var skin := StandardMaterial3D.new()
	skin.albedo_color = skin_color
	skin.roughness = 0.64
	skin.subsurf_scatter_enabled = true
	skin.subsurf_scatter_strength = 0.12
	var shape := str(appearance_profile.get("face_shape", "balanced")).to_lower()
	var brow_height := 0.135
	if shape in ["wide", "عريض"]:
		brow_height = 0.125
	elif shape in ["sharp", "حاد"]:
		brow_height = 0.145
	_add_face_capsule("LeftBrowRidge", Vector3(-0.078, brow_height, -0.132), Vector3(-0.018, brow_height + 0.008, -0.14), 0.008, dark)
	_add_face_capsule("RightBrowRidge", Vector3(0.018, brow_height + 0.008, -0.14), Vector3(0.078, brow_height, -0.132), 0.008, dark)
	var cheek_size := Vector3(0.045, 0.032, 0.018)
	if shape in ["soft", "ناعم", "round", "مستدير"]:
		cheek_size = Vector3(0.05, 0.038, 0.02)
	elif shape in ["sharp", "حاد"]:
		cheek_size = Vector3(0.038, 0.027, 0.017)
	_add_face_sphere("LeftCheekContour", Vector3(-0.09, -0.005, -0.105), cheek_size, skin)
	_add_face_sphere("RightCheekContour", Vector3(0.09, -0.005, -0.105), cheek_size, skin)
	if age_group == "elder":
		for side in [-1.0, 1.0]:
			_add_face_capsule("AgeSmileLine", Vector3(side * 0.055, -0.015, -0.132), Vector3(side * 0.09, -0.045, -0.115), 0.0035, dark)
			_add_face_capsule("ForeheadWrinkle", Vector3(-0.045, 0.17, -0.105), Vector3(0.045, 0.17, -0.105), 0.003, dark)
	face_detail_mesh_count = face_attachment.get_child_count()


func _apply_profession_accessories(skeleton: Skeleton3D) -> void:
	if is_instance_valid(outfit_attachment):
		outfit_attachment.queue_free()
	job_accessory_mesh_count = 0
	var torso_bone := ""
	for candidate in ["chest", "spine3", "spine2", "spine1", "spine", "Chest", "Spine2", "Spine1"]:
		if skeleton.find_bone(candidate) >= 0:
			torso_bone = candidate
			break
	if not torso_bone.is_empty():
		outfit_attachment = _make_bone_attachment(skeleton, torso_bone, "ProfessionAccessories")
	else:
		# Some cinematic Ara3D exports expose facial bones but omit conventional
		# chest/spine names. Keep the leader insignia visible by attaching it to
		# the imported model root rather than silently dropping all profession marks.
		outfit_attachment = Node3D.new()
		outfit_attachment.name = "ProfessionAccessories"
		if is_instance_valid(imported_model):
			imported_model.add_child(outfit_attachment)
		else:
			return
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color8(188, 145, 65)
	gold.metallic = 0.42
	gold.roughness = 0.32
	gold.clearcoat_enabled = true
	gold.clearcoat = 0.18
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color8(30, 40, 52)
	dark.roughness = 0.62
	var cyan := StandardMaterial3D.new()
	cyan.albedo_color = Color8(28, 155, 180)
	cyan.metallic = 0.18
	var outfit_id := ""
	var role := str(appearance_profile.get("job", appearance_profile.get("occupation", ""))).to_lower()
	if "power_tower_leader" in role or "قائد برج القوة" in role:
		outfit_id = "power_staff"
	elif "hunter_guild_leader" in role or "hunter_association_leader" in role or "قائدة جمعية الصيادين" in role:
		outfit_id = "hunter_staff"
	elif "hunter" in role or "guild" in role or "صياد" in role:
		outfit_id = "hunter"
	match outfit_id:
		"power_staff":
			_add_outfit_box("PowerTowerChestInsignia", Vector3(0.14, 0.07, -0.175), Vector3(0.085, 0.095, 0.022), gold)
			_add_outfit_capsule("PowerTowerShoulderTrim", Vector3(-0.23, 0.17, -0.005), Vector3(0.23, 0.17, -0.005), 0.018, gold)
			_add_outfit_box("PowerTowerCollarMark", Vector3(0.0, 0.20, -0.16), Vector3(0.11, 0.035, 0.018), cyan)
		"hunter_staff":
			_add_outfit_box("HunterGuildLeaderInsignia", Vector3(0.14, 0.07, -0.175), Vector3(0.09, 0.095, 0.022), gold)
			_add_outfit_box("HunterGuildUtilityStrap", Vector3(-0.12, -0.17, -0.17), Vector3(0.055, 0.25, 0.02), dark)
			_add_outfit_sphere("HunterGuildShoulderMark", Vector3(-0.22, 0.17, 0.0), Vector3(0.075, 0.05, 0.07), cyan)
		"hunter":
			_add_outfit_box("HunterGuildInsignia", Vector3(0.14, 0.06, -0.17), Vector3(0.09, 0.09, 0.025), gold)
			_add_outfit_box("HunterUtilityStrap", Vector3(-0.12, -0.19, -0.17), Vector3(0.07, 0.22, 0.025), dark)
	job_accessory_mesh_count = outfit_attachment.get_child_count()


func _add_face_sphere(piece_name: String, at: Vector3, dimensions: Vector3, mat: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var instance := MeshInstance3D.new()
	instance.name = piece_name
	instance.mesh = mesh
	instance.position = at
	instance.scale = dimensions
	instance.material_override = mat
	face_attachment.add_child(instance)


func _add_face_capsule(piece_name: String, from: Vector3, to: Vector3, radius: float, mat: Material) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = from.distance_to(to) + radius * 2.0
	var instance := MeshInstance3D.new()
	instance.name = piece_name
	instance.mesh = mesh
	instance.position = (from + to) * 0.5
	instance.look_at(instance.position + (to - from).normalized(), Vector3.UP)
	instance.material_override = mat
	face_attachment.add_child(instance)


func _add_outfit_box(piece_name: String, at: Vector3, dimensions: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var instance := MeshInstance3D.new()
	instance.name = piece_name
	instance.mesh = mesh
	instance.position = at
	instance.material_override = mat
	outfit_attachment.add_child(instance)


func _add_outfit_sphere(piece_name: String, at: Vector3, dimensions: Vector3, mat: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var instance := MeshInstance3D.new()
	instance.name = piece_name
	instance.mesh = mesh
	instance.position = at
	instance.scale = dimensions
	instance.material_override = mat
	outfit_attachment.add_child(instance)


func _add_outfit_capsule(piece_name: String, from: Vector3, to: Vector3, radius: float, mat: Material) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = from.distance_to(to) + radius * 2.0
	var instance := MeshInstance3D.new()
	instance.name = piece_name
	instance.mesh = mesh
	instance.position = (from + to) * 0.5
	instance.look_at(instance.position + (to - from).normalized(), Vector3.UP)
	instance.material_override = mat
	outfit_attachment.add_child(instance)


## Changes the overall facial silhouette through the head and jaw rig controls.
## The seven profiles are lightweight and safe to apply during character creation.
func set_face_shape(shape_id: String) -> void:
	var skeleton := _find_skeleton(imported_model) if is_instance_valid(imported_model) else null
	if not is_instance_valid(skeleton):
		return
	var face_shape := shape_id.to_lower()
	var face_scale := Vector3.ONE
	var jaw_scale := Vector3.ONE
	match face_shape:
		"sharp", "حاد":
			face_shape = "sharp"
			face_scale = Vector3(0.94, 1.05, 0.98)
			jaw_scale = Vector3(0.94, 1.06, 0.96)
		"soft", "ناعم":
			face_shape = "soft"
			face_scale = Vector3(1.04, 1.0, 1.03)
			jaw_scale = Vector3(1.04, 0.98, 1.02)
		"wide", "عريض":
			face_shape = "wide"
			face_scale = Vector3(1.12, 0.97, 1.0)
			jaw_scale = Vector3(1.10, 0.98, 1.0)
		"long", "طويل":
			face_shape = "long"
			face_scale = Vector3(0.96, 1.10, 0.98)
			jaw_scale = Vector3(0.98, 1.08, 0.98)
		"round", "مستدير":
			face_shape = "round"
			face_scale = Vector3(1.08, 0.96, 1.06)
			jaw_scale = Vector3(1.08, 0.96, 1.06)
		"heart", "قلبي":
			face_shape = "heart"
			face_scale = Vector3(0.98, 1.04, 1.08)
			jaw_scale = Vector3(0.94, 1.02, 0.98)
		_:
			face_shape = "balanced"
	var head_bone := skeleton.find_bone("head")
	if head_bone >= 0:
		skeleton.set_bone_pose_scale(head_bone, face_scale)
	var jaw_bone := skeleton.find_bone("jaw")
	if jaw_bone >= 0:
		skeleton.set_bone_pose_scale(jaw_bone, jaw_scale)
	appearance_profile["face_shape"] = face_shape

func _find_skeleton(root: Node) -> Skeleton3D:
	for child in root.get_children():
		if child is Skeleton3D:
			return child as Skeleton3D
		var nested := _find_skeleton(child)
		if nested != null:
			return nested
	return null

## Applies skeletal facial poses when the imported GLB contains the facial control bones.
## These are bone-driven poses, not blendshape morph targets.
func set_facial_expression(expression: String) -> void:
	var normalized := expression.to_lower()
	if normalized not in ["blink", "رمش"]:
		_current_expression = normalized
	if is_instance_valid(fallback_model):
		if fallback_model.has_method("set_facial_expression"):
			fallback_model.call("set_facial_expression", normalized)
		return
	_apply_facial_pose(normalized)


func _process(delta: float) -> void:
	if is_instance_valid(imported_model):
		var gaze_weight := 1.0 - exp(-EYE_GAZE_SMOOTHING * maxf(delta, 0.0))
		var next_gaze := _eye_direction.lerp(_eye_direction_target, gaze_weight)
		if not next_gaze.is_equal_approx(_eye_direction):
			_eye_direction = next_gaze
			_apply_eye_direction_to_skeleton()
		_apply_head_gaze_to_skeleton(delta)
	if not idle_blink_enabled or not is_visible_in_tree() or not is_instance_valid(imported_model):
		return
	if _blink_remaining > 0.0:
		_blink_remaining = maxf(0.0, _blink_remaining - delta)
		if _blink_remaining == 0.0:
			_apply_facial_pose(_current_expression)
		return
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_apply_facial_pose("blink")
		_blink_remaining = 0.12
		_blink_timer = randf_range(3.2, 5.4)


const SPEECH_BLEND_SHAPES := [
	"viseme_PP", "viseme_FF", "viseme_TH", "viseme_DD", "viseme_kk",
	"viseme_CH", "viseme_SS", "viseme_nn", "viseme_RR", "viseme_aa",
	"viseme_E", "viseme_I", "viseme_O", "viseme_U"
]


func _set_blend_shape_weights(weights: Dictionary, reset_all: bool = true) -> void:
	if not is_instance_valid(imported_model):
		return
	for node in _collect_mesh_nodes(imported_model):
		var mesh_node := node as MeshInstance3D
		var blend_mesh := mesh_node.mesh as ArrayMesh
		if blend_mesh == null:
			continue
		for shape_index in range(blend_mesh.get_blend_shape_count()):
			var shape_name := str(blend_mesh.get_blend_shape_name(shape_index))
			if reset_all or weights.has(shape_name):
				mesh_node.set_blend_shape_value(shape_index, clampf(float(weights.get(shape_name, 0.0)), 0.0, 1.0))


const EXPRESSION_BLEND_SHAPES := [
	"mouthSmile", "browInnerUp", "browDownLeft", "browDownRight",
	"mouthPress", "eyeWideLeft", "eyeWideRight", "jawOpen",
	"mouthFrown", "browOuterUpLeft"
]


func _apply_blend_shape_expression(expression: String) -> void:
	var normalized := expression.to_lower()
	if normalized in ["blink", "رمش"]:
		# Blink is an independent facial layer: do not clear speech or expression.
		_set_blend_shape_weights({"eyeBlinkLeft": 1.0, "eyeBlinkRight": 1.0}, false)
		return

	# Clear only expression channels and release a completed blink. Lip-sync
	# visemes remain independently controlled and can safely overlap.
	if not is_instance_valid(imported_model):
		return
	_set_blend_shape_weights({"eyeBlinkLeft": 0.0, "eyeBlinkRight": 0.0}, false)
	for node in _collect_mesh_nodes(imported_model):
		var mesh_node := node as MeshInstance3D
		var blend_mesh := mesh_node.mesh as ArrayMesh
		if blend_mesh == null:
			continue
		for shape_index in range(blend_mesh.get_blend_shape_count()):
			var shape_name := str(blend_mesh.get_blend_shape_name(shape_index))
			if shape_name in EXPRESSION_BLEND_SHAPES:
				mesh_node.set_blend_shape_value(shape_index, 0.0)

	var weights: Dictionary = {}
	match normalized:
		"happy", "فرح", "سعيد":
			weights = {"mouthSmile": 0.72, "browInnerUp": 0.12}
		"angry", "غاضب":
			weights = {"browDownLeft": 0.65, "browDownRight": 0.65, "mouthPress": 0.22}
		"surprised", "مندهش":
			weights = {"eyeWideLeft": 0.62, "eyeWideRight": 0.62, "jawOpen": 0.34, "browInnerUp": 0.7}
		"sad", "حزين":
			weights = {"mouthFrown": 0.62, "browInnerUp": 0.34}
		"talking", "يتكلم":
			weights = {"jawOpen": 0.16}
		"fear", "afraid", "خائف":
			weights = {"eyeWideLeft": 0.55, "eyeWideRight": 0.55, "jawOpen": 0.24, "browInnerUp": 0.62}
		"confused", "حائر", "محتار":
			weights = {"browInnerUp": 0.34, "browOuterUpLeft": 0.36}
		"determined", "مصمم", "عازم", "serious", "جاد":
			weights = {"browDownLeft": 0.22, "browDownRight": 0.22, "mouthPress": 0.1}
	_set_blend_shape_weights(weights, false)


## Drive the 14 Oculus/Meta visemes from a speech recognizer or lip-sync timeline.
## Pass "sil" to close the mouth and clear all speech shapes.
func set_viseme(viseme_id: String, weight: float = 1.0) -> void:
	var normalized := viseme_id.strip_edges()
	if not normalized.begins_with("viseme_") and normalized != "sil":
		normalized = "viseme_" + normalized
	set_viseme_weights({normalized: clampf(weight, 0.0, 1.0)})


## Apply several visemes at once for smooth audio-driven lip-sync blending.
func set_viseme_weights(weights: Dictionary) -> void:
	if is_instance_valid(fallback_model):
		if fallback_model.has_method("set_viseme_weights"):
			fallback_model.call("set_viseme_weights", weights)
		return
	var normalized_weights: Dictionary = {}
	for shape_name in SPEECH_BLEND_SHAPES:
		normalized_weights[shape_name] = 0.0
	for key in weights:
		var shape_name := str(key).strip_edges()
		if not shape_name.begins_with("viseme_") and shape_name != "sil":
			shape_name = "viseme_" + shape_name
		if normalized_weights.has(shape_name):
			normalized_weights[shape_name] = clampf(float(weights[key]), 0.0, 1.0)
	_set_blend_shape_weights(normalized_weights, false)
	_speech_jaw_open = _calculate_speech_jaw_open(normalized_weights)
	_uses_jaw_speech_fallback = _count_speech_blend_shapes() < SPEECH_BLEND_SHAPES.size()
	_apply_speech_jaw_pose()


func clear_visemes() -> void:
	if is_instance_valid(fallback_model):
		if fallback_model.has_method("clear_visemes"):
			fallback_model.call("clear_visemes")
		return
	var weights: Dictionary = {}
	for shape_name in SPEECH_BLEND_SHAPES:
		weights[shape_name] = 0.0
	_set_blend_shape_weights(weights, false)
	_speech_jaw_open = 0.0
	if not uses_cinematic_assistant_asset:
		_apply_facial_pose(_current_expression)


func _calculate_speech_jaw_open(weights: Dictionary) -> float:
	var amount := 0.0
	for shape_name in weights.keys():
		var value := clampf(float(weights[shape_name]), 0.0, 1.0)
		match str(shape_name).to_lower():
			"viseme_aa": amount += value * 0.9
			"viseme_e": amount += value * 0.38
			"viseme_i": amount += value * 0.2
			"viseme_o": amount += value * 0.7
			"viseme_u": amount += value * 0.58
			"viseme_dd": amount += value * 0.28
			"viseme_th": amount += value * 0.22
			"viseme_kk": amount += value * 0.3
			"viseme_ch": amount += value * 0.35
			"viseme_rr": amount += value * 0.24
			"viseme_pp": amount -= value * 0.35
	return clampf(amount, 0.0, 1.0)


func _count_speech_blend_shapes() -> int:
	var names: Dictionary = {}
	if not is_instance_valid(imported_model):
		return 0
	for node in _collect_mesh_nodes(imported_model):
		var mesh_node := node as MeshInstance3D
		var blend_mesh := mesh_node.mesh as ArrayMesh
		if blend_mesh == null:
			continue
		for shape_index in range(blend_mesh.get_blend_shape_count()):
			var shape_name := str(blend_mesh.get_blend_shape_name(shape_index))
			if shape_name.begins_with("viseme_"):
				names[shape_name] = true
	return names.size()


func _apply_speech_jaw_pose() -> void:
	if not _uses_jaw_speech_fallback or _speech_jaw_open <= 0.01 or uses_cinematic_assistant_asset:
		return
	var skeleton := _find_skeleton(imported_model) if is_instance_valid(imported_model) else null
	if not is_instance_valid(skeleton):
		return
	var jaw := skeleton.find_bone("jaw")
	if jaw >= 0:
		skeleton.set_bone_pose_rotation(jaw, Quaternion(Vector3.RIGHT, -_speech_jaw_open * 0.24))


func _apply_facial_pose(expression: String) -> void:
	if not is_instance_valid(imported_model):
		return
	_apply_blend_shape_expression(expression)
	if uses_cinematic_assistant_asset:
		return
	var skeleton := _find_skeleton(imported_model)
	if not is_instance_valid(skeleton):
		return
	var jaw := skeleton.find_bone("jaw")
	var eye_left := skeleton.find_bone("eye.L")
	var eye_right := skeleton.find_bone("eye.R")
	var brow_left := skeleton.find_bone("brow.L")
	var brow_right := skeleton.find_bone("brow.R")
	for bone_index in [jaw, eye_left, eye_right, brow_left, brow_right]:
		if bone_index >= 0:
			skeleton.set_bone_pose_rotation(bone_index, Quaternion.IDENTITY)
			skeleton.set_bone_pose_scale(bone_index, Vector3.ONE)
	match expression.to_lower():
		"happy", "فرح", "سعيد":
			for brow_index in [brow_left, brow_right]:
				if brow_index >= 0:
					skeleton.set_bone_pose_rotation(brow_index, Quaternion(Vector3.RIGHT, -0.08))
		"angry", "غاضب":
			for brow_index in [brow_left, brow_right]:
				if brow_index >= 0:
					skeleton.set_bone_pose_rotation(brow_index, Quaternion(Vector3.RIGHT, 0.18))
		"surprised", "مندهش":
			if jaw >= 0:
				skeleton.set_bone_pose_rotation(jaw, Quaternion(Vector3.RIGHT, -0.22))
		"talking", "يتكلم":
			if jaw >= 0:
				skeleton.set_bone_pose_rotation(jaw, Quaternion(Vector3.RIGHT, -0.12))
		"blink", "رمش":
			for eye_index in [eye_left, eye_right]:
				if eye_index >= 0:
					skeleton.set_bone_pose_scale(eye_index, Vector3(1.0, 0.12, 1.0))
	_apply_eye_direction_to_skeleton()
	_apply_speech_jaw_pose()


## Directs both eye control bones for gaze tracking. Values are clamped to avoid
## unnatural rotations; call from dialogue, attention, or look-at systems.
func set_eye_direction(direction: Vector2) -> void:
	if is_instance_valid(fallback_model):
		if fallback_model.has_method("set_eye_direction"):
			fallback_model.call("set_eye_direction", direction)
		return
	_eye_direction_target = Vector2(clampf(direction.x, -1.0, 1.0), clampf(direction.y, -1.0, 1.0))


func _apply_eye_direction_to_skeleton() -> void:
	var skeleton := _find_skeleton(imported_model) if is_instance_valid(imported_model) else null
	if not is_instance_valid(skeleton):
		return
	var horizontal := _eye_direction.x * 0.28
	var vertical := _eye_direction.y * 0.18
	for bone_name in ["eye.L", "eye.R"]:
		var bone_index := skeleton.find_bone(bone_name)
		if bone_index >= 0:
			var yaw := Quaternion(Vector3.UP, horizontal)
			var pitch := Quaternion(Vector3.RIGHT, -vertical)
			skeleton.set_bone_pose_rotation(bone_index, yaw * pitch)


## Adds a tiny, smoothed head response while preserving the animation's current
## head pose. The previous gaze offset is removed before the next one is applied.
func _apply_head_gaze_to_skeleton(delta: float) -> void:
	var skeleton := _find_skeleton(imported_model) if is_instance_valid(imported_model) else null
	if not is_instance_valid(skeleton):
		return
	var head_bone := skeleton.find_bone("head")
	if head_bone < 0:
		return
	var target_offset := Quaternion(Vector3.UP, _eye_direction.x * HEAD_GAZE_FOLLOW) * Quaternion(Vector3.RIGHT, -_eye_direction.y * HEAD_GAZE_FOLLOW)
	var blend := 1.0 - exp(-HEAD_GAZE_SMOOTHING * maxf(delta, 0.0))
	var next_offset := _head_gaze_applied_offset.slerp(target_offset, blend).normalized()
	var animated_pose := skeleton.get_bone_pose_rotation(head_bone)
	var adjusted_pose := animated_pose * _head_gaze_applied_offset.inverse() * next_offset
	skeleton.set_bone_pose_rotation(head_bone, adjusted_pose)
	_head_gaze_applied_offset = next_offset

func set_outfit(outfit_id: String, variant_index: int = 0) -> void:
	appearance_profile["resolved_outfit_id"] = outfit_id
	if not is_instance_valid(imported_model):
		return
	var palettes := {
		"civilian": [Color8(54, 82, 92), Color8(86, 68, 48), Color8(72, 78, 83), Color8(48, 76, 62)],
		"modern": [Color8(22, 48, 70), Color8(38, 62, 78), Color8(48, 52, 62), Color8(30, 76, 78)],
		"historical": [Color8(112, 62, 34), Color8(92, 46, 38), Color8(142, 112, 62), Color8(54, 68, 52)],
		"mythic": [Color8(58, 42, 112), Color8(112, 70, 34), Color8(38, 68, 112), Color8(112, 42, 64)],
		"greed_island": [Color8(38, 104, 92), Color8(76, 82, 42), Color8(62, 62, 112), Color8(132, 76, 32)],
		"hunter": [Color8(20, 48, 82), Color8(30, 64, 82), Color8(36, 42, 68), Color8(62, 54, 36)],
		"guard": [Color8(72, 42, 28), Color8(46, 58, 72), Color8(72, 62, 34), Color8(42, 66, 54)],
		"royal": [Color8(86, 54, 104), Color8(105, 74, 34), Color8(44, 62, 104), Color8(92, 42, 54)],
		"hunter_staff": [Color8(15, 43, 70), Color8(24, 68, 94), Color8(31, 48, 67), Color8(91, 68, 34)],
		"business_staff": [Color8(38, 46, 57), Color8(23, 70, 77), Color8(50, 58, 76), Color8(83, 42, 54)],
		"shopping_staff": [Color8(113, 77, 27), Color8(30, 57, 78), Color8(88, 43, 47), Color8(35, 84, 76)],
		"hotel_staff": [Color8(24, 43, 67), Color8(76, 34, 48), Color8(27, 76, 62), Color8(48, 51, 61)],
		"restaurant_staff": [Color8(43, 43, 43), Color8(86, 58, 38), Color8(66, 76, 55), Color8(72, 72, 68)],
		"entertainment_staff": [Color8(71, 42, 104), Color8(30, 91, 72), Color8(34, 66, 108), Color8(126, 70, 30)],
		"technology_staff": [Color8(19, 79, 101), Color8(30, 58, 99), Color8(45, 58, 70), Color8(23, 103, 93)],
		"power_staff": [Color8(37, 38, 44), Color8(101, 37, 35), Color8(116, 83, 31), Color8(58, 61, 68)]
	}
	var choices: Array = palettes.get(outfit_id.to_lower(), palettes["civilian"])
	var cloth_color: Color = choices[posmod(variant_index, choices.size())]
	for node in _collect_mesh_nodes(imported_model):
		var mesh_node := node as MeshInstance3D
		var part_name := mesh_node.name.to_lower()
		var tint := Color.TRANSPARENT
		if "jacket" in part_name or "sleeve" in part_name:
			tint = cloth_color
		elif "trousers" in part_name:
			tint = cloth_color.darkened(0.48)
		elif "belt" in part_name or "trim" in part_name:
			tint = Color8(156, 112, 48)
		elif "boot" in part_name or "glove" in part_name:
			tint = Color8(28, 24, 22)
		if tint.a > 0.0:
			var material := _duplicate_surface_material(mesh_node)
			material.albedo_color = tint
			material.roughness = 0.72
			if "belt" in part_name or "trim" in part_name:
				material.roughness = 0.34
				material.metallic = 0.42
				material.clearcoat_enabled = true
				material.clearcoat = 0.18
			mesh_node.material_override = material

func _duplicate_surface_material(mesh_node: MeshInstance3D) -> StandardMaterial3D:
	var source_material := mesh_node.get_active_material(0)
	if source_material is StandardMaterial3D:
		var duplicate := (source_material as StandardMaterial3D).duplicate(true) as StandardMaterial3D
		if duplicate != null:
			return duplicate
	return StandardMaterial3D.new()


func _sanitize_empty_mesh_instances(root: Node) -> void:
	for child in root.get_children():
		if child is MeshInstance3D:
			var mesh_node := child as MeshInstance3D
			var replace_mesh := mesh_node.mesh == null
			if not replace_mesh:
				var mesh_rid: RID = mesh_node.mesh.get_rid()
				replace_mesh = not mesh_rid.is_valid()
			if replace_mesh:
				# An empty ArrayMesh has no rendering surfaces/RID in Godot 4.3's
				# dummy backend. Use a real one-surface placeholder, kept invisible,
				# so the renderer never receives a null mesh handle during NPC setup.
				var safe_placeholder := BoxMesh.new()
				safe_placeholder.size = Vector3(0.001, 0.001, 0.001)
				mesh_node.mesh = safe_placeholder
				mesh_node.visible = false
				mesh_node.set_meta("system_empty_mesh_sanitized", true)
				print("SYSTEM NPC: sanitized empty or invalid mesh handle: ", str(mesh_node.get_path()))
		_sanitize_empty_mesh_instances(child)

func _collect_mesh_nodes(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child in root.get_children():
		if child is MeshInstance3D:
			var mesh_node := child as MeshInstance3D
			# Sanitized empty meshes intentionally carry a valid empty ArrayMesh
			# resource so the scene remains stable. Never ask the headless renderer
			# for a surface count on that empty placeholder RID.
			if mesh_node.mesh != null and not bool(mesh_node.get_meta("system_empty_mesh_sanitized", false)):
				var mesh_rid: RID = mesh_node.mesh.get_rid()
				if mesh_rid.is_valid():
					result.append(mesh_node)
		result.append_array(_collect_mesh_nodes(child))
	return result

func _normalize_hair_style(value: String) -> String:
	var style := value.to_lower().strip_edges().replace("-", "_").replace(" ", "_")
	match style:
		"fade", "low_fade", "mid_fade", "high_fade", "taper_fade":
			return "fade"
		"undercut":
			return "undercut"
		"buzz_cut", "crew_cut", "french_crop":
			return "short"
		"textured_crop", "quiff", "pompadour":
			return "quiff"
		"spiky":
			return "spiky"
		"slick_back", "side_part":
			return "slick_back"
		"شعر_متوسط", "شعر_ويفي_طويل", "ويفي":
			return "medium"
		"شعر_طويل", "شعر_طويل_مدرج", "شعر_مجعد_طويل":
			return "long"
		"ذيل_حصان_رجالي":
			return "ponytail"
		"كعكة_رجالية":
			return "topknot"
		"ضفائر_رجالية":
			return "braided"
		"متوسط", "medium", "shoulder_length": return "medium"
		"طويل", "طويل_جدا", "long", "very_long": return "long"
		"مجعد", "كيرلي", "curly": return "curly"
		"ضفيرة", "مضفور", "braided", "braid": return "braided"
		"ذيل_حصان", "مربوط", "pony_tail", "ponytail": return "ponytail"
		"كعكة", "bun": return "bun"
		"بوب", "bob": return "bob"
		"بيكسي", "pixie": return "pixie"
		"مدرج", "layered": return "layered"
		"مرفوع", "topknot", "man_bun": return "topknot"
		"افرو", "أفرو", "afro": return "afro"
		"دريدلوك", "ضفائر_رفيعة", "dreadlocks": return "dreadlocks"
		"شعرتان", "ضفيرتان", "twin_tails": return "twin_tails"
		"شائك", "spiky": return "spiky"
		"جانبي", "side_swept": return "side_swept"
		"محلوق_الجوانب", "undercut": return "undercut"
		_: return "short"

func _resolve_hair_color(value: String = "") -> Color:
	match value.to_lower().strip_edges():
		"أسود", "اسود", "black": return Color8(28, 22, 20)
		"بني", "brown", "chestnut": return Color8(92, 52, 30)
		"أشقر", "اشقر", "blonde", "golden_blonde", "yellow", "أصفر", "اصفر": return Color8(220, 184, 72)
		"أبيض", "ابيض", "white", "silver", "فضي": return Color8(215, 218, 220)
		"رمادي", "gray", "grey", "ash": return Color8(112, 119, 128)
		"أحمر", "احمر", "red", "crimson": return Color8(178, 35, 42)
		"أزرق", "ازرق", "blue", "electric_blue": return Color8(35, 105, 220)
		"أزرق_داكن", "أزرق داكن", "navy", "dark_blue", "أزرق داكن": return Color8(24, 45, 112)
		"سماوي", "cyan", "turquoise": return Color8(38, 190, 205)
		"بنفسجي", "purple", "violet": return Color8(132, 62, 190)
		"وردي", "pink", "rose": return Color8(230, 92, 158)
		"أخضر", "اخضر", "green", "emerald": return Color8(45, 145, 82)
		"برتقالي", "orange", "ginger": return Color8(220, 104, 38)
		"ذهبي", "gold": return Color8(224, 176, 55)
		"أرجواني", "magenta": return Color8(190, 45, 160)
		_: return Color8(35, 22, 17)

func set_hair_color(color_id: String) -> void:
	appearance_profile["hair_color"] = color_id
	if is_instance_valid(fallback_model) and fallback_model.has_method("set_hair_color"):
		fallback_model.call("set_hair_color", color_id)
		return
	var selected_color := _resolve_hair_color(color_id)
	var target_meshes: Array[Node] = _collect_mesh_nodes(imported_model) if is_instance_valid(imported_model) else []
	for node in target_meshes:
		var mesh_node := node as MeshInstance3D
		var part_name := mesh_node.name.to_lower()
		if "hair" in part_name or "brow" in part_name or "beard" in part_name or "mustache" in part_name:
			var material := _duplicate_surface_material(mesh_node)
			material.albedo_color = selected_color
			material.roughness = 0.42
			material.clearcoat_enabled = true
			material.clearcoat = 0.12
			mesh_node.material_override = material
	if is_instance_valid(hairstyle_attachment):
		for child in hairstyle_attachment.get_children():
			if child is MeshInstance3D:
				var material := StandardMaterial3D.new()
				material.albedo_color = selected_color
				material.roughness = 0.86
				child.material_override = material

func set_hair_style(style_id: String) -> void:
	hair_style = _normalize_hair_style(style_id)
	appearance_profile["hair_style"] = hair_style
	if is_instance_valid(fallback_model) and fallback_model.has_method("set_hair_style"):
		fallback_model.call("set_hair_style", hair_style)
		return
	var skeleton := _find_skeleton(imported_model) if is_instance_valid(imported_model) else null
	if is_instance_valid(skeleton):
		_apply_hair_style(skeleton, _resolve_hair_color(str(appearance_profile.get("hair_color", "black"))))

func _apply_hair_style(skeleton: Skeleton3D, color: Color) -> void:
	if is_instance_valid(hairstyle_attachment):
		hairstyle_attachment.queue_free()
	hairstyle_mesh_count = 0
	hairstyle_attachment = BoneAttachment3D.new()
	hairstyle_attachment.name = "RuntimeHairstyle"
	hairstyle_attachment.bone_name = "head"
	skeleton.add_child(hairstyle_attachment)
	var hair_material := StandardMaterial3D.new()
	hair_material.albedo_color = color
	hair_material.roughness = 0.42
	hair_material.clearcoat_enabled = true
	hair_material.clearcoat = 0.12
	match hair_style:
		"fade":
			_add_hair_capsule("FadeTop", Vector3(0.0, 0.28, 0.0), 0.07, 0.16, hair_material)
			for side in [-1.0, 1.0]:
				_add_hair_capsule("FadeTemple", Vector3(0.175 * side, 0.105, 0.0), 0.018, 0.13, hair_material)
		"quiff":
			_add_hair_capsule("QuiffBase", Vector3(0.0, 0.25, -0.01), 0.065, 0.18, hair_material)
			_add_hair_capsule("QuiffFront", Vector3(0.0, 0.30, -0.08), 0.035, 0.20, hair_material)
			_add_hair_capsule("QuiffSideLeft", Vector3(-0.075, 0.24, -0.02), 0.03, 0.14, hair_material)
			_add_hair_capsule("QuiffSideRight", Vector3(0.075, 0.24, -0.02), 0.03, 0.14, hair_material)
		"slick_back":
			_add_hair_capsule("SlickBackTop", Vector3(0.0, 0.24, 0.045), 0.065, 0.20, hair_material)
			_add_hair_capsule("SlickBackRear", Vector3(0.0, 0.12, 0.13), 0.04, 0.20, hair_material)
			_add_hair_capsule("SlickPartLine", Vector3(0.065, 0.25, -0.015), 0.012, 0.16, hair_material)
		"short":
			_add_hair_capsule("ShortCutTop", Vector3(0.0, 0.23, 0.0), 0.07, 0.14, hair_material)
		"medium", "layered":
			_add_hair_capsule("MediumHairLeft", Vector3(-0.135, 0.09, 0.035), 0.032, 0.22, hair_material)
			_add_hair_capsule("MediumHairRight", Vector3(0.135, 0.09, 0.035), 0.032, 0.22, hair_material)
		"long":
			_add_hair_capsule("LongHairLeft", Vector3(-0.135, 0.02, 0.035), 0.035, 0.38, hair_material)
			_add_hair_capsule("LongHairRight", Vector3(0.135, 0.02, 0.035), 0.035, 0.38, hair_material)
			_add_hair_capsule("LongHairBack", Vector3(0.0, 0.02, 0.12), 0.045, 0.42, hair_material)
		"curly", "afro":
			for x in [-0.13, -0.08, -0.025, 0.035, 0.09, 0.14]:
				for z in [-0.055, 0.025]:
					_add_hair_sphere("CurlyLock", Vector3(x, 0.30, z), Vector3(0.065, 0.065, 0.065), hair_material)
		"braided", "dreadlocks":
			var braid_sides: Array = [-1.0]
			if hair_style == "dreadlocks":
				braid_sides = [-1.0, 1.0]
			for side in braid_sides:
				_add_hair_capsule("BraidLock", Vector3(0.14 * side, 0.00, 0.04), 0.028, 0.36, hair_material)
				for step in range(5):
					var y := 0.18 - float(step) * 0.065
					_add_hair_sphere("BraidKnot", Vector3(0.14 * side, y, 0.065), Vector3(0.045, 0.045, 0.045), hair_material)
		"ponytail":
			_add_hair_sphere("PonytailTie", Vector3(0.0, 0.23, 0.14), Vector3(0.075, 0.07, 0.07), hair_material)
			_add_hair_capsule("Ponytail", Vector3(0.0, 0.04, 0.20), 0.045, 0.40, hair_material)
		"twin_tails":
			for side in [-1.0, 1.0]:
				_add_hair_sphere("TwinTailTie", Vector3(0.14 * side, 0.22, 0.08), Vector3(0.055, 0.055, 0.055), hair_material)
				_add_hair_capsule("TwinTail", Vector3(0.17 * side, 0.02, 0.11), 0.035, 0.38, hair_material)
		"bun", "topknot":
			_add_hair_sphere("HairBun", Vector3(0.0, 0.25, 0.15), Vector3(0.11, 0.12, 0.10), hair_material)
			if hair_style == "topknot":
				_add_hair_capsule("TopKnotTail", Vector3(0.0, 0.12, 0.18), 0.035, 0.24, hair_material)
		"bob":
			_add_hair_capsule("BobLeft", Vector3(-0.13, 0.12, 0.04), 0.038, 0.25, hair_material)
			_add_hair_capsule("BobRight", Vector3(0.13, 0.12, 0.04), 0.038, 0.25, hair_material)
		"pixie", "undercut":
			_add_hair_capsule("PixieFringe", Vector3(0.0, 0.25, -0.055), 0.035, 0.16, hair_material)
			if hair_style == "undercut":
				_add_hair_capsule("UndercutTop", Vector3(0.0, 0.31, 0.02), 0.045, 0.18, hair_material)
		"spiky":
			for x in [-0.10, -0.05, 0.0, 0.05, 0.10]:
				_add_hair_capsule("SpikyLock", Vector3(x, 0.31, 0.0), 0.022, 0.18, hair_material)
		"side_swept":
			_add_hair_capsule("SideSweptFringe", Vector3(-0.04, 0.25, -0.07), 0.035, 0.22, hair_material)

func _add_hair_sphere(piece_name: String, at: Vector3, dimensions: Vector3, mat: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var instance := MeshInstance3D.new()
	instance.name = piece_name
	instance.mesh = mesh
	instance.position = at
	instance.scale = dimensions
	instance.material_override = mat
	hairstyle_attachment.add_child(instance)
	hairstyle_mesh_count += 1

func _add_hair_capsule(piece_name: String, at: Vector3, radius: float, height: float, mat: Material) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.name = piece_name
	instance.mesh = mesh
	instance.position = at
	instance.material_override = mat
	hairstyle_attachment.add_child(instance)
	hairstyle_mesh_count += 1

func get_character_status() -> Dictionary:
	var skeleton_count := 0
	var mesh_count := 0
	var blend_shape_count := 0
	var speech_blend_shape_count := 0
	var blend_shape_names: Array[String] = []
	var speech_shape_names: Array[String] = []
	var clip_names: Array[String] = []
	var facial_control_bones: Array[String] = []
	if is_instance_valid(imported_model):
		for node in _collect_skeleton_nodes(imported_model):
			skeleton_count += 1
			var rig := node as Skeleton3D
			for bone_name in ["head", "jaw", "eye.L", "eye.R", "brow.L", "brow.R"]:
				if rig.find_bone(bone_name) >= 0 and not facial_control_bones.has(bone_name):
					facial_control_bones.append(bone_name)
		for node in _collect_mesh_nodes(imported_model):
			mesh_count += 1
			var mesh_node := node as MeshInstance3D
			var blend_mesh := mesh_node.mesh as ArrayMesh
			if blend_mesh == null:
				continue
			for shape_index in range(blend_mesh.get_blend_shape_count()):
				blend_shape_count += 1
				var shape_name := str(blend_mesh.get_blend_shape_name(shape_index))
				if not blend_shape_names.has(shape_name):
					blend_shape_names.append(shape_name)
				if shape_name.begins_with("viseme_") and not speech_shape_names.has(shape_name):
					speech_shape_names.append(shape_name)
		if is_instance_valid(animation_player):
			for clip_name in animation_player.get_animation_list():
				clip_names.append(str(clip_name))
	speech_blend_shape_count = speech_shape_names.size()
	var fallback_visual_status: Dictionary = {}
	if is_instance_valid(fallback_model) and fallback_model.has_method("get_skeleton_status"):
		fallback_visual_status = fallback_model.call("get_skeleton_status")
	var fallback_face_ready := int(fallback_visual_status.get("eye_detail_count", 0)) >= 6 and bool(fallback_visual_status.get("idle_blink_enabled", false))
	var fallback_speech_ready := is_instance_valid(fallback_model) and fallback_model.has_method("set_viseme_weights")
	var has_face_morphs := blend_shape_names.has("eyeBlinkLeft") and blend_shape_names.has("eyeBlinkRight") and blend_shape_names.has("jawOpen")
	var has_speech_morphs := speech_blend_shape_count >= 14
	var has_jaw_speech_control := facial_control_bones.has("jaw")
	var has_embedded_blink_animation := false
	for clip_name in clip_names:
		var normalized_clip := clip_name.to_lower()
		if "blink" in normalized_clip or "eye_close" in normalized_clip:
			has_embedded_blink_animation = true
			break
	return {
		"model_source": "glb" if is_instance_valid(imported_model) else ("missing_required_asset" if requires_dedicated_model else "procedural_fallback"),
		"model_path": selected_model_path,
		"requires_dedicated_model": requires_dedicated_model,
		"dedicated_model_loaded": requires_dedicated_model and is_instance_valid(imported_model) and uses_cinematic_assistant_asset,
		"has_visual_rig": is_instance_valid(imported_model) or bool(fallback_visual_status.get("has_skeleton", false)),
		"fallback_visual_status": fallback_visual_status,
		"fallback_facial_animation_ready": fallback_face_ready,
		"fallback_speech_animation_ready": fallback_speech_ready,
		"uses_cinematic_assistant_asset": uses_cinematic_assistant_asset,
		"has_animation_player": is_instance_valid(animation_player),
		"skeleton_count": skeleton_count,
		"mesh_instance_count": mesh_count,
		"blend_shape_count": blend_shape_count,
		"blend_shape_names": blend_shape_names,
		"speech_blend_shape_count": speech_blend_shape_count,
		"has_speech_blend_shapes": has_speech_morphs,
		"speech_animation_ready": has_speech_morphs or fallback_speech_ready or has_jaw_speech_control,
		"jaw_speech_fallback_ready": has_jaw_speech_control,
		"face_animation_mode": "glb_blend_shapes" if has_face_morphs else ("jaw_bone_fallback" if has_jaw_speech_control else ("procedural_fallback" if fallback_face_ready else "unavailable")),
		"facial_animation_ready": (has_face_morphs and has_speech_morphs) or (fallback_face_ready and fallback_speech_ready) or (facial_control_bones.size() == 6 and has_jaw_speech_control),
		"animation_clips": clip_names,
		"facial_control_bones": facial_control_bones,
		"facial_controls_complete": facial_control_bones.size() == 6 or (has_face_morphs and has_speech_morphs),
		"idle_blink_enabled": idle_blink_enabled,
		"current_animation": animation_player.current_animation if is_instance_valid(animation_player) else "",
		"animation_playing": animation_player.is_playing() if is_instance_valid(animation_player) else false,
		"embedded_blink_animation": has_embedded_blink_animation,
		"current_expression": _current_expression,
		"gender": str(appearance_profile.get("gender", "unspecified")),
		"age": float(appearance_profile.get("age", 0.0)),
		"age_group": age_group,
		"body_type": body_type,
		"height_type": height_type,
		"face_shape": str(appearance_profile.get("face_shape", "balanced")),
		"skin_tone": str(appearance_profile.get("skin_tone", "palette")),
		"hair_color": str(appearance_profile.get("hair_color", "palette")),
		"hair_style": hair_style,
		"hairstyle_mesh_count": hairstyle_mesh_count,
		"face_detail_mesh_count": face_detail_mesh_count,
		"job_accessory_mesh_count": job_accessory_mesh_count,
		"outfit_id": str(appearance_profile.get("resolved_outfit_id", appearance_profile.get("job", "civilian"))),
		"eye_color": str(appearance_profile.get("eye_color", "blue")),
		"activity": current_activity
	}

func _collect_skeleton_nodes(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child in root.get_children():
		if child is Skeleton3D:
			result.append(child)
		result.append_array(_collect_skeleton_nodes(child))
	return result
