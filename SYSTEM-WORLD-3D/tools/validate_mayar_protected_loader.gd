extends SceneTree

const MAYAR_MODEL_SCRIPT = preload("res://scripts/npc_character_model.gd")
const MAYAR_OWNER_RUNTIME_PATH := "res://assets/characters/SYSTEM_Mayar_Base_Female.glb"

func _initialize() -> void:
	call_deferred("_run_validation")

func _run_validation() -> void:
	var mayar := MAYAR_MODEL_SCRIPT.new() as Node3D
	if mayar == null:
		push_error("SYSTEM MAYAR LOADER QA: character model script could not instantiate")
		quit(1)
		return
	root.add_child(mayar)
	mayar.configure({
		"name": "Mayar Protected Loader QA",
		"gender": "female",
		"age_group": "adult",
		"character_id": "mayar",
		"is_mayar": true
	})
	var status: Dictionary = mayar.call("get_character_status")
	if not bool(status.get("is_mayar_character", false)):
		push_error("SYSTEM MAYAR LOADER QA: Mayar identity was not recognized")
		quit(1)
		return
	if str(status.get("model_path", "")) != MAYAR_OWNER_RUNTIME_PATH:
		push_error("SYSTEM MAYAR LOADER QA: loader did not retain the protected owner-source path")
		quit(1)
		return

	if FileAccess.file_exists(MAYAR_OWNER_RUNTIME_PATH):
		if not bool(status.get("mayar_owner_source_loaded", false)) or str(status.get("model_source", "")) != "glb":
			push_error("SYSTEM MAYAR LOADER QA: present owner source was not loaded as the dedicated GLB")
			quit(1)
			return
		print("SYSTEM MAYAR LOADER QA PASS: owner source exists and is loaded through the protected path")
	else:
		if bool(status.get("mayar_owner_source_loaded", true)):
			push_error("SYSTEM MAYAR LOADER QA: missing owner source was incorrectly reported as loaded")
			quit(1)
			return
		if str(status.get("model_source", "")) != "protected_source_missing":
			push_error("SYSTEM MAYAR LOADER QA: missing owner source was silently replaced by a fallback")
			quit(1)
			return
		if mayar.get_child_count() != 0:
			push_error("SYSTEM MAYAR LOADER QA: substitute model children were created for Mayar")
			quit(1)
			return
		print("SYSTEM MAYAR LOADER QA PASS: missing owner source is explicit; no substitute model is created")

	mayar.call("set_appearance", 2)
	mayar.call("set_outfit", "hunter", 2)
	var final_status: Dictionary = mayar.call("get_character_status")
	if str(final_status.get("model_source", "")) == "protected_source_missing" and mayar.get_child_count() != 0:
		push_error("SYSTEM MAYAR LOADER QA: appearance/outfit calls created substitute visuals")
		quit(1)
		return
	print("SYSTEM MAYAR LOADER QA PASS: appearance/outfit customization did not bypass the protected loader")
	mayar.queue_free()
	quit(0)
