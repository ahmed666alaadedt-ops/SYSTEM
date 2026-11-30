extends Node3D
class_name SystemLeaderAssetAdapter

## Attach this script to the root of each identity-specific leader wrapper scene.
## Imported character meshes must expose skin/outfit groups and facial blend shapes.

const WORLD_GROUPS := {
	"modern": "system_outfit_modern",
	"history": "system_outfit_history",
	"fantasy": "system_outfit_fantasy",
	"greed": "system_outfit_greed"
}

const EXPRESSION_ALIASES := {
	"happy": ["smile", "mouth_smile", "expr_happy"],
	"warm_smile": ["smile", "mouth_smile", "expr_happy"],
	"laughing": ["laughing", "smile", "mouth_smile"],
	"shy": ["shy", "smile", "mouth_smile"],
	"excited": ["excited", "smile", "mouth_smile"],
	"confident": ["confident", "brow_confident", "expr_confident"],
	"serious": ["serious", "confident", "brow_confident"],
	"concerned": ["concerned", "brow_concerned", "expr_concerned"],
	"surprised": ["surprised", "concerned", "brow_concerned"],
	"thinking": ["thinking", "brow_thinking", "expr_thinking"],
	"presenting": ["presenting", "expr_presenting"],
	"neutral": []
}


func _ready() -> void:
	_tag_identity_meshes()


func _tag_identity_meshes() -> void:
	var nodes: Array[Node] = [self]
	while not nodes.is_empty():
		var current: Node = nodes.pop_back()
		if current is MeshInstance3D:
			var mesh_name := current.name.to_lower()
			if mesh_name.contains("_body") or mesh_name.contains("_faceskin") or mesh_name.contains("_hands"):
				current.add_to_group("system_skin_surface")
			var world_markers := {
				"_worldmodern_": "system_outfit_modern",
				"_worldhistory_": "system_outfit_history",
				"_worldfantasy_": "system_outfit_fantasy",
				"_worldgreed_": "system_outfit_greed"
			}
			for marker in world_markers:
				if mesh_name.contains(marker):
					current.add_to_group(str(world_markers[marker]))
		for child in current.get_children():
			nodes.append(child)


func apply_system_outfit(outfit_data: Dictionary, world_id: String, outfit_id: String = "") -> bool:
	if not WORLD_GROUPS.has(world_id):
		return false
	var selected_group: String = str(WORLD_GROUPS[world_id])
	var found_world_outfit := false
	var nodes: Array[Node] = [self]
	while not nodes.is_empty():
		var current: Node = nodes.pop_back()
		if current is GeometryInstance3D:
			for group_name in WORLD_GROUPS.values():
				if current.is_in_group(str(group_name)):
					current.visible = str(group_name) == selected_group
					if str(group_name) == selected_group:
						found_world_outfit = true
		for child in current.get_children():
			nodes.append(child)
	if not found_world_outfit:
		return false
	set_meta("system_outfit_world", world_id)
	set_meta("system_outfit_id", outfit_id)
	set_meta("system_outfit_title", str(outfit_data.get("title", "")))
	return true


func apply_system_expression(expression_name: String) -> bool:
	var normalized := expression_name.strip_edges().to_lower()
	if not EXPRESSION_ALIASES.has(normalized):
		return false
	var aliases: Array = EXPRESSION_ALIASES[normalized]
	var matched := normalized == "neutral"
	var nodes: Array[Node] = [self]
	while not nodes.is_empty():
		var current: Node = nodes.pop_back()
		if current is MeshInstance3D:
			var mesh_instance := current as MeshInstance3D
			if mesh_instance.mesh != null:
				for shape_index in range(mesh_instance.mesh.get_blend_shape_count()):
					var shape_name := str(mesh_instance.mesh.get_blend_shape_name(shape_index)).to_lower()
					mesh_instance.set_blend_shape_value(shape_index, 0.0)
					for alias in aliases:
						if shape_name == str(alias) or shape_name.ends_with("_" + str(alias)):
							mesh_instance.set_blend_shape_value(shape_index, 1.0)
							matched = true
		for child in current.get_children():
			nodes.append(child)
	if matched:
		set_meta("system_expression_visual_name", normalized)
	return matched
