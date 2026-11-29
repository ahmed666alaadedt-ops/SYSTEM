extends Node3D
class_name SYSTEMCompanionManager

## Interface-only access to the SYSTEM leaders.
## Miyar and Adam are never spawned as player followers by this manager.

var player: CharacterBody3D
var world_manager: Node
var dialogue_label: Label
var assistant_name_label: Label
var status_label: Label
var topics_grid: GridContainer
var interface_root: Control

var selected_assistant := "miyar"
var _interface_open := true

const ASSISTANT_CONTENT := {
	"miyar": {
		"name": "ميار",
		"role": "قائدة نقابة الصيادين",
		"welcome": "أهلاً بك. أنا ميار، قائدة نقابة الصيادين. أستطيع توضيح نظام الصيادين والاختبارات والمهام والمكافآت.",
		"topics": [
			{"id": "guild", "label": "نقابة الصيادين"},
			{"id": "exam", "label": "اختبار الصياد"},
			{"id": "rewards", "label": "المكافآت والرتب"},
			{"id": "gates", "label": "البوابات والمهام"}
		],
		"dialogue": {
			"guild": "نقابة الصيادين تنظّم تسجيل الصيادين ومهامهم وتقييم إنجازاتهم. راجع شروط كل مهمة قبل قبولها، وتأكد من مستوى استعدادك.",
			"exam": "اختبار الصياد يبدأ بالتسجيل الرسمي والحصول على رقم مشارك ثابت. بعد التسجيل تدخل مسار الاختبار المعتمد؛ لا توجد مراحل إضافية مفترضة خارج تصميم الاختبار.",
			"rewards": "تُمنح المكافآت وفق إنجاز المهمة ورتبتك وشروطها. اعرض تفاصيل المكافأة قبل الاستلام حتى تعرف العناصر والعملات التي ستضاف إلى حسابك.",
			"gates": "بوابات النجوم مرتبطة بمواقعها الأثرية المعتمدة، أما بوابات الوحوش فتظهر ضمن نظام المدن. افحص مستوى الخطر ومتطلبات المهمة قبل العبور."
		}
	},
	"adam": {
		"name": "آدم",
		"role": "قائد برج القوة",
		"welcome": "مرحباً. أنا آدم، قائد برج القوة. أشرح لك نظام الطوابق والتحديات والرتب والاستعداد للمواجهات.",
		"topics": [
			{"id": "tower", "label": "برج القوة"},
			{"id": "floors", "label": "الطوابق والتحديات"},
			{"id": "ranks", "label": "الرتب والتقدم"},
			{"id": "combat", "label": "الاستعداد للقتال"}
		],
		"dialogue": {
			"tower": "برج القوة منشأة مستقلة عن أبراج بغداد، ويتكون تصميمه المعتمد من 200 طابق. هنا تُدار مواجهات البرج وتحدياته بصورة منفصلة.",
			"floors": "لكل طابق تحدٍّ ومتطلبات دخول. اقرأ قواعد المواجهة والوقت المحدد قبل بدء القتال، ولا تنتقل للطابق التالي قبل اعتماد نتيجة الجولة.",
			"ranks": "يتدرج التصنيف من F إلى SSS وفق نتائج المواجهات والإنجازات. الخسارة قد تؤثر في ترتيبك بحسب قواعد المنافسة المعتمدة.",
			"combat": "راجع أسلحتك ومهاراتك وطاقتك قبل المواجهة. اختر تجهيزات تناسب خصمك، وانتبه إلى حدود الوقت وشروط الفوز."
		}
	}
}


func setup(player_node: CharacterBody3D, manager: Node) -> void:
	player = player_node
	world_manager = manager
	_create_assistant_interface()
	_show_welcome("miyar")


func _create_assistant_interface() -> void:
	if is_instance_valid(interface_root):
		interface_root.queue_free()

	var layer := CanvasLayer.new()
	layer.name = "SYSTEMCompanionInterface"
	layer.layer = 11
	add_child(layer)

	interface_root = Control.new()
	interface_root.name = "AssistantRoot"
	interface_root.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	interface_root.offset_left = -448.0
	interface_root.offset_top = 16.0
	interface_root.offset_right = -16.0
	interface_root.offset_bottom = 318.0
	interface_root.layout_direction = Control.LAYOUT_DIRECTION_RTL
	layer.add_child(interface_root)

	var panel := PanelContainer.new()
	panel.name = "AssistantPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.045, 0.075, 0.96)
	panel_style.border_color = Color(0.78, 0.58, 0.24, 0.95)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 12
	panel_style.content_margin_right = 12
	panel_style.content_margin_top = 10
	panel_style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", panel_style)
	interface_root.add_child(panel)

	var column := VBoxContainer.new()
	column.name = "AssistantColumn"
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)

	var header := HBoxContainer.new()
	header.name = "AssistantHeader"
	column.add_child(header)

	assistant_name_label = Label.new()
	assistant_name_label.name = "AssistantName"
	assistant_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	assistant_name_label.add_theme_font_size_override("font_size", 19)
	assistant_name_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.42))
	header.add_child(assistant_name_label)

	var close_button := Button.new()
	close_button.name = "AssistantMinimizeButton"
	close_button.text = "طي"
	close_button.custom_minimum_size = Vector2(54, 32)
	close_button.pressed.connect(_toggle_interface)
	header.add_child(close_button)

	var assistant_buttons := HBoxContainer.new()
	assistant_buttons.name = "AssistantButtons"
	column.add_child(assistant_buttons)

	var miyar_button := _make_button("تحدث مع ميار", "MiyarAssistantButton")
	miyar_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	miyar_button.pressed.connect(func() -> void:
		_show_welcome("miyar")
	)
	assistant_buttons.add_child(miyar_button)

	var adam_button := _make_button("تحدث مع آدم", "AdamAssistantButton")
	adam_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	adam_button.pressed.connect(func() -> void:
		_show_welcome("adam")
	)
	assistant_buttons.add_child(adam_button)

	var role_label := Label.new()
	role_label.name = "AssistantRole"
	role_label.add_theme_font_size_override("font_size", 13)
	role_label.add_theme_color_override("font_color", Color(0.55, 0.82, 0.95))
	role_label.text = ""
	column.add_child(role_label)

	topics_grid = GridContainer.new()
	topics_grid.name = "AssistantTopicButtons"
	topics_grid.columns = 2
	topics_grid.add_theme_constant_override("h_separation", 6)
	topics_grid.add_theme_constant_override("v_separation", 5)
	column.add_child(topics_grid)

	dialogue_label = Label.new()
	dialogue_label.name = "AssistantDialogue"
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	dialogue_label.custom_minimum_size = Vector2(0.0, 88.0)
	dialogue_label.add_theme_font_size_override("font_size", 14)
	dialogue_label.add_theme_color_override("font_color", Color(0.91, 0.94, 0.98))
	column.add_child(dialogue_label)

	status_label = Label.new()
	status_label.name = "AssistantStatus"
	status_label.text = "واجهة معلومات SYSTEM"
	status_label.add_theme_font_size_override("font_size", 11)
	status_label.add_theme_color_override("font_color", Color(0.62, 0.68, 0.76))
	column.add_child(status_label)

	_show_welcome("miyar")


func _make_button(button_text: String, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = button_text
	button.custom_minimum_size = Vector2(0.0, 36.0)
	button.add_theme_font_size_override("font_size", 13)
	return button


func _toggle_interface() -> void:
	_interface_open = not _interface_open
	if is_instance_valid(interface_root):
		interface_root.visible = _interface_open


func _show_welcome(assistant_id: String) -> void:
	if not ASSISTANT_CONTENT.has(assistant_id):
		return
	selected_assistant = assistant_id
	var data: Dictionary = ASSISTANT_CONTENT[assistant_id]
	if is_instance_valid(assistant_name_label):
		assistant_name_label.text = str(data.get("name", "SYSTEM"))
	var role_label := get_node_or_null("SYSTEMCompanionInterface/AssistantRoot/AssistantPanel/AssistantColumn/AssistantRole") as Label
	if role_label != null:
		role_label.text = str(data.get("role", ""))
	if is_instance_valid(dialogue_label):
		dialogue_label.text = str(data.get("welcome", ""))
	_rebuild_topic_buttons(assistant_id)
	if is_instance_valid(status_label):
		status_label.text = "اختر موضوعاً لعرض التفاصيل"


func _rebuild_topic_buttons(assistant_id: String) -> void:
	if not is_instance_valid(topics_grid):
		return
	for child in topics_grid.get_children():
		topics_grid.remove_child(child)
		child.queue_free()
	var data: Dictionary = ASSISTANT_CONTENT[assistant_id]
	var topics: Array = data.get("topics", [])
	for topic_value in topics:
		var topic: Dictionary = topic_value
		var topic_id := str(topic.get("id", ""))
		var button := _make_button(str(topic.get("label", "موضوع")), "AssistantTopicButton_" + topic_id)
		button.pressed.connect(_show_topic.bind(assistant_id, topic_id))
		topics_grid.add_child(button)


func _show_topic(assistant_id: String, topic_id: String) -> void:
	if not ASSISTANT_CONTENT.has(assistant_id):
		return
	var data: Dictionary = ASSISTANT_CONTENT[assistant_id]
	var dialogue: Dictionary = data.get("dialogue", {})
	if not dialogue.has(topic_id):
		return
	selected_assistant = assistant_id
	if is_instance_valid(dialogue_label):
		dialogue_label.text = str(dialogue[topic_id])
	if is_instance_valid(status_label):
		status_label.text = str(data.get("name", "")) + " | " + topic_id
