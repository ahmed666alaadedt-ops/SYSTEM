extends Node3D
class_name SystemLeaderVisualBinder

const LeaderProfiles = preload("res://scripts/system_leader_character_profiles.gd")

## Dedicated visual attachment point for the approved Miyar / Adam character assets.
## Deliberately does not instantiate generic NPC models as a substitute.

signal approved_model_attached(leader_id: String, model: Node3D)
signal approved_model_missing(leader_id: String, expected_path: String)
signal approved_model_rejected(leader_id: String, rejected_path: String, reason: String)

@export_enum("system_miyar", "system_adam") var leader_id: String = "system_miyar"
@export_file("*.glb", "*.gltf", "*.tscn") var approved_model_path: String = ""
@export var model_scale: Vector3 = Vector3.ONE
@export var model_rotation_degrees: Vector3 = Vector3.ZERO
@export var model_offset: Vector3 = Vector3.ZERO

var attached_model: Node3D
var model_animation_player: AnimationPlayer
var visual_status: String = "waiting_for_approved_asset"


func _ready() -> void:
	if not approved_model_path.is_empty():
		attach_approved_model(approved_model_path)
	else:
		visual_status = "waiting_for_approved_asset"
		set_meta("system_visual_status", visual_status)


func attach_approved_model(path: String) -> bool:
	var normalized_path := path.strip_edges().simplify_path()
	if normalized_path.is_empty():
		visual_status = "approved_asset_missing"
		set_meta("system_visual_status", visual_status)
		approved_model_missing.emit(leader_id, normalized_path)
		push_warning("SYSTEM leader visual: no approved model path was supplied for " + leader_id)
		return false

	if _is_generic_humanoid_substitute(normalized_path):
		visual_status = "generic_substitute_rejected"
		set_meta("system_visual_status", visual_status)
		approved_model_rejected.emit(
			leader_id,
			normalized_path,
			"Generic NPC base models cannot be used as the approved Miyar/Adam identity."
		)
		push_warning("SYSTEM leader visual: rejected generic humanoid substitute for " + leader_id)
		return false

	if not _is_approved_identity_path(normalized_path):
		visual_status = "wrong_identity_asset_path"
		set_meta("system_visual_status", visual_status)
		approved_model_rejected.emit(
			leader_id,
			normalized_path,
			"Approved leader assets must remain inside the dedicated directory for this exact identity."
		)
		push_warning("SYSTEM leader visual: rejected asset outside the identity directory for " + leader_id)
		return false

	if not ResourceLoader.exists(normalized_path):
		visual_status = "approved_asset_missing"
		set_meta("system_visual_status", visual_status)
		approved_model_missing.emit(leader_id, normalized_path)
		push_warning("SYSTEM leader visual: approved model is not available for " + leader_id + ": " + normalized_path)
		return false

	var resource := ResourceLoader.load(normalized_path)
	var packed := resource as PackedScene
	if packed == null:
		visual_status = "invalid_approved_asset"
		set_meta("system_visual_status", visual_status)
		push_error("SYSTEM leader visual: asset is not an instantiable scene: " + normalized_path)
		return false

	var instance := packed.instantiate()
	var model := instance as Node3D
	if model == null:
		instance.free()
		visual_status = "invalid_approved_asset_root"
		set_meta("system_visual_status", visual_status)
		push_error("SYSTEM leader visual: approved model root must be Node3D: " + normalized_path)
		return false

	if _contains_generic_humanoid_subscene(model):
		instance.free()
		visual_status = "generic_substitute_rejected"
		set_meta("system_visual_status", visual_status)
		approved_model_rejected.emit(
			leader_id,
			normalized_path,
			"Approved leader scenes cannot wrap or embed generic NPC humanoid scenes."
		)
		push_warning("SYSTEM leader visual: rejected nested generic humanoid scene for " + leader_id)
		return false

	if not _contains_character_skeleton(model) or not _contains_valid_skinned_character_mesh(model):
		instance.free()
		visual_status = "invalid_approved_asset_geometry"
		set_meta("system_visual_status", visual_status)
		approved_model_rejected.emit(
			leader_id,
			normalized_path,
			"Approved leader assets must contain a visible 3D mesh and a humanoid skeleton node."
		)
		push_warning("SYSTEM leader visual: rejected mesh-less or skeleton-less asset for " + leader_id)
		return false

	if is_instance_valid(attached_model):
		attached_model.queue_free()
	attached_model = model
	attached_model.name = "ApprovedLeaderModel"
	attached_model.position = model_offset
	attached_model.rotation_degrees = model_rotation_degrees
	attached_model.scale = model_scale
	add_child(attached_model)
	_apply_approved_complexion(attached_model)
	model_animation_player = _find_animation_player(attached_model)
	visual_status = "approved_model_attached"
	set_meta("system_visual_status", visual_status)
	set_meta("system_approved_model_path", normalized_path)
	approved_model_attached.emit(leader_id, attached_model)
	return true


func _apply_approved_complexion(root: Node) -> void:
	var profile: Dictionary = LeaderProfiles.get_profile(leader_id)
	var skin: Dictionary = profile.get("skin_material", {})
	var skin_color: Color = skin.get("base_color", Color(0.91, 0.82, 0.75))
	var tagged_surfaces := 0
	var compatible_surfaces := 0
	var nodes: Array[Node] = [root]
	while not nodes.is_empty():
		var current: Node = nodes.pop_back()
		var mesh_name := current.name.to_lower()
		var is_named_skin_mesh := mesh_name.contains("_body") or mesh_name.contains("_faceskin") or mesh_name.contains("_hands")
		if current is MeshInstance3D and (current.is_in_group("system_skin_surface") or is_named_skin_mesh):
			var mesh_instance := current as MeshInstance3D
			if mesh_instance.mesh != null:
				tagged_surfaces += 1
				for surface_index in range(mesh_instance.mesh.get_surface_count()):
					var source_material := mesh_instance.get_active_material(surface_index)
					var skin_material: StandardMaterial3D
					if source_material is StandardMaterial3D:
						skin_material = (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
					else:
						skin_material = StandardMaterial3D.new()
					skin_material.albedo_color = skin_color
					skin_material.roughness = float(skin.get("roughness", 0.48))
					mesh_instance.set_surface_override_material(surface_index, skin_material)
					compatible_surfaces += 1
		for child in current.get_children():
			nodes.append(child)
	var complexion_status := "visual_complexion_applied" if compatible_surfaces > 0 else "skin_surface_tags_missing"
	set_meta("system_complexion_visual_status", complexion_status)
	set_meta("system_skin_surface_count", tagged_surfaces)
	set_meta("system_skin_material_surface_count", compatible_surfaces)
	root.set_meta("system_complexion_visual_status", complexion_status)
	root.set_meta("system_skin_surface_count", tagged_surfaces)


func has_leader_animation(animation_alias: String) -> bool:
	return _find_animation_for_alias(animation_alias) != &""


func play_leader_animation(animation_alias: String) -> bool:
	if not is_instance_valid(model_animation_player):
		return false
	var selected := _find_animation_for_alias(animation_alias)
	if selected == &"":
		return false
	if model_animation_player.current_animation != selected or not model_animation_player.is_playing():
		model_animation_player.play(selected)
	return true


func _find_animation_for_alias(animation_alias: String) -> StringName:
	if not is_instance_valid(model_animation_player):
		return &""
	var wanted := animation_alias.strip_edges().to_lower()
	if wanted.is_empty():
		return &""
	var aliases := {
		"idle": ["idle_breathing", "idle", "stand"],
		"neutral": ["idle_breathing", "idle", "stand"],
		"walk": ["walk_cycle", "walking", "walk"],
		"run": ["run_cycle", "running", "run"],
		"talk": ["talk", "speak", "idle_breathing", "idle"],
		"happy": ["happy", "celebrate", "idle_breathing", "idle"],
		"laugh": ["laugh", "happy", "idle_breathing", "idle"],
		"shy": ["shy", "idle_breathing", "idle"],
		"concerned": ["concerned", "idle_breathing", "idle"],
		"thinking": ["thinking", "idle_breathing", "idle"],
		"presenting": ["present", "gesture", "idle_breathing", "idle"]
	}
	var candidates: Array = aliases.get(wanted, [wanted])
	var available := model_animation_player.get_animation_list()
	for candidate in candidates:
		for animation_name in available:
			if str(animation_name).to_lower() == str(candidate):
				return animation_name
	return &""


func apply_outfit_visuals(outfit_data: Dictionary, world_id: String, outfit_id: String = "") -> bool:
	if not is_instance_valid(attached_model):
		return false
	var safe_outfit := outfit_data.duplicate(true)
	set_meta("system_outfit_visual_world", world_id)
	set_meta("system_outfit_visual_id", outfit_id)
	if not attached_model.has_method("apply_system_outfit"):
		set_meta("system_outfit_visual_status", "metadata_only_visual_adapter_missing")
		attached_model.set_meta("system_outfit_visual_status", "metadata_only_visual_adapter_missing")
		return false
	var applied: Variant = attached_model.call("apply_system_outfit", safe_outfit, world_id, outfit_id)
	var outfit_status := "visual_outfit_applied" if bool(applied) else "visual_outfit_adapter_rejected"
	set_meta("system_outfit_visual_status", outfit_status)
	attached_model.set_meta("system_outfit_visual_status", outfit_status)
	return bool(applied)



func apply_expression_visuals(expression_name: String) -> bool:
	if not is_instance_valid(attached_model):
		return false
	var normalized_expression := expression_name.strip_edges().to_lower()
	if normalized_expression.is_empty():
		return false
	set_meta("system_expression_visual_name", normalized_expression)
	attached_model.set_meta("system_expression_visual_name", normalized_expression)
	if not attached_model.has_method("apply_system_expression"):
		set_meta("system_expression_visual_status", "metadata_only_expression_adapter_missing")
		attached_model.set_meta("system_expression_visual_status", "metadata_only_expression_adapter_missing")
		return false
	var applied: Variant = attached_model.call("apply_system_expression", normalized_expression)
	var expression_status := "visual_expression_applied" if bool(applied) else "visual_expression_adapter_rejected"
	set_meta("system_expression_visual_status", expression_status)
	attached_model.set_meta("system_expression_visual_status", expression_status)
	return bool(applied)


func has_approved_model() -> bool:
	return is_instance_valid(attached_model)


func get_visual_status() -> String:
	return visual_status


func _is_approved_identity_path(path: String) -> bool:
	var normalized_path := path.simplify_path()
	var expected_directory := "res://assets/leaders/miyar/" if leader_id == "system_miyar" else "res://assets/leaders/adam/"
	return normalized_path.begins_with(expected_directory) and normalized_path.get_extension().to_lower() in ["glb", "gltf", "tscn"]


func _is_generic_humanoid_substitute(path: String) -> bool:
	var file_name := path.simplify_path().get_file().to_lower()
	return file_name.begins_with("system_humanoid_")


func _contains_generic_humanoid_subscene(root: Node) -> bool:
	if root.scene_file_path.simplify_path().get_file().to_lower().begins_with("system_humanoid_"):
		return true
	for child in root.get_children():
		if _contains_generic_humanoid_subscene(child):
			return true
	return false


func _contains_character_skeleton(root: Node) -> bool:
	if root is Skeleton3D and (root as Skeleton3D).get_bone_count() > 0:
		return true
	for child in root.get_children():
		if _contains_character_skeleton(child):
			return true
	return false


func _contains_valid_skinned_character_mesh(root: Node) -> bool:
	if root is MeshInstance3D:
		var mesh_instance := root as MeshInstance3D
		var mesh := mesh_instance.mesh
		var skin := mesh_instance.skin
		if mesh != null and mesh.get_surface_count() > 0 and skin != null and skin.get_bind_count() > 0:
			var skeleton := mesh_instance.get_node_or_null(mesh_instance.get_skeleton_path()) as Skeleton3D
			if skeleton != null and skeleton.get_bone_count() > 0:
				var all_binds_resolve := true
				for bind_index in range(skin.get_bind_count()):
					var bind_name := skin.get_bind_name(bind_index)
					if not bind_name.is_empty():
						if skeleton.find_bone(bind_name) < 0:
							all_binds_resolve = false
							break
					elif skin.get_bind_bone(bind_index) < 0 or skin.get_bind_bone(bind_index) >= skeleton.get_bone_count():
						all_binds_resolve = false
						break
				if all_binds_resolve:
					return true
	for child in root.get_children():
		if _contains_valid_skinned_character_mesh(child):
			return true
	return false


func _find_animation_player(root: Node) -> AnimationPlayer:
	for child in root.get_children():
		if child is AnimationPlayer:
			return child as AnimationPlayer
		var nested := _find_animation_player(child)
		if nested != null:
			return nested
	return null
