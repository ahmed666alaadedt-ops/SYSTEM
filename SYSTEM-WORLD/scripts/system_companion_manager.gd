extends Node3D
class_name SYSTEMCompanionManager

## Interface assistants stay UI-only. Tower leaders appear in-world only for
## their own verified award ceremonies; neither character follows the player.

const CHARACTER_MODEL_SCRIPT = preload("res://scripts/npc_character_model.gd")
const ADAM_MODEL_PATH := "res://assets/characters/adam_base_163bones.glb"

var player: CharacterBody3D
var world_manager: Node
var dialogue_label: Label
var selected_assistant := "miyar"
var power_tower_manager: Node
var adam_ceremony: Node3D
var last_adam_reward_floor := 0

func setup(player_node: CharacterBody3D, manager: Node) -> void:
	player = player_node
	world_manager = manager
	_create_assistant_interface()
	_show_welcome("miyar")


func bind_power_tower(manager: Node) -> void:
	power_tower_manager = manager
	if not is_instance_valid(power_tower_manager):
		return
	var callback := Callable(self, "_on_power_tower_floor_cleared")
	if power_tower_manager.has_signal("floor_cleared") and not power_tower_manager.is_connected("floor_cleared", callback):
		power_tower_manager.connect("floor_cleared", callback)


func _create_assistant_interface() -> void:
	var layer := CanvasLayer.new()
	layer.name = "SYSTEMCompanionInterface"
	layer.layer = 11
	add_child(layer)
	var root := Control.new()
	root.name = "AssistantRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	root.position = Vector2(390.0, 14.0)
	root.size = Vector2(430.0, 126.0)
	layer.add_child(root)
	var panel := PanelContainer.new()
	panel.name = "AssistantPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(panel)
	var column := VBoxContainer.new()
	column.name = "AssistantColumn"
	panel.add_child(column)
	var buttons := HBoxContainer.new()
	buttons.name = "AssistantButtons"
	column.add_child(buttons)
	var miyar_button := Button.new()
	miyar_button.name = "MiyarAssistantButton"
	miyar_button.text = "تحدث مع ميار"
	miyar_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(miyar_button)
	miyar_button.pressed.connect(func() -> void:
		_show_welcome("miyar")
	)
	var adam_button := Button.new()
	adam_button.name = "AdamAssistantButton"
	adam_button.text = "تحدث مع آدم"
	adam_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(adam_button)
	adam_button.pressed.connect(func() -> void:
		_show_welcome("adam")
	)
	dialogue_label = Label.new()
	dialogue_label.name = "AssistantDialogue"
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.custom_minimum_size = Vector2(0.0, 58.0)
	column.add_child(dialogue_label)


func _show_welcome(assistant_id: String) -> void:
	selected_assistant = assistant_id
	if not is_instance_valid(dialogue_label):
		return
	if assistant_id == "miyar":
		dialogue_label.text = "ميار: أهلاً بك. أشرح لك عوالم SYSTEM وقصصها ومهامها وأنظمتها من هذه الواجهة."
	else:
		dialogue_label.text = "آدم: أهلاً بك. أشرح لك أنظمة التحديات والتقدم والاستكشاف من هذه الواجهة."


## This callback is emitted only by confirm_floor_clear after server_verified,
## a non-empty unique result ID and a valid active-floor result have succeeded.
func _on_power_tower_floor_cleared(floor_number: int, reward_xp: int, rank: String) -> void:
	if floor_number % 10 != 0 and floor_number != 200:
		return
	_present_adam_reward(floor_number, reward_xp, rank)


func _present_adam_reward(floor_number: int, reward_xp: int, rank: String) -> void:
	if floor_number <= last_adam_reward_floor:
		return
	last_adam_reward_floor = floor_number
	var tower := get_tree().current_scene.find_child("PowerTower", true, false) as Node3D if get_tree().current_scene != null else null
	if tower == null:
		push_warning("SYSTEM Adam ceremony: standalone PowerTower is not in the active scene.")
		return
	var lobby := tower.get_node_or_null("PublicLobby_Blockout") as Node3D
	if lobby == null:
		push_warning("SYSTEM Adam ceremony: Power Tower public lobby is unavailable.")
		return
	if not FileAccess.file_exists(ADAM_MODEL_PATH):
		if is_instance_valid(dialogue_label):
			dialogue_label.text = "آدم: تم توثيق فوزك بالطابق %d ورتبتك %s. ملف مجسمي الأصلي ذي 163 عظمة لم يُضم بعد إلى ملفات اللعبة." % [floor_number, rank]
		push_warning("SYSTEM Adam ceremony: original 163-bone Adam GLB is not installed at " + ADAM_MODEL_PATH)
		return
	if is_instance_valid(adam_ceremony):
		adam_ceremony.queue_free()
	adam_ceremony = Node3D.new()
	adam_ceremony.name = "AdamPowerTowerRewardCeremony"
	adam_ceremony.set_meta("system_reward_floor", floor_number)
	adam_ceremony.set_meta("system_reward_rank", rank)
	adam_ceremony.set_meta("system_reward_xp", reward_xp)
	lobby.add_child(adam_ceremony)
	var visual := CHARACTER_MODEL_SCRIPT.new() as Node3D
	visual.name = "SYSTEM_Adam"
	adam_ceremony.add_child(visual)
	visual.call("configure", {
		"name": "آدم",
		"gender": "male",
		"age": 34,
		"age_group": "adult",
		"body_type": "athletic",
		"height_type": "tall",
		"skin_tone": "olive",
		"hair_color": "black",
		"hair_style": "short",
		"eye_color": "brown",
		"face_shape": "sharp",
		"job": "power_staff",
		"model_path": ADAM_MODEL_PATH,
		"required_bone_count": 163,
		"is_player_character": false
	}, 0)
	var status: Dictionary = visual.call("get_character_status")
	if str(status.get("model_source", "")) != "glb" or int(status.get("bone_count", 0)) != 163 or not bool(status.get("rig_validation_passed", false)):
		adam_ceremony.queue_free()
		adam_ceremony = null
		push_warning("SYSTEM Adam ceremony: imported Adam GLB failed the exact 163-bone rig check; no substitute model was shown.")
		return
	visual.call("set_activity", "idle")
	var title := Label3D.new()
	title.name = "AdamRewardPresentation"
	title.text = "آدم | رئيس برج القوة\nالطابق %d  •  الرتبة %s\nمكافأة الخبرة: %d XP" % [floor_number, rank, reward_xp]
	title.position = Vector3(0.0, 2.65, 0.0)
	title.font_size = 34
	title.pixel_size = 0.006
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	adam_ceremony.add_child(title)
	adam_ceremony.position = Vector3(0.0, 0.0, -4.0)
	adam_ceremony.rotation.y = PI
	if is_instance_valid(dialogue_label):
		dialogue_label.text = "آدم: أحسنت! تم اعتماد نتيجتك بالطابق %d، ورتبتك %s. استلمت مكافأتك من نظام البرج." % [floor_number, rank]
