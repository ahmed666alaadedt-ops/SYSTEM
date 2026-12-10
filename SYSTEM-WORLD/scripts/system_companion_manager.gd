extends Node3D
class_name SYSTEMCompanionManager

## Responsive, UI-only assistant hub.
## Miyar and Adam explain their own systems from the interface. They never
## spawn as player followers or attach themselves to the playable character.

var player: CharacterBody3D
var world_manager: Node
var dialogue_label: Label
var detail_label: Label
var selected_assistant := "miyar"
var assistant_panel: PanelContainer
var assistant_root: Control
var assistant_content: VBoxContainer
var minimized := false
var miyar_button: Button
var adam_button: Button


func setup(player_node: CharacterBody3D, manager: Node) -> void:
	player = player_node
	world_manager = manager
	_create_assistant_interface()
	_show_welcome("miyar")


func _create_assistant_interface() -> void:
	var layer := CanvasLayer.new()
	layer.name = "SYSTEMCompanionInterface"
	layer.layer = 11
	add_child(layer)

	assistant_root = Control.new()
	assistant_root.name = "AssistantRoot"
	assistant_root.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	var viewport_size := get_viewport().get_visible_rect().size
	var panel_width := clampf(viewport_size.x - 24.0, 276.0, 390.0)
	assistant_root.position = Vector2(-panel_width - 12.0, 12.0)
	assistant_root.size = Vector2(panel_width, 300.0)
	assistant_root.custom_minimum_size = Vector2(panel_width, 226.0)
	assistant_root.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	layer.add_child(assistant_root)

	assistant_panel = PanelContainer.new()
	assistant_panel.name = "AssistantPanel"
	assistant_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	assistant_root.add_child(assistant_panel)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.045, 0.075, 0.96)
	panel_style.border_color = Color(0.72, 0.55, 0.24, 0.95)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 12.0
	panel_style.content_margin_right = 12.0
	panel_style.content_margin_top = 9.0
	panel_style.content_margin_bottom = 10.0
	assistant_panel.add_theme_stylebox_override("panel", panel_style)

	assistant_content = VBoxContainer.new()
	assistant_content.name = "AssistantColumn"
	assistant_content.add_theme_constant_override("separation", 8)
	assistant_panel.add_child(assistant_content)

	var header := HBoxContainer.new()
	header.name = "AssistantHeader"
	assistant_content.add_child(header)
	var heading := Label.new()
	heading.text = "SYSTEM  |  المساعدون"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_color_override("font_color", Color(0.94, 0.79, 0.48))
	heading.add_theme_font_size_override("font_size", 17)
	header.add_child(heading)
	var collapse_button := Button.new()
	collapse_button.name = "AssistantCollapseButton"
	collapse_button.text = "تصغير"
	collapse_button.custom_minimum_size = Vector2(64, 38)
	collapse_button.pressed.connect(_toggle_minimized)
	header.add_child(collapse_button)

	var buttons := HBoxContainer.new()
	buttons.name = "AssistantButtons"
	assistant_content.add_child(buttons)
	miyar_button = Button.new()
	miyar_button.name = "MiyarAssistantButton"
	miyar_button.text = "ميار  |  نقابة الصيادين"
	miyar_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	miyar_button.custom_minimum_size = Vector2(0, 44)
	buttons.add_child(miyar_button)
	miyar_button.pressed.connect(func() -> void:
		_show_welcome("miyar")
	)
	adam_button = Button.new()
	adam_button.name = "AdamAssistantButton"
	adam_button.text = "آدم  |  برج القوة"
	adam_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	adam_button.custom_minimum_size = Vector2(0, 44)
	buttons.add_child(adam_button)
	adam_button.pressed.connect(func() -> void:
		_show_welcome("adam")
	)

	detail_label = Label.new()
	detail_label.name = "AssistantRole"
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_label.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68))
	assistant_content.add_child(detail_label)

	dialogue_label = Label.new()
	dialogue_label.name = "AssistantDialogue"
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.custom_minimum_size = Vector2(0.0, 66.0)
	dialogue_label.add_theme_color_override("font_color", Color(0.96, 0.96, 0.96))
	assistant_content.add_child(dialogue_label)

	var quick_actions := HBoxContainer.new()
	quick_actions.name = "AssistantQuickActions"
	assistant_content.add_child(quick_actions)
	var primary_action := Button.new()
	primary_action.name = "AssistantPrimaryAction"
	primary_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	primary_action.custom_minimum_size = Vector2(0, 42)
	quick_actions.add_child(primary_action)
	var secondary_action := Button.new()
	secondary_action.name = "AssistantSecondaryAction"
	secondary_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	secondary_action.custom_minimum_size = Vector2(0, 42)
	quick_actions.add_child(secondary_action)
	primary_action.pressed.connect(func() -> void:
		_show_topic("primary")
	)
	secondary_action.pressed.connect(func() -> void:
		_show_topic("secondary")
	)


func _show_welcome(assistant_id: String) -> void:
	selected_assistant = assistant_id
	if not is_instance_valid(dialogue_label):
		return
	var primary := assistant_content.find_child("AssistantPrimaryAction", true, false) as Button
	var secondary := assistant_content.find_child("AssistantSecondaryAction", true, false) as Button
	if assistant_id == "miyar":
		detail_label.text = "قائدة نقابة الصيادين  •  استقبال الصيادين والمهام والمكافآت"
		dialogue_label.text = "ميار: أهلاً بك. أنا دليلتك في نقابة الصيادين. أشرح لك التسجيل والرتب والمهام والجوائز، وأرشدك إلى بداية الاختبار."
		if is_instance_valid(primary):
			primary.text = "شرح النقابة"
		if is_instance_valid(secondary):
			secondary.text = "الاختبار والمهام"
		_set_selected_button(miyar_button, adam_button)
	else:
		detail_label.text = "قائد برج القوة  •  الطوابق والتحديات والرتب والجوائز"
		dialogue_label.text = "آدم: أهلاً بك. أشرح لك برج القوة المستقل ذي 200 طابق، ونظام الرتب والتحديات ومكافآت الانتصار."
		if is_instance_valid(primary):
			primary.text = "شرح البرج"
		if is_instance_valid(secondary):
			secondary.text = "الرتب والمكافآت"
		_set_selected_button(adam_button, miyar_button)


func _show_topic(topic: String) -> void:
	if selected_assistant == "miyar":
		if topic == "primary":
			dialogue_label.text = "ميار: نقابة الصيادين تستقبل طلبات الانضمام، وتعرض الرتب والتوجيهات والمهام. ابدأ من ردهة النقابة واتبع تعليمات التسجيل."
		else:
			dialogue_label.text = "ميار: اختبار الصيادين يقودك عبر نفق المنافسة المتصل. راجع تجهيزاتك وتعليمات المرشد قبل بدء التحدي."
	else:
		if topic == "primary":
			dialogue_label.text = "آدم: برج القوة منشأة مستقلة عن أبراج بغداد، ويتكون من 200 طابق وساحات تحدٍّ ومرافق للمشاركين."
		else:
			dialogue_label.text = "آدم: تبدأ الرتب من F وتتدرج حتى SSS. راجع شروط الطابق ومكافآته قبل دخول التحدي."


func _set_selected_button(active: Button, inactive: Button) -> void:
	if is_instance_valid(active):
		active.disabled = true
	if is_instance_valid(inactive):
		inactive.disabled = false


func _toggle_minimized() -> void:
	minimized = not minimized
	if is_instance_valid(assistant_content):
		for child in assistant_content.get_children():
			if child.name != "AssistantHeader":
				child.visible = not minimized
	var collapse := assistant_root.find_child("AssistantCollapseButton", true, false) as Button
	if is_instance_valid(collapse):
		collapse.text = "فتح" if minimized else "تصغير"
