extends SceneTree

const LeaderProfiles = preload("res://scripts/system_leader_character_profiles.gd")
const Wardrobe = preload("res://scripts/system_character_wardrobe.gd")
const WardrobeManagerScript = preload("res://scripts/system_wardrobe_manager.gd")

var missing_signal_count := 0
var rejected_signal_count := 0
var attached_signal_count := 0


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

	var miyar_details: Array = miyar_profile.get("signature_details", [])
	var adam_details: Array = adam_profile.get("signature_details", [])
	for required_detail in ["long_wavy_dark_brown_hair", "black_gold_fitted_outfit", "blue_gemstone_accents", "long_translucent_light_cape", "blue_earrings"]:
		if not miyar_details.has(required_detail):
			_fail("Miyar's approved concept identity detail is missing: " + required_detail)
			return
	for required_detail in ["medium_dark_swept_hair", "black_high_collar_coat", "gold_trim", "blue_glowing_emblems"]:
		if not adam_details.has(required_detail):
			_fail("Adam's approved concept identity detail is missing: " + required_detail)
			return
	for profile in [miyar_profile, adam_profile]:
		var visual_requirements: Array = profile.get("visual_requirements", [])
		for requirement in ["preserve_approved_face_identity", "natural_facial_proportions", "high_quality_hair_strands"]:
			if not visual_requirements.has(requirement):
				_fail("A leader profile is missing a required face/hair quality constraint: " + requirement)
				return
	for outfit_entry in Wardrobe.OUTFIT_CATALOG:
		var outfit_text := (str(outfit_entry.get("id", "")) + " " + str(outfit_entry.get("title", "")) + " " + str(outfit_entry.get("description", ""))).to_lower()
		for forbidden_term in ["عقال", "شماغ", "دشداشة"]:
			if outfit_text.contains(forbidden_term):
				_fail("A forbidden traditional clothing item entered the shared wardrobe catalogue")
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

	var wardrobe_manager := WardrobeManagerScript.new()
	get_root().add_child(wardrobe_manager)

	for spec in LEADERS:
		var packed := load(str(spec.scene)) as PackedScene
		if packed == null:
			_fail("Leader scene failed to load: " + str(spec.scene))
			return

		var leader := packed.instantiate()
		get_root().add_child(leader)
		if str(spec.id) == "system_miyar":
			wardrobe_manager.register_miyar(leader)
		else:
			wardrobe_manager.register_adam(leader)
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
		attached_signal_count = 0
		binder.approved_model_attached.connect(_on_approved_model_attached)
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

		# A leader-scoped wrapper must not be able to smuggle a generic NPC scene
		# through the otherwise-valid dedicated identity directory.
		var generic_wrapper_path := "res://assets/leaders/" + expected_leader_folder + "/.system_generic_wrapper_fixture.tscn"
		var generic_model_path := "res://assets/characters/SYSTEM_Humanoid_Female.glb" if str(spec.id) == "system_miyar" else "res://assets/characters/SYSTEM_Humanoid_Male.glb"
		var generic_fixture_directory := ProjectSettings.globalize_path("res://assets/leaders/" + expected_leader_folder)
		var generic_mkdir_error := DirAccess.make_dir_recursive_absolute(generic_fixture_directory)
		if generic_mkdir_error != OK:
			_fail(str(spec.name) + " could not create the temporary nested-generic QA directory")
			return
		if not _create_test_generic_wrapper(generic_wrapper_path, generic_model_path):
			_fail(str(spec.name) + " could not create the temporary nested-generic QA wrapper")
			return
		if bool(binder.call("attach_approved_model", generic_wrapper_path)):
			_fail(str(spec.name) + " accepted a leader wrapper containing a generic NPC humanoid")
			return
		if str(binder.call("get_visual_status")) != "generic_substitute_rejected" or rejected_signal_count != 2:
			_fail(str(spec.name) + " did not reject a nested generic NPC scene with its rejection signal")
			return
		if bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " mounted a nested generic NPC model as its approved identity")
			return
		var generic_wrapper_remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(generic_wrapper_path))
		if generic_wrapper_remove_error != OK:
			_fail(str(spec.name) + " could not remove the temporary nested-generic QA wrapper")
			return

		# A scene in the correct identity folder is still not a character if it
		# contains no actual mesh or humanoid skeleton.
		var empty_fixture_path := "res://assets/leaders/" + expected_leader_folder + "/.system_empty_visual_fixture.tscn"
		if not _create_test_empty_scene(empty_fixture_path):
			_fail(str(spec.name) + " could not create the temporary empty-visual QA fixture")
			return
		if bool(binder.call("attach_approved_model", empty_fixture_path)):
			_fail(str(spec.name) + " accepted an empty scene as a completed leader model")
			return
		if str(binder.call("get_visual_status")) != "invalid_approved_asset_geometry" or rejected_signal_count != 3:
			_fail(str(spec.name) + " did not reject a mesh-less/skeleton-less visual fixture")
			return
		if bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " mounted an empty scene as an approved leader model")
			return
		var empty_fixture_remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(empty_fixture_path))
		if empty_fixture_remove_error != OK:
			_fail(str(spec.name) + " could not remove the temporary empty-visual QA fixture")
			return

		# A mesh plus an empty Skeleton3D is also not a valid rig.
		var empty_skeleton_path := "res://assets/leaders/" + expected_leader_folder + "/.system_empty_skeleton_fixture.tscn"
		if not _create_test_empty_skeleton_scene(empty_skeleton_path):
			_fail(str(spec.name) + " could not create the temporary empty-skeleton QA fixture")
			return
		if bool(binder.call("attach_approved_model", empty_skeleton_path)):
			_fail(str(spec.name) + " accepted a mesh with an empty skeleton")
			return
		if str(binder.call("get_visual_status")) != "invalid_approved_asset_geometry" or rejected_signal_count != 4:
			_fail(str(spec.name) + " did not reject a mesh with an unpopulated skeleton")
			return
		var empty_skeleton_remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(empty_skeleton_path))
		if empty_skeleton_remove_error != OK:
			_fail(str(spec.name) + " could not remove the temporary empty-skeleton QA fixture")
			return

		# A populated Skeleton3D is insufficient unless a renderable mesh has
		# a Skin with valid binds that resolve to that exact skeleton.
		var unskinned_path := "res://assets/leaders/" + expected_leader_folder + "/.system_unskinned_mesh_fixture.tscn"
		if not _create_test_unskinned_scene(unskinned_path):
			_fail(str(spec.name) + " could not create the temporary unskinned-mesh QA fixture")
			return
		if bool(binder.call("attach_approved_model", unskinned_path)):
			_fail(str(spec.name) + " accepted a mesh that is not bound to its skeleton")
			return
		if str(binder.call("get_visual_status")) != "invalid_approved_asset_geometry" or rejected_signal_count != 5:
			_fail(str(spec.name) + " did not reject a mesh without a valid Skin binding")
			return
		if bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " mounted an unskinned mesh as an approved leader model")
			return
		var unskinned_remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(unskinned_path))
		if unskinned_remove_error != OK:
			_fail(str(spec.name) + " could not remove the temporary unskinned-mesh QA fixture")
			return

		# A Skin bind that points beyond the target Skeleton3D bone range must be rejected.
		var invalid_bind_path := "res://assets/leaders/" + expected_leader_folder + "/.system_invalid_skin_bind_fixture.tscn"
		if not _create_test_invalid_skin_bind_scene(invalid_bind_path):
			_fail(str(spec.name) + " could not create the temporary invalid-Skin-bind QA fixture")
			return
		if bool(binder.call("attach_approved_model", invalid_bind_path)):
			_fail(str(spec.name) + " accepted a Skin bind that references a nonexistent skeleton bone")
			return
		if str(binder.call("get_visual_status")) != "invalid_approved_asset_geometry" or rejected_signal_count != 6:
			_fail(str(spec.name) + " did not reject a Skin bind outside the target skeleton bone range")
			return
		if bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " mounted a model with an invalid Skin bone reference")
			return
		var invalid_bind_remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(invalid_bind_path))
		if invalid_bind_remove_error != OK:
			_fail(str(spec.name) + " could not remove the temporary invalid-Skin-bind QA fixture")
			return

		var wrong_identity_folder := "adam" if str(spec.id) == "system_miyar" else "miyar"
		if bool(binder.call("attach_approved_model", "res://assets/leaders/" + wrong_identity_folder + "/wrong_identity.glb")):
			_fail(str(spec.name) + " accepted an asset from the other leader's identity folder")
			return
		if str(binder.call("get_visual_status")) != "wrong_identity_asset_path":
			_fail(str(spec.name) + " did not reject the other leader's identity folder")
			return
		if rejected_signal_count != 7:
			_fail(str(spec.name) + " did not emit a rejection signal for the wrong identity folder")
			return

		var traversal_path := "res://assets/leaders/" + expected_leader_folder + "/../../shared/not_a_leader_asset.glb"
		if bool(binder.call("attach_approved_model", traversal_path)):
			_fail(str(spec.name) + " accepted a path that escapes its dedicated identity folder")
			return
		if str(binder.call("get_visual_status")) != "wrong_identity_asset_path":
			_fail(str(spec.name) + " did not reject a normalized path outside its identity folder")
			return
		if rejected_signal_count != 8 or bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " did not safely reject the identity-folder traversal attempt")
			return

		# Build a temporary QA-only PackedScene under the identity folder. It is
		# removed after the test and is never a production character asset.
		var fixture_path := "res://assets/leaders/" + expected_leader_folder + "/.system_visual_binding_fixture.tscn"
		var fixture_directory := ProjectSettings.globalize_path("res://assets/leaders/" + expected_leader_folder)
		var mkdir_error := DirAccess.make_dir_recursive_absolute(fixture_directory)
		if mkdir_error != OK:
			_fail(str(spec.name) + " could not create the temporary visual-binding QA directory")
			return
		if not _create_test_approved_scene(fixture_path):
			_fail(str(spec.name) + " could not create a temporary packed-scene fixture")
			return
		if not bool(binder.call("attach_approved_model", fixture_path)):
			_fail(str(spec.name) + " failed to attach a valid identity-scoped PackedScene fixture")
			return
		if str(binder.call("get_visual_status")) != "approved_model_attached" or not bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " did not enter the attached state after loading a valid fixture")
			return
		if attached_signal_count != 1:
			_fail(str(spec.name) + " did not emit exactly one approved-model-attached lifecycle signal")
			return
		var attached_model := binder.get("attached_model") as Node3D
		if not is_instance_valid(attached_model) or attached_model.get_parent() != binder:
			_fail(str(spec.name) + " did not mount the validated fixture beneath its dedicated binder")
			return
		if str(attached_model.get_meta("system_complexion_visual_status", "")) != "visual_complexion_applied":
			_fail(str(spec.name) + " did not apply its approved fair complexion to tagged skin surfaces")
			return
		var skin_mesh := attached_model.find_child("CharacterMesh", true, false) as MeshInstance3D
		if skin_mesh == null or not skin_mesh.is_in_group("system_skin_surface"):
			_fail(str(spec.name) + " fixture is missing its explicit skin-surface group")
			return
		var skin_material := skin_mesh.get_surface_override_material(0) as StandardMaterial3D
		var expected_skin: Dictionary = LeaderProfiles.get_profile(str(spec.id)).get("skin_material", {})
		if skin_material == null or not skin_material.albedo_color.is_equal_approx(expected_skin.get("base_color", Color.BLACK)):
			_fail(str(spec.name) + " did not bind the approved ivory skin material to its skin mesh")
			return
		var attached_outfit: Dictionary = attached_model.get_meta("system_outfit_data", {})
		if attached_outfit.is_empty() or str(attached_model.get_meta("system_outfit_world", "")) != "modern":
			_fail(str(spec.name) + " attached visual did not receive its current-world outfit metadata")
			return
		if not bool(wardrobe_manager.call("select_outfit_for_character", leader, "formal_suit")):
			_fail(str(spec.name) + " could not select a valid shared wardrobe item")
			return
		if str(attached_model.get_meta("system_selected_outfit_id", "")) != "formal_suit":
			_fail(str(spec.name) + " attached visual did not receive the selected wardrobe item")
			return
		if str(binder.call("get_visual_status")) != "approved_model_attached":
			_fail(str(spec.name) + " outfit diagnostics overwrote the approved model attachment status")
			return
		if str(attached_model.get_meta("system_outfit_visual_status", "")) != "metadata_only_visual_adapter_missing":
			_fail(str(spec.name) + " did not expose the metadata-only outfit visual limitation")
			return
		if bool(binder.call("apply_expression_visuals", "happy")):
			_fail(str(spec.name) + " reported an expression applied without a visual expression adapter")
			return
		if str(attached_model.get_meta("system_expression_visual_status", "")) != "metadata_only_expression_adapter_missing":
			_fail(str(spec.name) + " did not expose the metadata-only expression limitation")
			return
		# Install a QA-only adapter on the temporary fixture to prove both success and rejection paths.
		var adapter_script := GDScript.new()
		adapter_script.source_code = "extends Node3D\nvar accept_system_outfit := true\nvar accept_system_expression := true\nfunc apply_system_outfit(_outfit_data: Dictionary, _world_id: String, _outfit_id: String = \"\") -> bool:\n\treturn accept_system_outfit\nfunc apply_system_expression(_expression_name: String) -> bool:\n\treturn accept_system_expression\n"
		if adapter_script.reload() != OK:
			_fail(str(spec.name) + " could not compile the temporary outfit adapter fixture")
			return
		attached_model.set_script(adapter_script)
		attached_model.set("accept_system_outfit", true)
		var approved_outfit: Dictionary = Wardrobe.get_miyar_outfit("modern") if str(spec.id) == "system_miyar" else Wardrobe.get_adam_outfit("modern")
		if not bool(binder.call("apply_outfit_visuals", approved_outfit, "modern", "formal_suit")):
			_fail(str(spec.name) + " did not accept a successful visual outfit adapter response")
			return
		if str(attached_model.get_meta("system_outfit_visual_status", "")) != "visual_outfit_applied" or str(binder.get_meta("system_outfit_visual_status", "")) != "visual_outfit_applied":
			_fail(str(spec.name) + " did not publish successful outfit application status on both binder and attached model")
			return
		attached_model.set("accept_system_outfit", false)
		if bool(binder.call("apply_outfit_visuals", approved_outfit, "modern", "formal_suit")):
			_fail(str(spec.name) + " reported success after the visual outfit adapter rejected the outfit")
			return
		if str(attached_model.get_meta("system_outfit_visual_status", "")) != "visual_outfit_adapter_rejected" or str(binder.get_meta("system_outfit_visual_status", "")) != "visual_outfit_adapter_rejected":
			_fail(str(spec.name) + " did not publish adapter rejection status on both binder and attached model")
			return
		if not bool(binder.call("apply_expression_visuals", "happy")):
			_fail(str(spec.name) + " did not accept a successful visual expression adapter response")
			return
		if str(attached_model.get_meta("system_expression_visual_status", "")) != "visual_expression_applied" or str(binder.get_meta("system_expression_visual_status", "")) != "visual_expression_applied":
			_fail(str(spec.name) + " did not publish successful expression status on binder and model")
			return
		attached_model.set("accept_system_expression", false)
		if bool(binder.call("apply_expression_visuals", "concerned")):
			_fail(str(spec.name) + " reported success after the expression adapter rejected the expression")
			return
		if str(attached_model.get_meta("system_expression_visual_status", "")) != "visual_expression_adapter_rejected" or str(binder.get_meta("system_expression_visual_status", "")) != "visual_expression_adapter_rejected":
			_fail(str(spec.name) + " did not publish expression adapter rejection status on binder and model")
			return
		attached_model.set("accept_system_expression", true)
		leader.call("set_emotion", 1)
		if str(attached_model.get_meta("system_expression_visual_name", "")) != "happy" or str(attached_model.get_meta("system_expression_visual_status", "")) != "visual_expression_applied":
			_fail(str(spec.name) + " controller did not route happy: emotion=" + str(leader.get("current_emotion")) + " binder_valid=" + str(is_instance_valid(leader.get("leader_visual_binder"))) + " binder_matches=" + str(leader.get("leader_visual_binder") == binder) + " binder_name=" + str(binder.get_meta("system_expression_visual_name", "")) + " binder_status=" + str(binder.get_meta("system_expression_visual_status", "")) + " model_name=" + str(attached_model.get_meta("system_expression_visual_name", "")) + " model_status=" + str(attached_model.get_meta("system_expression_visual_status", "")))
			return
		leader.call("set_emotion", 5)
		if str(attached_model.get_meta("system_expression_visual_name", "")) != "concerned" or str(attached_model.get_meta("system_expression_visual_status", "")) != "visual_expression_applied":
			_fail(str(spec.name) + " controller did not route the concerned emotion to its attached visual adapter")
			return
		if str(binder.call("get_visual_status")) != "approved_model_attached" or not bool(binder.call("has_approved_model")):
			_fail(str(spec.name) + " outfit adapter rejection corrupted the approved model attachment state")
			return
		attached_model.set("accept_system_outfit", true)
		wardrobe_manager.change_world("history")
		if str(attached_model.get_meta("system_outfit_world", "")) != "history":
			_fail(str(spec.name) + " attached visual did not receive the updated world outfit")
			return
		wardrobe_manager.change_world("modern")
		if not bool(binder.call("has_leader_animation", "idle")):
			_fail(str(spec.name) + " did not find idle on the attached fixture AnimationPlayer")
			return
		if not bool(binder.call("play_leader_animation", "walk")):
			_fail(str(spec.name) + " did not play the walk alias on the attached fixture AnimationPlayer")
			return
		var fixture_player := attached_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if fixture_player == null or fixture_player.current_animation != &"Walk_Cycle":
			_fail(str(spec.name) + " did not select the expected imported walk clip on the mounted model")
			return
		if not bool(binder.call("play_leader_animation", "happy")) or fixture_player.current_animation != &"Idle_Breathing":
			_fail(str(spec.name) + " did not safely fall back from a missing expression clip to idle")
			return

		if bool(leader.call("has_animation", &"idle")) != true:
			_fail(str(spec.name) + " controller did not expose the attached leader's idle animation")
			return
		leader.queue_free()
		await process_frame
		var remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture_path))
		if remove_error != OK:
			_fail(str(spec.name) + " could not remove the temporary visual-binding QA fixture")
			return

	print("SYSTEM_LEADER_VISUAL_BINDING_QA PASS dedicated_slots=true generic_substitution=false generic_substitution_rejected=true leader_profiles=true concept_identity_details=true face_identity_constraints=true forbidden_attire_excluded=true four_world_outfits=true animation_aliases=true controller_binding=true lifecycle_signals=true missing_asset_signal=true rejection_signal=true identity_folder_guard=true nested_generic_wrapper_rejected=true empty_visual_rejected=true populated_skeleton_required=true skeletal_mesh_required=true skinned_mesh_binding_required=true invalid_skin_bind_rejected=true initial_wait_state=true empty_path_guard=true normalized_path_guard=true missing_asset_guard=true approved_fixture_attachment=true attached_signal=true attached_model_animation=true wardrobe_visual_metadata=true wardrobe_selection_propagation=true wardrobe_world_change_propagation=true visual_outfit_adapter_contract=true visual_expression_adapter_contract=true controller_expression_routing=true metadata_only_without_adapter=true")
	quit(0)


func _create_test_generic_wrapper(path: String, generic_model_path: String) -> bool:
	var generic_scene := load(generic_model_path) as PackedScene
	if generic_scene == null:
		return false
	var wrapper_root := Node3D.new()
	wrapper_root.name = "TemporaryLeaderWrapperFixture"
	var generic_instance := generic_scene.instantiate() as Node3D
	if generic_instance == null:
		wrapper_root.free()
		return false
	wrapper_root.add_child(generic_instance)
	generic_instance.owner = wrapper_root
	var packed := PackedScene.new()
	var pack_error := packed.pack(wrapper_root)
	wrapper_root.free()
	if pack_error != OK:
		return false
	return ResourceSaver.save(packed, path) == OK


func _create_test_approved_scene(path: String) -> bool:
	var model_root := Node3D.new()
	model_root.name = "TemporaryApprovedVisualFixture"
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	skeleton.add_bone("Root")
	model_root.add_child(skeleton)
	skeleton.owner = model_root
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "CharacterMesh"
	mesh_instance.mesh = BoxMesh.new()
	mesh_instance.add_to_group("system_skin_surface")
	mesh_instance.skeleton = NodePath("../Skeleton3D")
	var skin := Skin.new()
	skin.add_bind(0, Transform3D.IDENTITY)
	mesh_instance.skin = skin
	model_root.add_child(mesh_instance)
	mesh_instance.owner = model_root
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	var library := AnimationLibrary.new()
	library.add_animation(&"Idle_Breathing", Animation.new())
	library.add_animation(&"Walk_Cycle", Animation.new())
	library.add_animation(&"Run_Cycle", Animation.new())
	player.add_animation_library(&"", library)
	model_root.add_child(player)
	player.owner = model_root
	var packed := PackedScene.new()
	var pack_error := packed.pack(model_root)
	model_root.free()
	if pack_error != OK:
		return false
	return ResourceSaver.save(packed, path) == OK


func _create_test_empty_scene(path: String) -> bool:
	var empty_root := Node3D.new()
	empty_root.name = "TemporaryEmptyVisualFixture"
	var packed := PackedScene.new()
	var pack_error := packed.pack(empty_root)
	empty_root.free()
	if pack_error != OK:
		return false
	return ResourceSaver.save(packed, path) == OK


func _create_test_unskinned_scene(path: String) -> bool:
	var root := Node3D.new()
	root.name = "TemporaryUnskinnedMeshFixture"
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	skeleton.add_bone("Root")
	root.add_child(skeleton)
	skeleton.owner = root
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "UnskinnedCharacterMesh"
	mesh_instance.mesh = BoxMesh.new()
	root.add_child(mesh_instance)
	mesh_instance.owner = root
	var packed := PackedScene.new()
	var pack_error := packed.pack(root)
	root.free()
	if pack_error != OK:
		return false
	return ResourceSaver.save(packed, path) == OK


func _create_test_invalid_skin_bind_scene(path: String) -> bool:
	var root := Node3D.new()
	root.name = "TemporaryInvalidSkinBindFixture"
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	skeleton.add_bone("Root")
	root.add_child(skeleton)
	skeleton.owner = root
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "InvalidSkinBindMesh"
	mesh_instance.mesh = BoxMesh.new()
	mesh_instance.skeleton = NodePath("../Skeleton3D")
	var skin := Skin.new()
	skin.add_bind(9, Transform3D.IDENTITY)
	mesh_instance.skin = skin
	root.add_child(mesh_instance)
	mesh_instance.owner = root
	var packed := PackedScene.new()
	var pack_error := packed.pack(root)
	root.free()
	if pack_error != OK:
		return false
	return ResourceSaver.save(packed, path) == OK


func _create_test_empty_skeleton_scene(path: String) -> bool:
	var root := Node3D.new()
	root.name = "TemporaryEmptySkeletonFixture"
	var skeleton := Skeleton3D.new()
	skeleton.name = "EmptySkeleton"
	root.add_child(skeleton)
	skeleton.owner = root
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "CharacterMesh"
	mesh_instance.mesh = BoxMesh.new()
	root.add_child(mesh_instance)
	mesh_instance.owner = root
	var packed := PackedScene.new()
	var pack_error := packed.pack(root)
	root.free()
	if pack_error != OK:
		return false
	return ResourceSaver.save(packed, path) == OK


func _on_approved_model_attached(_leader_id: String, _model: Node3D) -> void:
	attached_signal_count += 1


func _on_approved_model_missing(_leader_id: String, _expected_path: String) -> void:
	missing_signal_count += 1


func _on_approved_model_rejected(_leader_id: String, _rejected_path: String, _reason: String) -> void:
	rejected_signal_count += 1


func _fail(message: String) -> void:
	push_error("LEADER VISUAL QA: " + message)
	quit(1)
