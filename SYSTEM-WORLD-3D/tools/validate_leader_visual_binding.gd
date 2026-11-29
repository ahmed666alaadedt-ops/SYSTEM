extends SceneTree

const LEADERS := [
	{
		"scene": "res://scenes/miyar_character.tscn",
		"id": "system_miyar",
		"name": "Miyar"
	},
	{
		"scene": "res://scenes/adam_character.tscn",
		"id": "system_adam",
		"name": "Adam"
	}
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for spec in LEADERS:
		var packed := load(str(spec.scene)) as PackedScene
		if packed == null:
			_fail("Leader scene failed to load: " + str(spec.scene))
			return

		var leader := packed.instantiate()
		get_root().add_child(leader)
		await process_frame

		var binder := leader.get_node_or_null("CharacterModelRoot/ApprovedVisualBinder")
		if binder == null:
			_fail(str(spec.name) + " has no dedicated approved visual binder")
			return
		if str(binder.get("leader_id")) != str(spec.id):
			_fail(str(spec.name) + " visual binder has the wrong leader identity")
			return
		if not binder.has_method("attach_approved_model") or not binder.has_method("has_approved_model"):
			_fail(str(spec.name) + " visual binder API is incomplete")
			return
		if bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " unexpectedly loaded an unverified visual asset")
			return
		if str(binder.call("get_visual_status")) != "waiting_for_approved_asset":
			_fail(str(spec.name) + " must clearly report that its approved model is still pending")
			return

		var generic_path := "res://assets/characters/SYSTEM_Humanoid_Female.glb" if str(spec.id) == "system_miyar" else "res://assets/characters/SYSTEM_Humanoid_Male.glb"
		var generic_loaded := bool(binder.call("attach_approved_model", generic_path))
		if generic_loaded:
			_fail(str(spec.name) + " accepted a generic NPC humanoid as its approved identity")
			return
		if str(binder.call("get_visual_status")) != "generic_substitute_rejected":
			_fail(str(spec.name) + " did not clearly reject the generic NPC substitute")
			return
		if bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " mounted a generic NPC model as its approved identity")
			return

		if bool(leader.call("has_animation", &"idle")):
			_fail(str(spec.name) + " reported a model animation before its approved asset was attached")
			return
		leader.call("play_animation", &"idle")

		leader.queue_free()
		await process_frame

	print("SYSTEM_LEADER_VISUAL_BINDING_QA PASS dedicated_slots=true generic_substitution=false generic_substitution_rejected=true")
	quit(0)


func _fail(message: String) -> void:
	push_error("LEADER VISUAL QA: " + message)
	quit(1)
