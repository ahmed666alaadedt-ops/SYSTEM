extends SceneTree

const CASES := [
	{
		"scene": "res://scenes/miyar_character.tscn",
		"model_path": "CharacterModelRoot/MayarCinematicModel",
		"label": "Mayar"
	},
	{
		"scene": "res://scenes/adam_character.tscn",
		"model_path": "CharacterModelRoot/AdamCinematicModel",
		"label": "Adam"
	}
]
# Godot's imported AnimationPlayer exposes these exported clip names.
# The GLB-side names Walk_Cycle and Run_Cycle are normalized on import.
const REQUIRED_CLIPS := [
	"Idle_Breathing",
	"Walk",
	"Run",
	"Jump_Animation",
	"Attack_Animation"
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for item in CASES:
		var packed := load(item.scene) as PackedScene
		if packed == null:
			_fail("Cannot load assistant scene: " + item.scene)
			return
		var character := packed.instantiate() as Node3D
		if character == null:
			_fail("Assistant scene root is not Node3D: " + item.label)
			return
		root.add_child(character)
		await process_frame
		var model := character.get_node_or_null(item.model_path) as Node3D
		if model == null:
			_fail("Dedicated GLB instance is missing: " + item.label)
			return
		var skeletons := model.find_children("*", "Skeleton3D", true, false)
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		if skeletons.is_empty():
			_fail("No imported Skeleton3D found for " + item.label)
			return
		if meshes.size() < 7:
			_fail("Expected detailed skinned mesh groups for " + item.label + ", found " + str(meshes.size()))
			return
		var clips: Dictionary = {}
		var players := model.find_children("*", "AnimationPlayer", true, false)
		for player in players:
			for clip in (player as AnimationPlayer).get_animation_list():
				clips[str(clip)] = true
		for required in REQUIRED_CLIPS:
			if not clips.has(required):
				_fail("Missing " + required + " animation on " + item.label + "; imported clips=" + str(clips.keys()))
				return
		var pale_skin_found := false
		for mesh_node in meshes:
			var mesh_instance := mesh_node as MeshInstance3D
			if mesh_instance.mesh == null:
				continue
			for surface in range(mesh_instance.mesh.get_surface_count()):
				var material := mesh_instance.get_active_material(surface)
				if material == null:
					continue
				var material_name := material.resource_name.to_lower()
				if material_name.contains("skin") or material_name.contains("warm natural"):
					var standard := material as StandardMaterial3D
					if standard != null:
						var color := standard.albedo_color
						if color.r > 0.78 and color.g > 0.68 and color.b > 0.62:
							pale_skin_found = true
		if not pale_skin_found:
			_fail("Ivory-white skin material was not confirmed for " + item.label)
			return
		print("SYSTEM_ASSISTANT_MODEL_QA_PASS ", item.label,
			" skeletons=", skeletons.size(),
			" meshes=", meshes.size(),
			" animations=", clips.keys())
		character.queue_free()
		await process_frame
	print("SYSTEM_ASSISTANT_MODELS_VALIDATION_PASSED")
	quit(0)

func _fail(message: String) -> void:
	push_error("SYSTEM_ASSISTANT_MODELS_VALIDATION_FAILED: " + message)
	quit(1)
