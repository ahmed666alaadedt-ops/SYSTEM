extends SceneTree

const HEROES := {
	"Mayar": "res://assets/assistants/hero_characters/SYSTEM_Mayar_Hero.glb",
	"Adam": "res://assets/assistants/hero_characters/SYSTEM_Adam_Hero.glb"
}
const REQUIRED_ANIMATIONS := [
	"Idle_Breathing",
	"Walk_Cycle",
	"Run_Cycle",
	"Facial_Blink",
	"Facial_Talking"
]
const FACIAL_BONE_HINTS := ["jaw", "head", "eye", "brow"]

func _initialize() -> void:
	call_deferred("_validate_all")

func _validate_all() -> void:
	var failed := false
	for hero_name in HEROES:
		var path: String = HEROES[hero_name]
		if not ResourceLoader.exists(path):
			push_error("HERO_ASSET_MISSING name=%s path=%s" % [hero_name, path])
			failed = true
			continue

		var packed := load(path) as PackedScene
		if packed == null:
			push_error("HERO_ASSET_NOT_PACKED_SCENE name=%s path=%s" % [hero_name, path])
			failed = true
			continue

		var instance := packed.instantiate()
		if instance == null:
			push_error("HERO_INSTANTIATE_FAILED name=%s" % hero_name)
			failed = true
			continue
		get_root().add_child(instance)
		await process_frame

		var skeletons := instance.find_children("*", "Skeleton3D", true, false)
		var meshes := instance.find_children("*", "MeshInstance3D", true, false)
		var animation_players := instance.find_children("*", "AnimationPlayer", true, false)
		if skeletons.is_empty():
			push_error("HERO_SKELETON_MISSING name=%s" % hero_name)
			failed = true
		if meshes.is_empty():
			push_error("HERO_MESH_MISSING name=%s" % hero_name)
			failed = true

		var skinned_mesh_count := 0
		for mesh_node in meshes:
			var mesh_instance := mesh_node as MeshInstance3D
			if mesh_instance.mesh != null and mesh_instance.skin != null:
				skinned_mesh_count += 1
		if skinned_mesh_count == 0:
			push_error("HERO_SKINNED_MESH_MISSING name=%s" % hero_name)
			failed = true

		var found_facial_controls := false
		for skeleton_node in skeletons:
			var skeleton := skeleton_node as Skeleton3D
			var matched := 0
			for bone_index in skeleton.get_bone_count():
				var bone_name := skeleton.get_bone_name(bone_index).to_lower()
				for hint in FACIAL_BONE_HINTS:
					if hint in bone_name:
						matched += 1
						break
			if matched >= 2:
				found_facial_controls = true
				break
		if not found_facial_controls:
			push_error("HERO_FACIAL_BONES_INSUFFICIENT name=%s" % hero_name)
			failed = true

		var found_animations := false
		for animation_node in animation_players:
			var player := animation_node as AnimationPlayer
			var has_required := true
			for clip in REQUIRED_ANIMATIONS:
				if not player.has_animation(clip):
					has_required = false
					break
			if has_required:
				found_animations = true
				break
		if not found_animations:
			push_error("HERO_REQUIRED_ANIMATIONS_MISSING name=%s required=%s" % [hero_name, ",".join(REQUIRED_ANIMATIONS)])
			failed = true

		print("HERO_STRUCTURAL_QA name=%s skeletons=%d meshes=%d skinned_meshes=%d facial_controls=%s animations=%s" % [
			hero_name, skeletons.size(), meshes.size(), skinned_mesh_count,
			str(found_facial_controls), str(found_animations)
		])
		instance.queue_free()
		await process_frame

	if failed:
		push_error("HERO_QA_FAILED — structural pass is required before visual, deformation and Android acceptance.")
		quit(1)
	else:
		print("HERO_QA_STRUCTURAL_PASS — visual, deformation and Android acceptance are still separate gates.")
		quit(0)
