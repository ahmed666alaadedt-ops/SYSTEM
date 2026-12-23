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
const ADAM_BASE_MODEL_PATH := "res://assets/characters/adam_base_male.glb"
const MIYAR_BASE_MODEL_PATH := "res://assets/characters/Mayar_163Bone_Godot_Import_Package.zip"
const MIYAR_PACKAGE_MEMBER := "Mayar_163Bone_Godot_Import_Package/SYSTEM-WORLD-3D/assets/characters/Mayar_Base_Female.glb"
const MAYAR_IDLE_SCRIPT_PATH := "res://scripts/mayar_idle_motion.gd"
const MAYAR_FACIAL_SCRIPT_PATH := "res://scripts/mayar_facial_motion.gd"
const ADAM_FACIAL_SCRIPT_PATH := "res://scripts/adam_facial_motion.gd"
const ADAM_RIG_CONTROLLER = preload("res://scripts/adam_163_rig_controller.gd")

var imported_model: Node3D
var fallback_model: Node3D
var animation_player: AnimationPlayer
var rig_animation_controller: Node
var mayar_idle_controller: Node
var mayar_facial_controller: Node
var adam_facial_controller: Node
var eye_mesh_count := 0
var current_activity := "idle"
var selected_model_path := ""
var appearance_profile: Dictionary = {}
var age_group := "adult"
var age_mesh_variant_status := "not_applicable"
var age_mesh_variant_mesh_count := 0
var body_type := "average"
var height_type := "average"
var hair_style := "short"
var hairstyle_attachment: BoneAttachment3D
var hairstyle_mesh_count := 0
var hairstyle_variant_mesh_count := 0
var facial_hair_attachment: BoneAttachment3D
var facial_hair_mesh_count := 0
var outfit_mesh_count := 0
var outfit_authored_mesh_count := 0
var selected_outfit_id := "civilian"
var is_player_character := false
var is_female_character := false

func configure(profile: Dictionary, palette_index: int = 0) -> void:
	appearance_profile = profile.duplicate(true)
	is_player_character = bool(profile.get("is_player_character", false))
	# Keep the stable child name expected by the player creator, runtime
	# validators, and world systems. NPC visuals may use a descriptive name.
	if is_player_character:
		name = "PlayerCharacterVisual"
	else:
		name = "NPCCharacter_" + str(profile.get("name", "Resident")).replace(" ", "_")
	hair_style = _normalize_hair_style(str(profile.get("hair_style", "short")))
	var gender_text := str(profile.get("gender", profile.get("appearance", ""))).to_lower()
	var is_female := gender_text in ["female", "woman", "girl", "أنثى", "بنت", "امرأة"]
	if gender_text.is_empty():
		is_female = (palette_index % 2) == 1
	is_female_character = is_female
	# Normalize the resolved gender once so facial hair, model routing, and
	# player/NPC appearance rules all consume the same explicit profile value.
	appearance_profile["gender"] = "female" if is_female else "male"
	var age_value := float(profile.get("age", 30.0))
	age_group = str(profile.get("age_group", "")).to_lower()
	if age_group.is_empty():
		age_group = "child" if age_value < 18.0 else ("elder" if age_value >= 60.0 else "adult")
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
	# 163-bone policy: never load the rejected legacy 45-bone humanoid GLBs.
	# Male NPCs share Adam's verified 163-bone master base; female NPCs load
	# Mayar's untouched 163-bone GLB from the checked-in import package.
	# Age/body profiles remain independent dimensions; dedicated sculpted
	# variants are still pending and must not be confused with final anatomy.
	selected_model_path = ADAM_BASE_MODEL_PATH if not is_female else MIYAR_BASE_MODEL_PATH
	body_type = str(profile.get("body_type", profile.get("body", "average"))).to_lower()
	height_type = str(profile.get("height_type", "average")).to_lower()
	# The child-character safety QA exercises gameplay rules only. Do not import
	# GLB or fallback render resources in this headless-only test profile: Godot
	# 4.3's dummy renderer can emit mesh_get_surface_count errors while importing
	# or releasing render-only resources. Separate companion QA owns the 163-bone
	# GLB/surface checks; production profiles never set this private flag.
	if _is_headless_dummy_renderer() and bool(appearance_profile.get("_headless_character_safety_qa", false)):
		return
	if _load_imported_model(selected_model_path):
		var role := str(appearance_profile.get("job", appearance_profile.get("occupation", ""))).to_lower().strip_edges()
		var world_value := str(profile.get("world_id", profile.get("world", "modern"))).to_lower().strip_edges()
		var character_key := str(profile.get("character_id", profile.get("name", ""))).to_lower().strip_edges()
		var outfit_id := "modern"
		if world_value in ["historical", "history", "التاريخي", "تاريخي"]:
			outfit_id = "historical"
		elif world_value in ["fantasy", "mythic", "mythology", "الأسطوري", "الخيالي"]:
			outfit_id = "mythic"
		elif world_value in ["greed_island", "greed island", "جزيرة الطمع"]:
			outfit_id = "greed_island"
		# Signature guide identities take precedence over generic job palettes.
		if character_key in ["mayar", "ميار", "mayar_guild_leader", "hunter_guild_leader"]:
			outfit_id = "mayar_commander"
		elif character_key in ["adam", "آدم", "adam_power_tower_leader", "power_tower_leader"]:
			outfit_id = "adam_commander"
		# Children remain civilian/family residents regardless of requested role.
		elif age_group == "child":
			outfit_id = "civilian"
		elif "guard" in role or "soldier" in role or "police" in role or "حارس" in role:
			outfit_id = "guard"
		elif "hunter" in role or "guild" in role or "صياد" in role:
			outfit_id = "hunter_staff"
		elif "business" in role or "investment" in role or "استثمار" in role:
			outfit_id = "business_staff"
		elif "shopping" in role or "commerce" in role or "تسوق" in role or "تجارة" in role:
			outfit_id = "shopping_staff"
		elif "hotel" in role or "hospitality" in role or "فندق" in role:
			outfit_id = "hotel_staff"
		elif "restaurant" in role or "chef" in role or "مطعم" in role or "طباخ" in role:
			outfit_id = "restaurant_staff"
		elif "technology" in role or "tech" in role or "تقنية" in role:
			outfit_id = "technology_staff"
		elif "power" in role or "tower" in role or "برج القوة" in role:
			outfit_id = "power_staff"
		elif "noble" in role or "royal" in role or "نبيل" in role:
			outfit_id = "royal"
		# A player-selected outfit takes precedence over role/world defaults.
		# NPCs continue using deterministic role-based outfit selection.
		if is_player_character:
			var requested_outfit := str(appearance_profile.get("outfit_id", "")).to_lower().strip_edges()
			var allowed_player_outfits := ["civilian", "modern", "historical", "mythic", "hunter_staff", "royal", "adam_commander"]
			if allowed_player_outfits.has(requested_outfit):
				outfit_id = requested_outfit
		set_appearance(palette_index)
		set_outfit(outfit_id, palette_index)
		return
	# A failed/missing imported asset must not silently create primitive render
	# meshes inside the headless behavior-only safety test. Production profiles
	# never set this private QA flag and retain the normal visual fallback.
	if _is_headless_dummy_renderer() and bool(appearance_profile.get("_headless_character_safety_qa", false)):
		return
	_build_fallback(appearance_profile, palette_index)

func _load_imported_model(path: String) -> bool:
	# GLB files may be present on disk before Godot has registered their imported
	# resource metadata in a headless/runtime-only launch. Check the source file
	# directly, then let load() resolve the imported PackedScene.
	if not FileAccess.file_exists(path):
		return false
	if path == MIYAR_BASE_MODEL_PATH:
		imported_model = _load_mayar_from_package()
	else:
		var packed := load(path) as PackedScene
		if packed == null:
			push_warning("SYSTEM NPC: GLB scene could not be loaded: " + path)
			return false
		imported_model = packed.instantiate() as Node3D
	if imported_model == null:
		push_warning("SYSTEM NPC: model could not be instantiated: " + path)
		return false
	imported_model.name = "RiggedGLBCharacter"
	var imported_skeleton := _find_skeleton(imported_model)
	var imported_skeletons := _collect_skeleton_nodes(imported_model)
	if imported_skeleton == null or imported_skeletons.size() != 1 or imported_skeleton.get_bone_count() != 163:
		push_error("SYSTEM NPC: rejected model; expected exactly one 163-bone Skeleton3D: " + path)
		imported_model.queue_free()
		imported_model = null
		return false
	# Body type and age are independent profile dimensions. These scale presets
	# provide safe runtime variation while dedicated sculpted body meshes are
	# authored and validated; they are not a substitute for final anatomy work.
	var width_scale := 1.0
	var depth_scale := 1.0
	match body_type:
		"slim", "thin", "lean", "نحيف", "ضعيف":
			width_scale = 0.88
			depth_scale = 0.94
		"athletic", "رياضي":
			width_scale = 1.05
			depth_scale = 1.02
		"muscular", "strong", "قوي", "ضخم العضلات", "عضلي":
			width_scale = 1.13
			depth_scale = 1.08
		"heavy", "overweight", "stocky", "large", "بدين", "سمين", "ممتلئ", "ضخم":
			width_scale = 1.18
			depth_scale = 1.14
		"curvy", "ممتلئة":
			width_scale = 1.15
			depth_scale = 1.20
		"average", "medium", "متوسط", "متوسطة":
			pass
		_:
			push_warning("SYSTEM NPC: unknown body type '" + body_type + "'; using average proportions.")
	var stature := 1.0
	if height_type in ["short", "قصير", "قصيرة"]:
		stature = 0.92
	elif height_type in ["tall", "طويل", "طويلة"]:
		stature = 1.08
	# Age-specific proportions are generated from vertex-level mesh shaping
	# below. Do not uniformly scale an adult body and label it a child/elder.
	# Height selection remains an independent player customization dimension.
	appearance_profile["body_type"] = body_type
	appearance_profile["height_type"] = height_type
	appearance_profile["age_group"] = age_group
	imported_model.scale = Vector3(width_scale, stature, depth_scale)
	# The headless dummy renderer cannot enumerate imported skinned GLB surfaces
	# reliably (mesh_get_surface_count reports a null internal mesh despite a
	# valid source RID). Keep the imported hierarchy detached for rig/skin
	# validation; only real rendering backends attach it to the visible scene.
	# Android/desktop runtime visuals are unchanged.
	if not _is_headless_dummy_renderer():
		_sanitize_empty_mesh_instances(imported_model)
		add_child(imported_model)
	else:
		imported_model.set_meta("system_headless_detached_render_model", true)
	age_mesh_variant_status = "not_applicable" if age_group == "adult" else "pending_age_mesh_derivation"
	age_mesh_variant_mesh_count = 0
	if age_group != "adult":
		if _is_headless_dummy_renderer():
			# The headless CI renderer has no real mesh surface storage. Keep the
			# approved 163-bone source untouched here; run vertex deformation only
			# on a real rendering backend (Android/desktop) where Mesh surfaces exist.
			age_mesh_variant_status = "headless_mesh_derivation_skipped"
		else:
			age_mesh_variant_mesh_count = _apply_age_specific_mesh_variant(imported_model)
			if age_mesh_variant_mesh_count > 0:
				age_mesh_variant_status = "procedurally_deformed_skinned_mesh_child" if age_group == "child" else "procedurally_deformed_skinned_mesh_elder"
			else:
				age_mesh_variant_status = "failed_age_mesh_derivation"
				push_error("SYSTEM NPC: age-specific mesh derivation failed; master geometry remains visible for diagnosis.")
	animation_player = _find_animation_player(imported_model)
	if is_female_character:
		_attach_mayar_motion_drivers(imported_skeleton)
	else:
		_attach_adam_facial_driver(imported_skeleton)
	if animation_player == null:
		var rig_skeleton := _find_skeleton(imported_model)
		if is_instance_valid(rig_skeleton) and rig_skeleton.get_bone_count() == 163:
			rig_animation_controller = ADAM_RIG_CONTROLLER.new()
			rig_animation_controller.name = "Adam163RigAnimationController"
			add_child(rig_animation_controller)
			if not rig_animation_controller.call("configure", rig_skeleton):
				rig_animation_controller.queue_free()
				rig_animation_controller = null
	set_activity(current_activity)
	return true


func _apply_age_specific_mesh_variant(root_model: Node3D) -> int:
	if _is_headless_dummy_renderer():
		return 0
	# Derive age proportions in the imported model's LOCAL space. Do not call
	# global_transform here: configure() can run before every imported child
	# has entered the SceneTree, which otherwise floods CI with
	# "!is_inside_tree()" errors and stalls the NPC validation.
	var mesh_nodes := _collect_mesh_nodes(root_model)
	if mesh_nodes.is_empty():
		return 0

	var mesh_to_root: Dictionary = {}
	var min_y := INF
	var max_y := -INF
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	for node in mesh_nodes:
		var mesh_instance := node as MeshInstance3D
		if not is_instance_valid(mesh_instance):
			continue
		var relative_transform := _get_local_transform_relative(root_model, mesh_instance)
		mesh_to_root[mesh_instance.get_instance_id()] = relative_transform
		var mesh_resource: Mesh = mesh_instance.mesh
		if not is_instance_valid(mesh_resource):
			continue
		var source_mesh := mesh_resource as ArrayMesh
		if not is_instance_valid(source_mesh):
			continue
		var source_mesh_rid: RID = source_mesh.get_rid()
		if not source_mesh_rid.is_valid():
			continue
		var source_surface_count := source_mesh.get_surface_count()
		if source_surface_count < 1:
			continue
		for surface_index in range(source_surface_count):
			var arrays := source_mesh.surface_get_arrays(surface_index)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				var point := relative_transform * vertex
				min_y = minf(min_y, point.y)
				max_y = maxf(max_y, point.y)
				min_x = minf(min_x, point.x)
				max_x = maxf(max_x, point.x)
				min_z = minf(min_z, point.z)
				max_z = maxf(max_z, point.z)
	if max_y - min_y < 0.001:
		return 0

	var bounds := {
		"min": Vector3(min_x, min_y, min_z),
		"max": Vector3(max_x, max_y, max_z)
	}
	var changed_meshes := 0
	for node in mesh_nodes:
		var mesh_instance := node as MeshInstance3D
		if not is_instance_valid(mesh_instance):
			continue
		var mesh_resource: Mesh = mesh_instance.mesh
		if not is_instance_valid(mesh_resource):
			continue
		var source_mesh := mesh_resource as ArrayMesh
		if not is_instance_valid(source_mesh):
			continue
		var source_mesh_rid: RID = source_mesh.get_rid()
		if not source_mesh_rid.is_valid():
			continue
		var source_surface_count := source_mesh.get_surface_count()
		if source_surface_count < 1:
			continue
		var relative_transform: Transform3D = mesh_to_root.get(mesh_instance.get_instance_id(), Transform3D.IDENTITY)
		var inverse_mesh_transform := relative_transform.affine_inverse()
		var derived_mesh := ArrayMesh.new()
		derived_mesh.blend_shape_mode = source_mesh.blend_shape_mode
		for blend_shape_index in range(source_mesh.get_blend_shape_count()):
			derived_mesh.add_blend_shape(source_mesh.get_blend_shape_name(blend_shape_index))

		var changed_surfaces := 0
		for surface_index in range(source_surface_count):
			var arrays := source_mesh.surface_get_arrays(surface_index)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if vertices.is_empty():
				continue
			var original_vertices := vertices.duplicate()
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for vertex_index in range(vertices.size()):
				var root_point := relative_transform * original_vertices[vertex_index]
				var result := _deform_age_vertex(root_point, bounds)
				var deformed_root: Vector3 = result["position"]
				var scale_factors: Vector3 = result["scale"]
				vertices[vertex_index] = inverse_mesh_transform * deformed_root
				if normals.size() == vertices.size():
					var root_normal := relative_transform.basis * normals[vertex_index]
					root_normal = Vector3(
						root_normal.x / maxf(absf(scale_factors.x), 0.01),
						root_normal.y / maxf(absf(scale_factors.y), 0.01),
						root_normal.z / maxf(absf(scale_factors.z), 0.01)
					).normalized()
					normals[vertex_index] = (inverse_mesh_transform.basis * root_normal).normalized()
			arrays[Mesh.ARRAY_VERTEX] = vertices
			if normals.size() == vertices.size():
				arrays[Mesh.ARRAY_NORMAL] = normals

			var blend_shape_arrays: Array = source_mesh.surface_get_blend_shape_arrays(surface_index)
			for blend_shape_index in range(blend_shape_arrays.size()):
				var shape_arrays: Array = blend_shape_arrays[blend_shape_index]
				var shape_vertices: PackedVector3Array = shape_arrays[Mesh.ARRAY_VERTEX]
				if shape_vertices.size() != original_vertices.size():
					continue
				for vertex_index in range(shape_vertices.size()):
					var base_root := relative_transform * original_vertices[vertex_index]
					var local_delta: Vector3 = shape_vertices[vertex_index]
					var root_delta := relative_transform.basis * local_delta
					var base_deformed: Vector3 = _deform_age_vertex(base_root, bounds)["position"]
					var target_deformed: Vector3 = _deform_age_vertex(base_root + root_delta, bounds)["position"]
					var transformed_delta := target_deformed - base_deformed
					shape_vertices[vertex_index] = inverse_mesh_transform.basis * transformed_delta
				shape_arrays[Mesh.ARRAY_VERTEX] = shape_vertices
				blend_shape_arrays[blend_shape_index] = shape_arrays

			derived_mesh.add_surface_from_arrays(
				source_mesh.surface_get_primitive_type(surface_index),
				arrays,
				blend_shape_arrays
			)
			var new_surface := derived_mesh.get_surface_count() - 1
			derived_mesh.surface_set_material(new_surface, source_mesh.surface_get_material(surface_index))
			derived_mesh.surface_set_name(new_surface, source_mesh.surface_get_name(surface_index))
			changed_surfaces += 1

		if changed_surfaces > 0:
			mesh_instance.mesh = derived_mesh
			changed_meshes += 1
	return changed_meshes


func _get_local_transform_relative(root_model: Node3D, node: Node3D) -> Transform3D:
	# Compose local Node3D transforms from a mesh up to the imported model root.
	# This is deterministic both before and after SceneTree entry.
	var result := Transform3D.IDENTITY
	var current: Node = node
	while current != null and current != root_model:
		if current is Node3D:
			result = (current as Node3D).transform * result
		current = current.get_parent()
	return result


func _deform_age_vertex(point: Vector3, bounds: Dictionary) -> Dictionary:
	var minimum: Vector3 = bounds["min"]
	var maximum: Vector3 = bounds["max"]
	var height := maxf(maximum.y - minimum.y, 0.001)
	var normalized_height := clampf((point.y - minimum.y) / height, 0.0, 1.0)
	var center_x := (minimum.x + maximum.x) * 0.5
	var center_z := (minimum.z + maximum.z) * 0.5
	var result := point
	var factors := Vector3.ONE

	if age_group == "child":
		# Child proportions: larger cranium and shorter torso/limbs. This is vertex-level shaping, not uniform scaling.
		if normalized_height < 0.48:
			factors.y = 0.90
			factors.x = 0.96
			factors.z = 0.96
			result.y = minimum.y + (point.y - minimum.y) * factors.y
			result.x = center_x + (point.x - center_x) * factors.x
			result.z = center_z + (point.z - center_z) * factors.z
		elif normalized_height < 0.72:
			factors.y = 0.88
			factors.x = 0.94
			factors.z = 0.94
			var leg_height := height * 0.48 * 0.90
			result.y = minimum.y + leg_height + (point.y - (minimum.y + height * 0.48)) * factors.y
			result.x = center_x + (point.x - center_x) * factors.x
			result.z = center_z + (point.z - center_z) * factors.z
		else:
			var head_weight := _age_smooth_band(0.70, 0.88, normalized_height)
			factors.y = lerpf(1.0, 1.04, head_weight)
			factors.x = lerpf(1.0, 1.12, head_weight)
			factors.z = lerpf(1.0, 1.10, head_weight)
			var body_height := height * (0.48 * 0.90 + 0.24 * 0.88)
			result.y = minimum.y + body_height + (point.y - (minimum.y + height * 0.72)) * factors.y
			result.x = center_x + (point.x - center_x) * factors.x
			result.z = center_z + (point.z - center_z) * factors.z
	elif age_group == "elder":
		# Elder proportions: slightly narrowed shoulders/limbs, compressed
		# upper torso and a gentle forward stoop. Skeleton and skinning stay fixed.
		var upper_body_weight := _age_smooth_band(0.48, 0.82, normalized_height)
		var head_weight := _age_smooth_band(0.78, 0.94, normalized_height)
		factors.x = lerpf(1.0, 0.95, upper_body_weight)
		factors.y = lerpf(1.0, 0.97, upper_body_weight)
		factors.z = lerpf(1.0, 0.96, upper_body_weight)
		result.x = center_x + (point.x - center_x) * factors.x
		result.y = point.y - upper_body_weight * height * 0.012
		# Godot character forward is -Z; the stoop is deliberately subtle.
		result.z = point.z - upper_body_weight * height * 0.025 - head_weight * height * 0.012
	return {"position": result, "scale": factors}


func _age_smooth_band(start_value: float, end_value: float, value: float) -> float:
	var t := clampf((value - start_value) / maxf(end_value - start_value, 0.001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _load_mayar_from_package() -> Node3D:
	# Load the untouched Mayar 163-bone GLB directly from the checked-in ZIP.
	# No generated substitute is used and the source archive is never modified.
	var zip_reader := ZIPReader.new()
	if zip_reader.open(MIYAR_BASE_MODEL_PATH) != OK:
		push_error("SYSTEM NPC: could not open Mayar 163-bone import package.")
		return null
	if not zip_reader.get_files().has(MIYAR_PACKAGE_MEMBER):
		zip_reader.close()
		push_error("SYSTEM NPC: original Mayar GLB is missing from the import package.")
		return null
	var glb_bytes := zip_reader.read_file(MIYAR_PACKAGE_MEMBER)
	zip_reader.close()
	if glb_bytes.size() < 20 or glb_bytes.slice(0, 4).get_string_from_ascii() != "glTF":
		push_error("SYSTEM NPC: Mayar package member is not a valid GLB binary.")
		return null
	var declared_size := int(glb_bytes.decode_u32(8))
	if declared_size != glb_bytes.size():
		push_error("SYSTEM NPC: Mayar GLB header size does not match its byte length.")
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var parse_error := document.append_from_buffer(glb_bytes, "res://assets/characters/", state)
	if parse_error != OK:
		push_error("SYSTEM NPC: Godot failed to parse Mayar GLB from ZIP. Error: " + str(parse_error))
		return null
	var generated := document.generate_scene(state)
	if generated == null:
		push_error("SYSTEM NPC: Godot failed to generate Mayar scene from ZIP.")
		return null
	return generated as Node3D


func _attach_mayar_motion_drivers(skeleton: Skeleton3D) -> void:
	var idle_script := load(MAYAR_IDLE_SCRIPT_PATH) as Script
	if idle_script != null:
		mayar_idle_controller = Node.new()
		mayar_idle_controller.name = "MayarProceduralIdle"
		mayar_idle_controller.set_script(idle_script)
		mayar_idle_controller.set("animation_player", animation_player)
		# Assign the verified rig before add_child() invokes _ready(). The
		# deferred initializer must never observe an empty Skeleton3D reference.
		mayar_idle_controller.set("skeleton", skeleton)
		if mayar_idle_controller.has_method("bind_skeleton"):
			mayar_idle_controller.call("bind_skeleton", skeleton)
		add_child(mayar_idle_controller)
	else:
		push_warning("SYSTEM NPC: Mayar idle controller script is missing.")
	var facial_script := load(MAYAR_FACIAL_SCRIPT_PATH) as Script
	if facial_script != null:
		mayar_facial_controller = Node.new()
		mayar_facial_controller.name = "MayarFacialMotion"
		mayar_facial_controller.set_script(facial_script)
		# Match the idle controller: the rig reference is present before _ready().
		mayar_facial_controller.set("skeleton", skeleton)
		if mayar_facial_controller.has_method("bind_skeleton"):
			mayar_facial_controller.call("bind_skeleton", skeleton)
		add_child(mayar_facial_controller)
	else:
		push_warning("SYSTEM NPC: Mayar facial controller script is missing.")


func _attach_adam_facial_driver(skeleton: Skeleton3D) -> void:
	var facial_script := load(ADAM_FACIAL_SCRIPT_PATH) as Script
	if facial_script == null:
		push_warning("SYSTEM NPC: Adam facial motion script is missing.")
		return
	adam_facial_controller = Node.new()
	adam_facial_controller.name = "AdamFacialMotion"
	adam_facial_controller.set_script(facial_script)
	adam_facial_controller.set("skeleton", skeleton)
	add_child(adam_facial_controller)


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
	var normalized_activity := value.to_lower()
	if is_instance_valid(adam_facial_controller):
		adam_facial_controller.call("set_talking", normalized_activity in ["talk", "speak", "speaking", "present", "explain", "يتكلم", "كلام", "شرح"])
	if is_instance_valid(mayar_idle_controller):
		var activity := value.to_lower()
		var mayar_action: StringName = &"idle"
		if activity in ["walk", "work", "eat", "socialize", "wander", "travel"]:
			mayar_action = &"walk"
		elif activity in ["talk", "speak", "speaking", "يتكلم", "كلام"]:
			mayar_action = &"talk"
		elif activity in ["present", "explain", "شرح"]:
			mayar_action = &"present"
		# The imported base GLB may start an idle clip automatically. That clip
		# owns the skeleton and makes MayarIdleMotion intentionally pause, which
		# would suppress guide gestures forever. The current source has no
		# authored talk/presentation clips, so release the skeleton to the
		# procedural 163-bone driver whenever a guide action is requested.
		if mayar_action in [&"talk", &"present"] and is_instance_valid(animation_player):
			# Stop playback and deactivate the imported player while the procedural
			# guide controller owns the 163-bone rig. stop() alone can leave the
			# AnimationPlayer active in the imported scene and competing for poses.
			animation_player.stop()
			animation_player.active = false
		mayar_idle_controller.set_process(true)
		mayar_idle_controller.call("set_action", mayar_action)
		if is_instance_valid(mayar_facial_controller):
			mayar_facial_controller.call("set_talking", mayar_action == &"talk" or mayar_action == &"present")
		return
	if is_instance_valid(fallback_model):
		fallback_model.call("set_activity", value)
		return
	if is_instance_valid(rig_animation_controller):
		rig_animation_controller.call("set_activity", value)
		return
	if not is_instance_valid(animation_player):
		return
	var requested := value.to_lower()
	var candidates: Array[String] = ["Idle_Breathing", "Idle"]
	if requested in ["run", "sprint", "running", "evade"]:
		candidates = ["Run_Cycle", "Run", "Running"]
	elif requested in ["walk", "work", "eat", "socialize", "wander", "travel"]:
		candidates = ["Walk_Cycle", "Walk", "Walking"]
	elif requested in ["defend", "block", "protect"]:
		candidates = ["Block_Animation", "Block"]
	elif requested in ["jump", "leap"]:
		candidates = ["Jump_Animation", "Jump"]
	elif requested in ["attack", "combat", "fight"]:
		candidates = ["Attack_Animation", "Attack"]
	var available := animation_player.get_animation_list()
	for candidate in candidates:
		for animation_name in available:
			if str(animation_name).to_lower() == candidate.to_lower():
				# Population and companion managers may request the same activity
				# every frame. Keep the current clip running instead of resetting
				# its playback position on every update.
				if animation_player.current_animation == animation_name and animation_player.is_playing():
					return
				animation_player.play(animation_name)
				return
	# Never default to the first imported clip: it may be an attack animation.
	for animation_name in available:
		if "idle" in str(animation_name).to_lower():
			animation_player.play(animation_name)
			return
	push_warning("SYSTEM NPC: no safe animation clip for activity " + value)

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
	var eye_color := _resolve_eye_color(str(appearance_profile.get("eye_color", "blue")))
	var face_shape := str(appearance_profile.get("face_shape", appearance_profile.get("face", ""))).to_lower()
	if face_shape.is_empty():
		var face_variants := ["balanced", "sharp", "soft", "wide", "long", "round", "heart"]
		face_shape = face_variants[posmod(variant_index, face_variants.size())]
	set_face_shape(face_shape)
	var lip_color := Color8(150, 78, 75)
	var sclera_color := Color8(238, 232, 218)
	eye_mesh_count = 0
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
		# The creator status counts iris geometry only. Sclera, pupils, and
		# catchlights are separate eye components and must not inflate this value.
		if is_iris and _has_authored_mesh_geometry(mesh_node):
			eye_mesh_count += 1
		if is_skin:
			_apply_pbr_tint(mesh_node, skin_color)
		elif is_hair:
			_apply_pbr_tint(mesh_node, hair_color)
		elif is_iris:
			_apply_pbr_tint(mesh_node, eye_color)
		elif is_pupil:
			_apply_pbr_tint(mesh_node, Color8(8, 7, 8))
		elif is_sclera:
			_apply_pbr_tint(mesh_node, sclera_color)
		elif is_lip:
			_apply_pbr_tint(mesh_node, lip_color)
		elif is_highlight:
			_apply_pbr_tint(mesh_node, Color8(255, 248, 232))
	var hair_rig := _find_skeleton(imported_model)
	if is_instance_valid(hair_rig):
		_apply_hair_style(hair_rig, hair_color)
	# Apply the selected facial-hair profile through authored beard/moustache
	# meshes only. Missing geometry remains pending; no primitive beard is faked.
	set_beard_style(str(appearance_profile.get("beard_style", "none")))

## Changes the overall facial silhouette through the head and jaw rig controls.
## The seven profiles are lightweight and safe to apply during character creation.
func set_face_shape(shape_id: String) -> void:
	var face_shape := shape_id.to_lower()
	appearance_profile["face_shape"] = face_shape
	var skeleton := _find_skeleton(imported_model) if is_instance_valid(imported_model) else null
	if not is_instance_valid(skeleton):
		appearance_profile["face_shape_application_status"] = "pending_required_head_jaw_bones"
		return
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
	var jaw_bone := skeleton.find_bone("jaw")
	if head_bone < 0 or jaw_bone < 0:
		appearance_profile["face_shape_application_status"] = "pending_required_head_jaw_bones"
		return
	# Reset both controls before applying a new preset so changing face shape
	# does not accumulate scaling from the previously selected preset.
	skeleton.set_bone_pose_scale(head_bone, Vector3.ONE)
	skeleton.set_bone_pose_scale(jaw_bone, Vector3.ONE)
	skeleton.set_bone_pose_scale(head_bone, face_scale)
	skeleton.set_bone_pose_scale(jaw_bone, jaw_scale)
	appearance_profile["face_shape"] = face_shape
	appearance_profile["face_shape_application_status"] = "bone_pose_applied_not_sculpted_mesh"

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
	if is_instance_valid(mayar_facial_controller):
		mayar_facial_controller.call("set_expression", StringName(expression.to_lower()))
		return
	if is_instance_valid(adam_facial_controller):
		adam_facial_controller.call("set_expression", StringName(expression.to_lower()))
		return
	var skeleton := _find_skeleton(imported_model) if is_instance_valid(imported_model) else null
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
			if brow_left >= 0:
				skeleton.set_bone_pose_rotation(brow_left, Quaternion(Vector3.RIGHT, -0.08))
			if brow_right >= 0:
				skeleton.set_bone_pose_rotation(brow_right, Quaternion(Vector3.RIGHT, -0.08))
		"angry", "غاضب":
			if brow_left >= 0:
				skeleton.set_bone_pose_rotation(brow_left, Quaternion(Vector3.RIGHT, 0.18))
			if brow_right >= 0:
				skeleton.set_bone_pose_rotation(brow_right, Quaternion(Vector3.RIGHT, 0.18))
		"surprised", "مندهش":
			if jaw >= 0:
				skeleton.set_bone_pose_rotation(jaw, Quaternion(Vector3.RIGHT, -0.22))
			if brow_left >= 0:
				skeleton.set_bone_pose_rotation(brow_left, Quaternion(Vector3.RIGHT, -0.20))
			if brow_right >= 0:
				skeleton.set_bone_pose_rotation(brow_right, Quaternion(Vector3.RIGHT, -0.20))
		"sad", "حزين":
			if brow_left >= 0:
				skeleton.set_bone_pose_rotation(brow_left, Quaternion(Vector3.RIGHT, -0.12))
			if brow_right >= 0:
				skeleton.set_bone_pose_rotation(brow_right, Quaternion(Vector3.RIGHT, 0.12))
		"talking", "يتكلم":
			if jaw >= 0:
				skeleton.set_bone_pose_rotation(jaw, Quaternion(Vector3.RIGHT, -0.12))
		"fear", "afraid", "خائف":
			if jaw >= 0:
				skeleton.set_bone_pose_rotation(jaw, Quaternion(Vector3.RIGHT, -0.10))
			if brow_left >= 0:
				skeleton.set_bone_pose_rotation(brow_left, Quaternion(Vector3.RIGHT, -0.24))
			if brow_right >= 0:
				skeleton.set_bone_pose_rotation(brow_right, Quaternion(Vector3.RIGHT, -0.24))
		"confused", "حائر", "محتار":
			if brow_left >= 0:
				skeleton.set_bone_pose_rotation(brow_left, Quaternion(Vector3.RIGHT, -0.16))
			if brow_right >= 0:
				skeleton.set_bone_pose_rotation(brow_right, Quaternion(Vector3.RIGHT, 0.08))
		"determined", "مصمم", "عازم":
			if brow_left >= 0:
				skeleton.set_bone_pose_rotation(brow_left, Quaternion(Vector3.RIGHT, 0.12))
			if brow_right >= 0:
				skeleton.set_bone_pose_rotation(brow_right, Quaternion(Vector3.RIGHT, 0.12))
		"blink", "رمش":
			if eye_left >= 0:
				skeleton.set_bone_pose_scale(eye_left, Vector3(1.0, 0.12, 1.0))
			if eye_right >= 0:
				skeleton.set_bone_pose_scale(eye_right, Vector3(1.0, 0.12, 1.0))

## Directs both eye control bones for gaze tracking. Values are clamped to avoid
## unnatural rotations; call from dialogue, attention, or look-at systems.
func set_eye_direction(direction: Vector2) -> void:
	if is_instance_valid(mayar_facial_controller):
		mayar_facial_controller.call("set_eye_direction", direction)
		return
	if is_instance_valid(adam_facial_controller):
		adam_facial_controller.call("set_eye_direction", direction)
		return
	var skeleton := _find_skeleton(imported_model) if is_instance_valid(imported_model) else null
	if not is_instance_valid(skeleton):
		return
	var horizontal := clampf(direction.x, -1.0, 1.0) * 0.28
	var vertical := clampf(direction.y, -1.0, 1.0) * 0.18
	for bone_name in ["eye.L", "eye.R"]:
		var bone_index := skeleton.find_bone(bone_name)
		if bone_index >= 0:
			var yaw := Quaternion(Vector3.UP, horizontal)
			var pitch := Quaternion(Vector3.RIGHT, -vertical)
			skeleton.set_bone_pose_rotation(bone_index, yaw * pitch)

func set_outfit(outfit_id: String, variant_index: int = 0) -> void:
	selected_outfit_id = outfit_id.to_lower()
	outfit_mesh_count = 0
	outfit_authored_mesh_count = 0
	appearance_profile["outfit_id"] = selected_outfit_id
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
		"power_staff": [Color8(37, 38, 44), Color8(101, 37, 35), Color8(116, 83, 31), Color8(58, 61, 68)],
		"mayar_commander": [Color8(18, 34, 61), Color8(28, 54, 83), Color8(43, 63, 86), Color8(70, 79, 96)],
		"adam_commander": [Color8(27, 29, 35), Color8(43, 45, 53), Color8(75, 37, 39), Color8(93, 78, 57)]
	}
	var choices: Array = palettes.get(selected_outfit_id, palettes["civilian"])
	var cloth_color: Color = choices[posmod(variant_index, choices.size())]
	outfit_mesh_count = 0
	outfit_authored_mesh_count = 0
	for node in _collect_mesh_nodes(imported_model):
		var mesh_node := node as MeshInstance3D
		var part_name := mesh_node.name.to_lower()
		var is_authored_outfit := (part_name.begins_with("garment_") or part_name.begins_with("clothing_") or part_name.begins_with("armor_") or part_name.begins_with("wardrobe_") or part_name.begins_with("accessory_")) and _has_authored_mesh_geometry(mesh_node)
		if is_authored_outfit:
			var selected_name := selected_outfit_id.replace("-", "_").replace(" ", "_")
			var outfit_match := part_name.begins_with("garment_" + selected_name) or part_name.begins_with("clothing_" + selected_name) or part_name.begins_with("armor_" + selected_name) or part_name.begins_with("wardrobe_" + selected_name) or part_name.begins_with("accessory_" + selected_name)
			mesh_node.visible = outfit_match
			if outfit_match:
				outfit_authored_mesh_count += 1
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
			outfit_mesh_count += 1
			_apply_pbr_tint(mesh_node, tint)
		# A tintable body/base mesh is not proof of a real garment asset.
		# Count only explicitly authored garment/armor/accessory mesh names.

## Tint imported surfaces without discarding their authored PBR maps. The old
## material_override path replaced albedo/normal/roughness textures and made
## realistic source assets look flat; per-surface duplicates preserve those maps.
func _is_headless_dummy_renderer() -> bool:
	return DisplayServer.get_name().to_lower() == "headless"


func _apply_pbr_tint(mesh_node: MeshInstance3D, tint: Color) -> void:
	if _is_headless_dummy_renderer():
		return
	if not is_instance_valid(mesh_node):
		return
	# Imported GLBs can contain placeholder MeshInstance3D nodes whose Mesh
	# resource is missing or whose rendering RID was never created. Skip these
	# nodes before asking Godot's rendering backend for surface metadata.
	if bool(mesh_node.get_meta("system_empty_mesh_sanitized", false)):
		return
	var mesh_resource: Mesh = mesh_node.mesh
	if not is_instance_valid(mesh_resource):
		return
	var mesh_rid: RID = mesh_resource.get_rid()
	if not mesh_rid.is_valid():
		return
	var surface_count := mesh_resource.get_surface_count()
	if surface_count <= 0:
		return
	for surface_index in range(surface_count):
		var source_material := mesh_node.get_surface_override_material(surface_index)
		if source_material == null:
			source_material = mesh_resource.surface_get_material(surface_index)
		if source_material is StandardMaterial3D:
			var material_copy := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
			material_copy.albedo_color = tint
			mesh_node.set_surface_override_material(surface_index, material_copy)

func _sanitize_empty_mesh_instances(root: Node) -> void:
	for child in root.get_children():
		if child is MeshInstance3D:
			var mesh_node := child as MeshInstance3D
			# Read the property once. The imported scene may contain freed or
			# invalid placeholder resources; never dereference the node property
			# again after the validity check.
			var mesh_resource: Mesh = mesh_node.mesh
			var replace_mesh := not is_instance_valid(mesh_resource)
			if not replace_mesh:
				var mesh_rid: RID = mesh_resource.get_rid()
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
			else:
				# Some imported GLB surfaces intentionally have no authored material.
				# Give only those empty slots a neutral per-instance material before
				# the model enters the SceneTree. Authored PBR materials/textures stay
				# untouched, and the normal tint pass can duplicate this fallback.
				var surface_count := mesh_resource.get_surface_count()
				for surface_index in range(surface_count):
					var surface_material: Material = mesh_node.get_surface_override_material(surface_index)
					if surface_material == null:
						surface_material = mesh_resource.surface_get_material(surface_index)
					if surface_material == null:
						var fallback_material := StandardMaterial3D.new()
						fallback_material.albedo_color = Color.WHITE
						fallback_material.roughness = 0.82
						mesh_node.set_surface_override_material(surface_index, fallback_material)
						print("SYSTEM NPC: assigned fallback material to empty GLB surface: ", str(mesh_node.get_path()), " surface=", surface_index)
		_sanitize_empty_mesh_instances(child)

func _collect_mesh_nodes(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child in root.get_children():
		if child is MeshInstance3D:
			var mesh_node := child as MeshInstance3D
			# Sanitized empty meshes intentionally carry a valid empty ArrayMesh
			# resource so the scene remains stable. Never ask the headless renderer
			# for a surface count on that empty placeholder RID.
			var mesh_resource: Mesh = mesh_node.mesh
			if is_instance_valid(mesh_resource) and not bool(mesh_node.get_meta("system_empty_mesh_sanitized", false)):
				var mesh_rid: RID = mesh_resource.get_rid()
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

func _resolve_eye_color(value: String = "") -> Color:
	match value.to_lower().strip_edges():
		"brown", "بني": return Color8(104, 64, 35)
		"green", "أخضر": return Color8(55, 125, 76)
		"gray", "رمادي": return Color8(116, 132, 145)
		"hazel", "عسلي": return Color8(151, 111, 54)
		"blue", "أزرق": return Color8(45, 112, 174)
		_: return Color8(45, 112, 174)

func set_eye_color(color_id: String) -> void:
	appearance_profile["eye_color"] = color_id
	# Count and tint iris geometry only. Sclera/whole-eye meshes must never be
	# counted as an iris or recolored with the selected iris pigment.
	eye_mesh_count = 0
	if not is_instance_valid(imported_model):
		return
	var iris_color := _resolve_eye_color(color_id)
	for node in _collect_mesh_nodes(imported_model):
		var mesh_node := node as MeshInstance3D
		var part_name := mesh_node.name.to_lower()
		if "iris" in part_name and _has_authored_mesh_geometry(mesh_node):
			eye_mesh_count += 1
			_apply_pbr_tint(mesh_node, iris_color)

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
			_apply_pbr_tint(mesh_node, selected_color)
	if not appearance_profile.has("beard_color"):
		_apply_facial_hair(_find_skeleton(imported_model), selected_color)

func set_hair_style(style_id: String) -> void:
	hair_style = _normalize_hair_style(style_id)
	appearance_profile["hair_style"] = hair_style
	if is_instance_valid(fallback_model) and fallback_model.has_method("set_hair_style"):
		fallback_model.call("set_hair_style", hair_style)
		return
	var skeleton := _find_skeleton(imported_model) if is_instance_valid(imported_model) else null
	if is_instance_valid(skeleton):
		_apply_hair_style(skeleton, _resolve_hair_color(str(appearance_profile.get("hair_color", "black"))))

func _has_authored_mesh_geometry(mesh_node: MeshInstance3D) -> bool:
	# Godot 4.3's headless dummy renderer may expose a valid RID while its
	# internal mesh surface storage is absent. Character QA still validates
	# skeletons in headless mode, but surface inspection belongs to the real
	# renderer path only. This avoids mesh_get_surface_count null backend errors.
	if _is_headless_dummy_renderer():
		return false
	if not is_instance_valid(mesh_node) or bool(mesh_node.get_meta("system_empty_mesh_sanitized", false)):
		return false
	var mesh_resource: Mesh = mesh_node.mesh
	if not is_instance_valid(mesh_resource) or not (mesh_resource is ArrayMesh):
		return false
	return mesh_resource.get_surface_count() > 0


func _apply_hair_style(skeleton: Skeleton3D, color: Color) -> void:
	# Do not synthesize hair from capsules/spheres on a realistic human head.
	# A requested style is considered applied only when a style-specific,
	# authored mesh with real geometry exists. Also inspect empty MeshInstance3D
	# nodes so a generic/null-mesh placeholder cannot remain visible by default.
	if is_instance_valid(hairstyle_attachment):
		hairstyle_attachment.queue_free()
	hairstyle_attachment = null
	hairstyle_mesh_count = 0
	hairstyle_variant_mesh_count = 0
	if not is_instance_valid(imported_model):
		return
	var requested_style := _normalize_hair_style(str(appearance_profile.get("hair_style", hair_style)))
	var pending_nodes: Array[Node] = [imported_model]
	while not pending_nodes.is_empty():
		var current: Node = pending_nodes.pop_back()
		for child in current.get_children():
			pending_nodes.append(child)
			if not (child is MeshInstance3D):
				continue
			var mesh_node := child as MeshInstance3D
			var part_name := mesh_node.name.to_lower()
			if not ("hair" in part_name) or ("facial" in part_name):
				continue
			var has_geometry := _has_authored_mesh_geometry(mesh_node)
			if has_geometry:
				hairstyle_mesh_count += 1
			var style_match := has_geometry and (
				("hair_" + requested_style) in part_name
				or ("hairstyle_" + requested_style) in part_name
				or part_name.ends_with("_" + requested_style)
			)
			mesh_node.visible = style_match
			if style_match:
				hairstyle_variant_mesh_count += 1
				_apply_pbr_tint(mesh_node, color)

func set_beard_style(style_id: String) -> void:
	var normalized := style_id.to_lower().strip_edges()
	if normalized in ["none", "بدون", "لا شيء", "لا توجد"]:
		normalized = "none"
	elif normalized in ["stubble", "خفيفة", "لحية خفيفة"]:
		normalized = "stubble"
	elif normalized in ["short", "قصيرة", "لحية قصيرة"]:
		normalized = "short"
	elif normalized in ["full", "كاملة", "لحية كاملة"]:
		normalized = "full"
	elif normalized in ["goatee", "سكسوكة"]:
		normalized = "goatee"
	elif normalized in ["mustache", "شارب", "شنب"]:
		normalized = "mustache"
	else:
		normalized = "none"
	appearance_profile["beard_style"] = normalized
	var skeleton := _find_skeleton(imported_model) if is_instance_valid(imported_model) else null
	if is_instance_valid(skeleton):
		_apply_facial_hair(skeleton, _resolve_hair_color(str(appearance_profile.get("beard_color", appearance_profile.get("hair_color", "black")))))

func set_beard_color(color_id: String) -> void:
	appearance_profile["beard_color"] = color_id
	var skeleton := _find_skeleton(imported_model) if is_instance_valid(imported_model) else null
	if is_instance_valid(skeleton):
		_apply_facial_hair(skeleton, _resolve_hair_color(color_id))

func _apply_facial_hair(skeleton: Skeleton3D, color: Color) -> void:
	# Facial hair must be authored strand/mesh geometry, not overlapping
	# primitive spheres. Keep the style request in the profile, and report it
	# pending until a real beard asset is attached to the Adam source character.
	if is_instance_valid(facial_hair_attachment):
		facial_hair_attachment.queue_free()
	facial_hair_attachment = null
	facial_hair_mesh_count = 0
	var gender := str(appearance_profile.get("gender", appearance_profile.get("appearance", "male"))).to_lower()
	if gender in ["female", "woman", "girl", "أنثى", "بنت", "امرأة"]:
		return
	if not is_instance_valid(imported_model):
		return
	var requested_style := str(appearance_profile.get("beard_style", "none")).to_lower()
	for node in _collect_mesh_nodes(imported_model):
		var mesh_node := node as MeshInstance3D
		var part_name := mesh_node.name.to_lower()
		var is_facial_hair := "beard" in part_name or "mustache" in part_name or "moustache" in part_name
		if not is_facial_hair:
			continue
		var has_geometry := _has_authored_mesh_geometry(mesh_node)
		var style_match := has_geometry and requested_style != "none" and (
			("beard_" + requested_style) in part_name
			or ("mustache_" + requested_style) in part_name
			or ("moustache_" + requested_style) in part_name
			or part_name.ends_with("_" + requested_style)
		)
		mesh_node.visible = style_match
		if style_match:
			facial_hair_mesh_count += 1
			_apply_pbr_tint(mesh_node, color)

func get_character_status() -> Dictionary:
	var skeleton_count := 0
	var bone_count := 0
	var mesh_count := 0
	var face_mesh_count := 0
	var clip_names: Array[String] = []
	var facial_control_bones: Array[String] = []
	if is_instance_valid(imported_model):
		for node in _collect_skeleton_nodes(imported_model):
			skeleton_count += 1
			var rig := node as Skeleton3D
			bone_count = maxi(bone_count, rig.get_bone_count())
			for bone_name in ["head", "jaw", "eye.L", "eye.R", "brow.L", "brow.R"]:
				if rig.find_bone(bone_name) >= 0 and not facial_control_bones.has(bone_name):
					facial_control_bones.append(bone_name)
		for node in _collect_mesh_nodes(imported_model):
			mesh_count += 1
			var mesh_node := node as MeshInstance3D
			var part_name := mesh_node.name.to_lower()
			if ("face" in part_name or "head" in part_name or "nose" in part_name or "ear" in part_name or "cheek" in part_name or "lip" in part_name or "mouth" in part_name or "jaw" in part_name) and _has_authored_mesh_geometry(mesh_node):
				face_mesh_count += 1
		if is_instance_valid(animation_player):
			for clip_name in animation_player.get_animation_list():
				clip_names.append(str(clip_name))
	var has_imported_rig := is_instance_valid(imported_model)
	var rig_validation_passed := has_imported_rig and skeleton_count == 1 and bone_count == 163
	var rig_status := "unverified_no_skeleton"
	if rig_validation_passed:
		rig_status = "verified_163_bone"
	elif has_imported_rig and skeleton_count > 0:
		rig_status = "rejected_wrong_bone_count"
	elif not has_imported_rig:
		rig_status = "unverified_fallback"
	if is_female_character and not has_imported_rig:
		rig_status = "pending_miyar_163_bone_base"
	return {
		"model_source": "glb" if has_imported_rig else "procedural_fallback",
		"rig_validation_passed": rig_validation_passed,
		"rig_status": rig_status,
		"gender": "female" if is_female_character else "male",
		"model_path": selected_model_path,
		"has_animation_player": is_instance_valid(animation_player),
		"skeleton_count": skeleton_count,
		"bone_count": bone_count,
		"mesh_instance_count": mesh_count,
		"face_mesh_count": face_mesh_count,
		"face_asset_status": "named_face_part_meshes_found_not_quality_verified" if face_mesh_count > 0 else "pending_real_face_asset",
		"face_asset_quality_verified": false,
		"face_reference_reconstruction_status": "not_implemented",
		"face_sculpt_status": "not_verified_as_final_realistic_sculpt",
		"face_shape_application_status": str(appearance_profile.get("face_shape_application_status", "pending_required_head_jaw_bones")),
		"animation_clips": clip_names,
		"facial_control_bones": facial_control_bones,
		"facial_controls_complete": facial_control_bones.has("head") and facial_control_bones.has("jaw") and facial_control_bones.has("eye.L") and facial_control_bones.has("eye.R") and (not is_female_character or (facial_control_bones.has("brow.L") and facial_control_bones.has("brow.R"))),
		"facial_motion_driver": "mayar" if is_instance_valid(mayar_facial_controller) else ("adam" if is_instance_valid(adam_facial_controller) else "none"),
		"facial_motion_bone_count": mayar_facial_controller.call("get_cached_face_bone_count") if is_instance_valid(mayar_facial_controller) else (adam_facial_controller.call("get_cached_face_bone_count") if is_instance_valid(adam_facial_controller) else 0),
		"mayar_idle_motion_ready": is_instance_valid(mayar_idle_controller) and bool(mayar_idle_controller.get("_initialized")),
		"mayar_facial_motion_ready": is_instance_valid(mayar_facial_controller) and bool(mayar_facial_controller.get("_initialized")),
		"eye_mesh_count": eye_mesh_count,
		"eye_color_asset_status": "named_eye_meshes_found_not_quality_verified" if eye_mesh_count > 0 else "pending_real_eye_meshes",
		"eye_asset_quality_verified": false,
		"eye_iris_mesh_count": eye_mesh_count,
		"eye_color_application_status": "tinted_named_iris_meshes" if eye_mesh_count > 0 else "pending_real_iris_mesh",
		"face_shape": str(appearance_profile.get("face_shape", "balanced")),
		"skin_tone": str(appearance_profile.get("skin_tone", "palette")),
		"hair_color": str(appearance_profile.get("hair_color", "palette")),
		"hair_style": hair_style,
		"hairstyle_mesh_count": hairstyle_mesh_count,
		"hairstyle_variant_mesh_count": hairstyle_variant_mesh_count,
		"hair_style_application_status": "authored_style_mesh_found_not_quality_verified" if hairstyle_variant_mesh_count > 0 else "pending_style_specific_hair_geometry",
		"beard_style": str(appearance_profile.get("beard_style", "none")),
		"facial_hair_mesh_count": facial_hair_mesh_count,
		"facial_hair_asset_status": "named_facial_hair_meshes_found_not_quality_verified" if facial_hair_mesh_count > 0 else "pending_real_beard_asset",
		"facial_hair_asset_quality_verified": false,
		"hair_asset_status": "named_hair_meshes_found_not_quality_verified" if hairstyle_mesh_count > 0 else "pending_real_hair_asset",
		"hair_asset_quality_verified": false,
		"outfit_id": selected_outfit_id,
		"outfit_mesh_count": outfit_mesh_count,
		"outfit_tinted_mesh_count": outfit_mesh_count,
		"outfit_authored_mesh_count": outfit_authored_mesh_count,
		"outfit_asset_status": "named_clothing_meshes_found_not_quality_verified" if outfit_authored_mesh_count > 0 else "pending_real_clothing_asset",
		"outfit_asset_quality_verified": false,
		"eye_color": str(appearance_profile.get("eye_color", "blue")),
		"activity": current_activity,
		"age_group": age_group,
		"age_variant_status": "master_163_bone_base" if age_group == "adult" else age_mesh_variant_status,
		"age_variant_mesh_count": age_mesh_variant_mesh_count,
		"age_variant_asset_status": "procedural_vertex_deformation_pending_artist_sculpt_review" if age_group != "adult" and age_mesh_variant_mesh_count > 0 else ("not_applicable" if age_group == "adult" else "age_mesh_derivation_failed"),
		"body_type": body_type,
		"body_variant_status": "master_base_profile_scale_pending_sculpted_mesh",
		"height_type": height_type,
		"runtime_scale": imported_model.scale if is_instance_valid(imported_model) else Vector3.ONE
	}

func _collect_skeleton_nodes(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child in root.get_children():
		if child is Skeleton3D:
			result.append(child)
		result.append_array(_collect_skeleton_nodes(child))
	return result