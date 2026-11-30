extends SceneTree

const AdapterScript = preload("res://scripts/system_leader_asset_adapter.gd")


func _initialize() -> void:
	var adapter := AdapterScript.new() as Node3D
	if adapter == null:
		_fail("Leader asset adapter did not instantiate as Node3D")
		return
	get_root().add_child(adapter)
	var modern_piece := MeshInstance3D.new()
	modern_piece.name = "ModernOutfitFixture"
	modern_piece.add_to_group("system_outfit_modern")
	adapter.add_child(modern_piece)
	var history_piece := MeshInstance3D.new()
	history_piece.name = "HistoryOutfitFixture"
	history_piece.add_to_group("system_outfit_history")
	adapter.add_child(history_piece)
	var fantasy_piece := MeshInstance3D.new()
	fantasy_piece.name = "FantasyOutfitFixture"
	fantasy_piece.add_to_group("system_outfit_fantasy")
	adapter.add_child(fantasy_piece)
	var greed_piece := MeshInstance3D.new()
	greed_piece.name = "GreedOutfitFixture"
	greed_piece.add_to_group("system_outfit_greed")
	adapter.add_child(greed_piece)
	if not bool(adapter.call("apply_system_outfit", {"title": "History QA"}, "history", "historical_royal")):
		_fail("Adapter did not activate the history outfit group")
		return
	if modern_piece.visible or not history_piece.visible or fantasy_piece.visible or greed_piece.visible:
		_fail("Adapter did not isolate the selected world outfit meshes")
		return
	if bool(adapter.call("apply_system_outfit", {}, "unknown_world", "")):
		_fail("Adapter accepted an unsupported world ID")
		return
	if bool(adapter.call("apply_system_expression", "not_a_real_expression")):
		_fail("Adapter accepted an unknown facial expression")
		return
	if not bool(adapter.call("apply_system_expression", "neutral")):
		_fail("Adapter did not support the neutral facial expression reset")
		return
	print("SYSTEM_LEADER_ASSET_ADAPTER_QA PASS world_outfit_visibility=true invalid_world_rejected=true unknown_expression_rejected=true neutral_expression=true")
	quit(0)


func _fail(message: String) -> void:
	push_error("LEADER ASSET ADAPTER QA: " + message)
	quit(1)
