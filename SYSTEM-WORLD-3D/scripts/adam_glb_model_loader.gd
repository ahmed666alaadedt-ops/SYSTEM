extends Node3D
class_name AdamGLBModelLoader

## Loads Adam from the shared adult male rigged GLB.
## Refuses the procedural fallback so a missing import cannot silently
## replace the intended human model with primitive geometry.

const NPC_MODEL_SCRIPT = preload("res://scripts/npc_character_model.gd")

@export var palette_index: int = 2

var character_visual: Node3D
var load_status: Dictionary = {}


func _ready() -> void:
	_load_adam_model()


func _load_adam_model() -> void:
	character_visual = NPC_MODEL_SCRIPT.new()
	character_visual.name = "Adam_Rigged_Human"
	add_child(character_visual)

	var profile := {
		"name": "آدم",
		"gender": "male",
		"age": 32,
		"age_group": "adult",
		"body_type": "muscular",
		"height_type": "tall",
		"hair_style": "short",
		"hair_color": "أسود",
		"face": "حاد",
		"job": "hunter"
	}

	character_visual.call("configure", profile, palette_index)
	load_status = character_visual.call("get_character_status")

	if str(load_status.get("model_source", "")) != "glb":
		push_error(
			"Adam model rejected: the imported adult male GLB did not load. "
			+ "Procedural fallback is intentionally disabled."
		)
		character_visual.queue_free()
		character_visual = null
		return

	character_visual.call("set_activity", "idle")
	print(
		"Adam rigged GLB loaded: ",
		load_status.get("model_path", ""),
		" | skeletons: ",
		load_status.get("skeleton_count", 0),
		" | meshes: ",
		load_status.get("mesh_count", 0)
	)
