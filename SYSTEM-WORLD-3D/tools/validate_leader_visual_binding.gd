extends SceneTree

const LeaderProfiles = preload("res://scripts/system_leader_character_profiles.gd")
const Wardrobe = preload("res://scripts/system_character_wardrobe.gd")

var missing_signal_count := 0
var rejected_signal_count := 0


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
	var miyar_profile: Dictionary = LeaderProfiles.get_miyar_profile()
	var adam_profile: Dictionary = LeaderProfiles.get_adam_profile()
	if str(miyar_profile.get("id", "")) != "system_miyar" or str(adam_profile.get("id", "")) != "system_adam":
		_fail("Leader identity profiles do not preserve their independent IDs")
		return
	if str(miyar_profile.get("hair_style", "")) != "long" or str(miyar_profile.get("hair_color", "")) != "brown":
		_fail("Miyar's approved long brown hair identity metadata changed")
		return
	if str(adam_profile.get("hair_style", "")) != "medium" or str(adam_profile.get("hair_color", "")) != "black":
		_fail("Adam's approved medium black hair identity metadata changed")
		return
	if Wardrobe.WORLD_IDS.size() != 4:
		_fail("The shared wardrobe must cover all four SYSTEM worlds")
		return
	for world_id in Wardrobe.WORLD_IDS:
		var miyar_outfit: Dictionary = Wardrobe.get_miyar_outfit(str(world_id))
		var adam_outfit: Dictionary = Wardrobe.get_adam_outfit(str(world_id))
		if miyar_outfit.is_empty() or adam_outfit.is_empty():
			_fail("A leader outfit profile is missing for world: " + str(world_id))
			return
		if str(world_id) == "modern":
			var same_title := str(miyar_outfit.get("title", "")) == str(adam_outfit.get("title", ""))
			var same_design := str(miyar_outfit.get("design", "")) == str(adam_outfit.get("design", ""))
			var miyar_primary_color: Color = miyar_outfit.get("main_color", Color.BLACK)
			var adam_primary_color: Color = adam_outfit.get("main_color", Color.BLACK)
			var same_primary_color: bool = miyar_primary_color.is_equal_approx(adam_primary_color)
			if same_title or same_design or same_primary_color:
				_fail("Miyar and Adam must retain distinct modern outfit designs, titles, and primary colors")
				return

	for spec in LEADERS:
		var packed := load(str(spec.scene)) as PackedScene
		if packed == null:
			_fail("Leader scene failed to load: " + str(spec.scene))
			return

		var leader := packed.instantiate()
		get_root().add_child(leader)
		await process_frame

		var binder := leader.get_node_or_null("CharacterModelRoot/ModelAttachmentPoint/ApprovedVisualBinder")
		if binder == null:
			_fail(str(spec.name) + " has no dedicated approved visual binder")
			return
		if str(binder.get("leader_id")) != str(spec.id):
			_fail(str(spec.name) + " visual binder has the wrong leader identity")
			return
		if str(binder.call("get_visual_status")) != "waiting_for_approved_asset":
			_fail(str(spec.name) + " must begin in the explicit approved-asset waiting state")
			return
		if not str(binder.get("approved_model_path")).is_empty():
			_fail(str(spec.name) + " scene must not silently point at an unverified visual asset")
			return
		if not binder.has_method("attach_approved_model") or not binder.has_method("has_approved_model"):
			_fail(str(spec.name) + " visual binder API is incomplete")
			return
		if leader.get("leader_visual_binder") != binder:
			_fail(str(spec.name) + " controller did not resolve its dedicated visual binder")
			return
		if not binder.has_signal("approved_model_attached") or not binder.has_signal("approved_model_missing") or not binder.has_signal("approved_model_rejected"):
			_fail(str(spec.name) + " visual binder lifecycle signals are incomplete")
			return
		missing_signal_count = 0
		rejected_signal_count = 0
		binder.approved_model_missing.connect(_on_approved_model_missing)
		binder.approved_model_rejected.connect(_on_approved_model_rejected)
		var expected_leader_folder := "miyar" if str(spec.id) == "system_miyar" else "adam"
		var missing_asset_path := "res://assets/leaders/" + expected_leader_folder + "/missing_test_asset.glb"
		if bool(binder.call("attach_approved_model", missing_asset_path)):
			_fail(str(spec.name) + " accepted a nonexistent approved visual asset")
			return
		if str(binder.call("get_visual_status")) != "approved_asset_missing":
			_fail(str(spec.name) + " did not report a missing approved visual asset")
			return
		if bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " unexpectedly loaded an unverified visual asset")
			return
		# A failed explicit load attempt must retain the diagnostic missing-asset state.
		if missing_signal_count != 1:
			_fail(str(spec.name) + " did not emit exactly one missing-asset signal")
			return
		if str(binder.call("get_visual_status")) != "approved_asset_missing":
			_fail(str(spec.name) + " must retain the missing-asset diagnostic after a failed load")
			return

		if bool(binder.call("attach_approved_model", "")):
			_fail(str(spec.name) + " accepted an empty approved visual path")
			return
		if str(binder.call("get_visual_status")) != "approved_asset_missing" or missing_signal_count != 2:
			_fail(str(spec.name) + " did not report an empty asset path as missing exactly once")
			return
		if bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " mounted a model after an empty-path attempt")
			return

		var generic_path := "res://assets/characters/SYSTEM_Humanoid_Female.glb" if str(spec.id) == "system_miyar" else "res://assets/characters/SYSTEM_Humanoid_Male.glb"
		var generic_loaded := bool(binder.call("attach_approved_model", generic_path))
		if generic_loaded:
			_fail(str(spec.name) + " accepted a generic NPC humanoid as its approved identity")
			return
		if rejected_signal_count != 1:
			_fail(str(spec.name) + " did not emit exactly one generic-substitute rejection signal")
			return
		if str(binder.call("get_visual_status")) != "generic_substitute_rejected":
			_fail(str(spec.name) + " did not clearly reject the generic NPC substitute")
			return
		if bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " mounted a generic NPC model as its approved identity")
			return

		var wrong_identity_folder := "adam" if str(spec.id) == "system_miyar" else "miyar"
		if bool(binder.call("attach_approved_model", "res://assets/leaders/" + wrong_identity_folder + "/wrong_identity.glb")):
			_fail(str(spec.name) + " accepted an asset from the other leader's identity folder")
			return
		if str(binder.call("get_visual_status")) != "wrong_identity_asset_path":
			_fail(str(spec.name) + " did not reject the other leader's identity folder")
			return
		if rejected_signal_count != 2:
			_fail(str(spec.name) + " did not emit a rejection signal for the wrong identity folder")
			return

		var traversal_path := "res://assets/leaders/" + expected_leader_folder + "/../../shared/not_a_leader_asset.glb"
		if bool(binder.call("attach_approved_model", traversal_path)):
			_fail(str(spec.name) + " accepted a path that escapes its dedicated identity folder")
			return
		if str(binder.call("get_visual_status")) != "wrong_identity_asset_path":
			_fail(str(spec.name) + " did not reject a normalized path outside its identity folder")
			return
		if rejected_signal_count != 3 or bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " did not safely reject the identity-folder traversal attempt")
			return

		var mock_player := AnimationPlayer.new()
		var mock_library := AnimationLibrary.new()
		mock_library.add_animation(&"Idle_Breathing", Animation.new())
		mock_library.add_animation(&"Walk_Cycle", Animation.new())
		mock_library.add_animation(&"Run_Cycle", Animation.new())
		mock_player.add_animation_library(&"", mock_library)
		binder.set("model_animation_player", mock_player)
		if not bool(binder.call("has_leader_animation", "idle")):
			_fail(str(spec.name) + " did not map idle to the imported Idle_Breathing clip")
			return
		if not bool(binder.call("play_leader_animation", "walk")) or mock_player.current_animation != &"Walk_Cycle":
			_fail(str(spec.name) + " did not map walk to the imported Walk_Cycle clip")
			return
		if not bool(binder.call("play_leader_animation", "happy")) or mock_player.current_animation != &"Idle_Breathing":
			_fail(str(spec.name) + " did not safely fall back from missing expression clips to idle")
			return
		mock_player.free()

		if bool(leader.call("has_animation", &"idle")):
			_fail(str(spec.name) + " reported a model animation before its approved asset was attached")
			return
		leader.call("play_animation", &"idle")

		leader.queue_free()
		await process_frame

	print("SYSTEM_LEADER_VISUAL_BINDING_QA PASS dedicated_slots=true generic_substitution=false generic_substitution_rejected=true leader_profiles=true four_world_outfits=true animation_aliases=true controller_binding=true lifecycle_signals=true missing_asset_signal=true rejection_signal=true identity_folder_guard=true initial_wait_state=true empty_path_guard=true normalized_path_guard=true missing_asset_guard=true")
	quit(0)


func _on_approved_model_missing(_leader_id: String, _expected_path: String) -> void:
	missing_signal_count += 1


func _on_approved_model_rejected(_leader_id: String, _rejected_path: String, _reason: String) -> void:
	rejected_signal_count += 1


func _fail(message: String) -> void:
	push_error("LEADER VISUAL QA: " + message)
	quit(1)
