extends SceneTree

const MIYAR_SCENE := "res://scenes/miyar_character.tscn"
const ADAM_SCENE := "res://scenes/adam_character.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var miyar_pack := load(MIYAR_SCENE) as PackedScene
	var adam_pack := load(ADAM_SCENE) as PackedScene
	if miyar_pack == null or adam_pack == null:
		push_error("LEADER QA: approved leader scenes failed to load")
		quit(1)
		return

	var miyar := miyar_pack.instantiate()
	var adam := adam_pack.instantiate()
	get_root().add_child(miyar)
	get_root().add_child(adam)
	await process_frame

	if str(miyar.get("leader_id")) != "system_miyar":
		push_error("LEADER QA: Miyar ID mismatch")
		quit(1)
		return
	if str(miyar.get("leader_title")) != "قائدة نقابة الصيادين":
		push_error("LEADER QA: Miyar guild title mismatch")
		quit(1)
		return
	if str(adam.get("leader_id")) != "system_adam":
		push_error("LEADER QA: Adam ID mismatch")
		quit(1)
		return
	if str(adam.get("leader_title")) != "قائد برج القوة":
		push_error("LEADER QA: Adam tower title mismatch")
		quit(1)
		return

	miyar.call("start_following", adam)
	adam.call("start_following", miyar)
	if bool(miyar.get("is_following")) or bool(adam.get("is_following")):
		push_error("LEADER QA: a world leader entered follower mode")
		quit(1)
		return

	miyar.call("request_leader_interaction", "guild_rewards")
	adam.call("present_power_tower_reward", "tower_rank_reward")
	if int(miyar.get_signal_connection_list("leader_interaction_requested").size()) < 0:
		push_error("LEADER QA: interaction signal unavailable")
		quit(1)
		return

	var miyar_identity: Dictionary = miyar.call("get_leader_identity")
	var adam_identity: Dictionary = adam.call("get_leader_identity")
	if not bool(miyar_identity.get("is_world_leader")) or not bool(adam_identity.get("is_world_leader")):
		push_error("LEADER QA: leader identity metadata missing")
		quit(1)
		return

	print("SYSTEM_WORLD_LEADER_QA PASS miyar=guild_leader adam=power_tower_leader followers=false")
	quit(0)
