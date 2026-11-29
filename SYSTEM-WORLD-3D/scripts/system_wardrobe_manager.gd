extends Node
class_name SystemWardrobeManager

# SYSTEM WORLD - WORLD OUTFIT MANAGER
# Godot 4.3
# Manages Miyar and Adam outfits across four worlds.

signal outfit_changed(
	character_name: String,
	world_id: String,
	outfit_data: Dictionary
)
signal outfit_selected(character_name: String, world_id: String, outfit_data: Dictionary)

const WardrobeData = preload(
	"res://scripts/system_character_wardrobe.gd"
)
const LeaderProfiles = preload(
	"res://scripts/system_leader_character_profiles.gd"
)

var current_world: String = "modern"

var miyar_character: Node3D
var adam_character: Node3D


func _ready() -> void:
	apply_current_world_outfits()


# ==========================================
# CHARACTER REGISTRATION
# ==========================================

func register_miyar(character: Node3D) -> void:
	miyar_character = character
	if not is_instance_valid(miyar_character):
		return
	miyar_character.set_meta("system_leader_profile", LeaderProfiles.get_miyar_profile())
	_connect_visual_attachment(miyar_character)
	apply_miyar_outfit(current_world)


func register_adam(character: Node3D) -> void:
	adam_character = character
	if not is_instance_valid(adam_character):
		return
	adam_character.set_meta("system_leader_profile", LeaderProfiles.get_adam_profile())
	_connect_visual_attachment(adam_character)
	apply_adam_outfit(current_world)


func _connect_visual_attachment(character: Node3D) -> void:
	var binder := character.get_node_or_null(
		"CharacterModelRoot/ModelAttachmentPoint/ApprovedVisualBinder"
	)
	if binder == null or not binder.has_signal("approved_model_attached"):
		return
	var callback := _on_leader_visual_attached.bind(character)
	if not binder.approved_model_attached.is_connected(callback):
		binder.approved_model_attached.connect(callback)


func _on_leader_visual_attached(
	_leader_id: String,
	_model: Node3D,
	character: Node3D
) -> void:
	if not is_instance_valid(character):
		return
	if character == miyar_character:
		apply_miyar_outfit(current_world)
	elif character == adam_character:
		apply_adam_outfit(current_world)


func _get_attached_visual(character: Node3D) -> Node3D:
	if not is_instance_valid(character):
		return null
	var binder := character.get_node_or_null(
		"CharacterModelRoot/ModelAttachmentPoint/ApprovedVisualBinder"
	)
	if binder == null:
		return null
	var model := binder.get("attached_model") as Node3D
	return model if is_instance_valid(model) else null


# ==========================================
# WORLD SELECTION
# ==========================================

func change_world(world_id: String) -> void:
	if not WardrobeData.is_supported_world(world_id):
		push_warning("Unsupported SYSTEM WORLD: " + world_id)
		return
	current_world = world_id
	apply_current_world_outfits()


func apply_current_world_outfits() -> void:
	apply_miyar_outfit(current_world)
	apply_adam_outfit(current_world)


# ==========================================
# MIYAR OUTFIT
# ==========================================

func apply_miyar_outfit(world_id: String) -> void:
	if not is_instance_valid(miyar_character):
		return
	var outfit := WardrobeData.get_miyar_outfit(world_id)
	_store_outfit_data(miyar_character, outfit, world_id, "Miyar")
	outfit_changed.emit("Miyar", world_id, outfit)


# ==========================================
# ADAM OUTFIT
# ==========================================

func apply_adam_outfit(world_id: String) -> void:
	if not is_instance_valid(adam_character):
		return
	var outfit := WardrobeData.get_adam_outfit(world_id)
	_store_outfit_data(adam_character, outfit, world_id, "Adam")
	outfit_changed.emit("Adam", world_id, outfit)


# ==========================================
# OUTFIT DATA
# ==========================================

func _store_outfit_data(
	character: Node3D,
	outfit: Dictionary,
	world_id: String,
	character_name: String
) -> void:
	var safe_outfit := outfit.duplicate(true)
	_store_outfit_metadata(character, safe_outfit, world_id, character_name)
	var visual := _get_attached_visual(character)
	if is_instance_valid(visual):
		_store_outfit_metadata(visual, safe_outfit, world_id, character_name)
	_apply_outfit_visuals(character, safe_outfit, world_id)


func _apply_outfit_visuals(character: Node3D, outfit: Dictionary, world_id: String, outfit_id: String = "") -> bool:
	var binder := character.get_node_or_null(
		"CharacterModelRoot/ModelAttachmentPoint/ApprovedVisualBinder"
	)
	if binder == null or not binder.has_method("apply_outfit_visuals"):
		return false
	return bool(binder.call("apply_outfit_visuals", outfit, world_id, outfit_id))


func _store_outfit_metadata(
	target: Node3D,
	outfit: Dictionary,
	world_id: String,
	character_name: String
) -> void:
	target.set_meta("system_outfit_data", outfit.duplicate(true))
	target.set_meta("system_outfit_world", world_id)
	target.set_meta("system_character_name", character_name)


func get_miyar_outfit() -> Dictionary:
	return WardrobeData.get_miyar_outfit(current_world)


func get_adam_outfit() -> Dictionary:
	return WardrobeData.get_adam_outfit(current_world)


func get_current_world() -> String:
	return current_world


func get_outfit_description(character_name: String) -> String:
	var outfit: Dictionary
	if character_name.to_lower() == "adam":
		outfit = get_adam_outfit()
	else:
		outfit = get_miyar_outfit()
	return str(outfit.get("design", ""))


func get_outfit_title(character_name: String) -> String:
	var outfit: Dictionary
	if character_name.to_lower() == "adam":
		outfit = get_adam_outfit()
	else:
		outfit = get_miyar_outfit()
	return str(outfit.get("title", ""))


# ==========================================
# SHARED WARDROBE CATALOGUE API
# ==========================================

func get_shared_outfit_catalog() -> Array:
	return WardrobeData.get_outfit_catalog()


func get_outfits_for_current_world() -> Array:
	return WardrobeData.get_outfits_for_world(current_world)


func select_outfit_for_character(character: Node3D, outfit_id: String) -> bool:
	if not is_instance_valid(character):
		return false
	if not WardrobeData.is_outfit_available_in_world(outfit_id, current_world):
		push_warning("Outfit is not available in current world: " + outfit_id)
		return false
	var outfit: Dictionary = WardrobeData.get_outfit_by_id(outfit_id)
	if outfit.is_empty():
		return false

	_store_selected_outfit_metadata(character, outfit, outfit_id)
	var visual := _get_attached_visual(character)
	if is_instance_valid(visual):
		_store_selected_outfit_metadata(visual, outfit, outfit_id)
	_apply_outfit_visuals(character, outfit, current_world, outfit_id)
	outfit_selected.emit(character.name, current_world, outfit.duplicate(true))
	return true


func _store_selected_outfit_metadata(
	target: Node3D,
	outfit: Dictionary,
	outfit_id: String
) -> void:
	target.set_meta("system_selected_outfit_id", outfit_id)
	target.set_meta("system_selected_outfit_data", outfit.duplicate(true))
	target.set_meta("system_selected_outfit_world", current_world)


func get_selected_outfit_id(character: Node3D) -> String:
	if not is_instance_valid(character):
		return ""
	return str(character.get_meta("system_selected_outfit_id", ""))


func get_leader_profile(character_id: String) -> Dictionary:
	return LeaderProfiles.get_profile(character_id)
